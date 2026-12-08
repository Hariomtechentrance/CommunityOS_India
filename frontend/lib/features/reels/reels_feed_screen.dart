import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';
import '../../core/api_client.dart';
import '../../core/session/session_controller.dart';
import '../../core/settings/data_saver_controller.dart';
import '../../core/theme.dart';
import '../../core/widgets/user_avatar.dart';
import '../../models/reel.dart';
import '../guest/sign_in_prompt.dart';
import 'create_reel_screen.dart';
import 'reel_comments_sheet.dart';
import 'reel_likes_sheet.dart';
import 'reels_repository.dart';

import 'package:frontend/l10n/l10n.dart';
import '../reports/report_sheet.dart';

/// Full-screen vertical swipe feed of permanent short videos - a dedicated
/// section separate from the regular area feed's video posts (those stay
/// inline/trimmed within a normal post; these autoplay one-at-a-time,
/// TikTok/Reels-style).
///
/// Also shown to logged-out visitors (GuestHomeScreen): they watch the
/// public reels feed, and liking/commenting/posting asks them to sign in.
class ReelsFeedScreen extends ConsumerStatefulWidget {
  const ReelsFeedScreen({super.key});

  @override
  ConsumerState<ReelsFeedScreen> createState() => _ReelsFeedScreenState();
}

class _ReelsFeedScreenState extends ConsumerState<ReelsFeedScreen> {
  final _pageController = PageController();
  bool _loading = true;
  String? _error;
  List<Reel> _reels = [];
  int _currentIndex = 0;
  int _page = 1;
  bool _hasMore = false;
  // Muted by default, like Instagram/Facebook Reels - a visible speaker icon
  // lets the viewer opt into sound, and that choice carries across swipes.
  bool _muted = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _load({bool append = false}) async {
    setState(() {
      _loading = true;
      if (!append) _error = null;
    });
    try {
      final result = await ref
          .read(reelsRepositoryProvider)
          .list(page: append ? _page + 1 : 1, guest: isGuest(ref));
      if (!mounted) return;
      setState(() {
        _reels = append ? [..._reels, ...result.items] : result.items;
        _page = result.page;
        _hasMore = result.hasMore;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onPageChanged(int index) {
    setState(() => _currentIndex = index);
    if (index >= _reels.length - 2 && _hasMore && !_loading) {
      _load(append: true);
    }
  }

  void _toggleMute() => setState(() => _muted = !_muted);

  Future<void> _openCreate() async {
    if (isGuest(ref)) {
      showSignInPrompt(context, reason: context.l10n.signInToPostYourOwn);
      return;
    }
    final posted = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const CreateReelScreen()));
    if (posted == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          if (_loading && _reels.isEmpty)
            const Center(child: CircularProgressIndicator(color: Colors.white))
          else if (_error != null)
            Center(
              child: Text(_error!, style: const TextStyle(color: Colors.white)),
            )
          else if (_reels.isEmpty)
            Center(
              child: Text(context.l10n.noReelsYetBeTheFirst, style: TextStyle(color: Colors.white)),
            )
          else
            PageView.builder(
              controller: _pageController,
              scrollDirection: Axis.vertical,
              itemCount: _reels.length,
              onPageChanged: _onPageChanged,
              itemBuilder: (context, index) => _ReelPage(
                key: ValueKey(_reels[index].id),
                reel: _reels[index],
                isActive: index == _currentIndex,
                muted: _muted,
                onToggleMute: _toggleMute,
                onChanged: (updated) => setState(() => _reels[index] = updated),
                onDeleted: () =>
                    setState(() => _reels.removeWhere((r) => r.id == _reels[index].id)),
              ),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.l10n.navReels,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (ref.watch(sessionControllerProvider).value?.isAuthenticated ?? false)
                    IconButton.filled(
                      onPressed: _openCreate,
                      tooltip: context.l10n.newReel,
                      style: IconButton.styleFrom(backgroundColor: nikatOrange),
                      icon: const Icon(Icons.add, color: Colors.white),
                    )
                  else
                    FilledButton(
                      onPressed: () => context.push('/login'),
                      style: FilledButton.styleFrom(backgroundColor: nikatOrange),
                      child: Text(context.l10n.logIn),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReelPage extends ConsumerStatefulWidget {
  final Reel reel;
  final bool isActive;
  final bool muted;
  final VoidCallback onToggleMute;
  final ValueChanged<Reel> onChanged;
  final VoidCallback onDeleted;

  const _ReelPage({
    super.key,
    required this.reel,
    required this.isActive,
    required this.muted,
    required this.onToggleMute,
    required this.onChanged,
    required this.onDeleted,
  });

  @override
  ConsumerState<_ReelPage> createState() => _ReelPageState();
}

class _ReelPageState extends ConsumerState<_ReelPage> with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  bool _liking = false;

  // A reel plays only while ALL of these hold - see [_syncPlayback]:
  /// The Reels screen is actually showing: its tab is selected and no other
  /// full screen (a profile, the camera...) is on top. Read from TickerMode,
  /// which the tab bar and the navigator switch off for hidden screens.
  /// Pop-ups like the comments sheet don't count - like Instagram, the reel
  /// keeps playing behind them.
  bool _onScreen = true;

  /// The app is in the foreground (not minimised, not behind another app).
  bool _appInForeground = true;

  /// The viewer tapped to pause this reel.
  bool _pausedByUser = false;

  /// The viewer tapped to play it although Data saver turned autoplay off.
  bool _playedByUser = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _appInForeground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    _initVideo();
  }

  bool get _dataSaverOn => ref.read(dataSaverControllerProvider).value ?? false;

  bool get _shouldPlay =>
      widget.isActive &&
      _onScreen &&
      _appInForeground &&
      !_pausedByUser &&
      (!_dataSaverOn || _playedByUser);

  /// Plays or pauses to match [_shouldPlay]. Every change of tab, screen,
  /// app state, swipe or tap goes through here, so nothing can leave a reel
  /// playing where it can't be seen.
  void _syncPlayback() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (_shouldPlay) {
      if (!controller.value.isPlaying) controller.play();
    } else if (controller.value.isPlaying) {
      controller.pause();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final onScreen = TickerMode.valuesOf(context).enabled;
    if (onScreen != _onScreen) {
      _onScreen = onScreen;
      _syncPlayback();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appInForeground = state == AppLifecycleState.resumed;
    _syncPlayback();
  }

  Future<void> _initVideo() async {
    final controller = VideoPlayerController.networkUrl(Uri.parse(widget.reel.videoUrl));
    await controller.initialize();
    controller.setLooping(true);
    controller.setVolume(widget.muted ? 0 : 1);
    if (!mounted) {
      controller.dispose();
      return;
    }
    setState(() => _controller = controller);
    _syncPlayback();
  }

  @override
  void didUpdateWidget(covariant _ReelPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive != oldWidget.isActive) {
      // Swiping back to a reel starts it fresh, whatever was tapped before.
      _pausedByUser = false;
      _playedByUser = false;
    }
    if (widget.muted != oldWidget.muted) {
      _controller?.setVolume(widget.muted ? 0 : 1);
    }
    _syncPlayback();
  }

  void _togglePlay() {
    final controller = _controller;
    if (controller == null) return;
    if (controller.value.isPlaying) {
      _pausedByUser = true;
      _playedByUser = false;
    } else {
      _pausedByUser = false;
      _playedByUser = true;
    }
    _syncPlayback();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  /// Logged-out visitors get the sign-in sheet instead of the action.
  bool _needsSignIn(String reason) {
    if (!isGuest(ref)) return false;
    showSignInPrompt(context, reason: reason);
    return true;
  }

  Future<void> _toggleLike() async {
    if (_needsSignIn('Sign in to like reels.')) return;
    if (_liking) return;
    setState(() => _liking = true);
    try {
      final liked = await ref.read(reelsRepositoryProvider).toggleLike(widget.reel.id);
      widget.onChanged(
        Reel(
          id: widget.reel.id,
          videoUrl: widget.reel.videoUrl,
          caption: widget.reel.caption,
          createdAt: widget.reel.createdAt,
          user: widget.reel.user,
          likeCount: widget.reel.likeCount + (liked ? 1 : -1),
          commentCount: widget.reel.commentCount,
          myLiked: liked,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    } finally {
      if (mounted) setState(() => _liking = false);
    }
  }

  void _openComments() {
    if (_needsSignIn('Sign in to see and write comments.')) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => ReelCommentsSheet(
        reelId: widget.reel.id,
        isMyReel: widget.reel.user?.id == ref.read(sessionControllerProvider).value?.user?.id,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reel = widget.reel;
    final myId = ref.watch(sessionControllerProvider).value?.user?.id;

    return GestureDetector(
      onTap: _togglePlay,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_controller != null && _controller!.value.isInitialized)
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: _controller!.value.size.width,
                height: _controller!.value.size.height,
                child: VideoPlayer(_controller!),
              ),
            )
          else
            const Center(child: CircularProgressIndicator(color: Colors.white)),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                // Sits below the parent header's "New reel" button (same
                // top-right corner, ~60px tall) so the two don't overlap.
                padding: const EdgeInsets.only(top: 60, right: 4),
                child: IconButton(
                  onPressed: widget.onToggleMute,
                  icon: Icon(
                    widget.muted ? Icons.volume_off : Icons.volume_up,
                    color: Colors.white,
                    shadows: const [Shadow(color: Colors.black54, blurRadius: 6)],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 12,
            right: 80,
            bottom: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: reel.user == null
                      ? null
                      : () {
                          if (_needsSignIn('Sign in to see profiles and follow people.')) return;
                          context.push('/home/users/${reel.user!.id}');
                        },
                  child: Row(
                    children: [
                      UserAvatar(avatarUrl: reel.user?.avatarUrl, radius: 16),
                      const SizedBox(width: 8),
                      Text(
                        reel.user?.name ?? context.l10n.someone,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                if (reel.caption != null && reel.caption!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(reel.caption!, style: const TextStyle(color: Colors.white)),
                ],
              ],
            ),
          ),
          Positioned(
            right: 12,
            bottom: 24,
            child: Column(
              children: [
                IconButton(
                  onPressed: _toggleLike,
                  icon: Icon(
                    reel.myLiked ? Icons.favorite : Icons.favorite_border,
                    color: reel.myLiked ? nikatOrange : Colors.white,
                    size: 30,
                  ),
                ),
                GestureDetector(
                  onTap: reel.likeCount == 0
                      ? null
                      : () {
                          if (_needsSignIn('Sign in to see who liked this.')) return;
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => ReelLikesSheet(reelId: reel.id),
                          );
                        },
                  child: Text(
                    (reel.user?.id == myId || !(reel.user?.hideLikeCounts ?? false))
                        ? '${reel.likeCount}'
                        : '❤️',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(height: 16),
                IconButton(
                  onPressed: _openComments,
                  icon: const Icon(Icons.chat_bubble_outline, color: Colors.white, size: 28),
                ),
                Text('${reel.commentCount}', style: const TextStyle(color: Colors.white)),
                if (reel.linkedPost != null) ...[
                  const SizedBox(height: 16),
                  IconButton(
                    onPressed: () {
                      if (_needsSignIn('Sign in to see this shop.')) return;
                      context.push('/home/posts/${reel.linkedPost!.id}');
                    },
                    icon: const Icon(Icons.storefront, color: Colors.white, size: 28),
                    tooltip: context.l10n.shop(reel.linkedPost!.title),
                  ),
                ],
                if (reel.user?.id != myId) ...[
                  const SizedBox(height: 16),
                  IconButton(
                    tooltip: context.l10n.report,
                    onPressed: () {
                      if (_needsSignIn('Sign in to report content.')) return;
                      showReportSheet(context, ref, reelId: reel.id);
                    },
                    icon: const Icon(Icons.flag_outlined, color: Colors.white, size: 26),
                  ),
                ],
                if (reel.user?.id == myId) ...[
                  const SizedBox(height: 16),
                  IconButton(
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: Text(context.l10n.deleteThisReel),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(false),
                              child: Text(context.l10n.actionCancel),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(true),
                              child: Text(context.l10n.actionDelete),
                            ),
                          ],
                        ),
                      );
                      if (confirmed != true) return;
                      await ref.read(reelsRepositoryProvider).delete(reel.id);
                      widget.onDeleted();
                    },
                    icon: const Icon(Icons.delete_outline, color: Colors.white, size: 26),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

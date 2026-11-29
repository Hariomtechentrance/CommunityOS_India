import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/device_location.dart';
import '../../core/locale/language_picker.dart';
import '../../core/media_urls.dart';
import '../../core/relative_time.dart';
import '../../core/theme.dart';
import '../../core/widgets/max_width_box.dart';
import '../../core/widgets/user_avatar.dart';
import '../../models/area_post.dart';
import '../area/area_post_kind_ui.dart';
import '../area/area_repository.dart';
import '../reels/reels_feed_screen.dart';
import 'sign_in_prompt.dart';

import 'package:frontend/l10n/l10n.dart';

/// What a logged-out visitor sees when they open the installed app: the
/// real app - posts from around them and reels - read-only, with "Log in"
/// always in the top bar. Anything that needs an account (posting,
/// reacting, commenting, chats, profile) opens a one-tap sign-in sheet.
class GuestHomeScreen extends ConsumerStatefulWidget {
  const GuestHomeScreen({super.key});

  @override
  ConsumerState<GuestHomeScreen> createState() => _GuestHomeScreenState();
}

class _GuestHomeScreenState extends ConsumerState<GuestHomeScreen> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => askLanguageOnce(context, ref));
  }

  String _signInReasonText(int tab) {
    switch (tab) {
      case 2:
        return l10n.signInToSharePostsAnd;
      case 3:
        return l10n.signInToChatWithNeighbours;
      default:
        return l10n.signInToSetUpYour;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: _index == 0
          ? AppBar(
              titleSpacing: 12,
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset('assets/images/nikat_logo.jpg', height: 32, width: 32),
                  ),
                  const SizedBox(width: 10),
                  const Text('NIKAT', style: TextStyle(fontWeight: FontWeight.w800)),
                ],
              ),
              actions: [
                const LanguageButton(),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: nikatOrange),
                    onPressed: () => context.push('/login'),
                    child: Text(l10n.login),
                  ),
                ),
              ],
            )
          : null,
      // Reels are only built while their tab is showing, so a reel never
      // keeps playing behind the feed.
      body: IndexedStack(
        index: _index,
        children: [
          const _GuestFeed(),
          _index == 1 ? const ReelsFeedScreen() : const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          if (i <= 1) {
            setState(() => _index = i);
          } else {
            showSignInPrompt(context, reason: _signInReasonText(i));
          }
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: l10n.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.play_circle_outline),
            selectedIcon: const Icon(Icons.play_circle),
            label: l10n.navReels,
          ),
          NavigationDestination(icon: Icon(Icons.add_box_outlined), label: context.l10n.post),
          NavigationDestination(icon: const Icon(Icons.chat_bubble_outline), label: l10n.navChats),
          NavigationDestination(icon: const Icon(Icons.person_outline), label: l10n.navProfile),
        ],
      ),
    );
  }
}

class _GuestFeed extends ConsumerStatefulWidget {
  const _GuestFeed();

  @override
  ConsumerState<_GuestFeed> createState() => _GuestFeedState();
}

class _GuestFeedState extends ConsumerState<_GuestFeed> {
  bool _loading = true;
  String? _error;
  GuestFeed? _feed;
  DeviceLocation? _location;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool askPermission = true}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final location = await getDeviceLocation(requestPermission: askPermission);
      final feed = await ref
          .read(areaRepositoryProvider)
          .publicFeed(lat: location.position?.latitude, lng: location.position?.longitude);
      if (!mounted) return;
      setState(() {
        _location = location;
        _feed = feed;
      });
    } catch (e) {
      if (mounted) setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _fixLocation() async {
    switch (_location?.reason) {
      case LocationUnavailable.servicesOff:
        await Geolocator.openLocationSettings();
      case LocationUnavailable.deniedForever:
        await Geolocator.openAppSettings();
      default:
        break;
    }
    await _load();
  }

  void _prompt(String reason) => showSignInPrompt(context, reason: reason);

  @override
  Widget build(BuildContext context) {
    if (_loading && _feed == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final posts = _feed?.posts ?? const <AreaPost>[];

    return RefreshIndicator(
      onRefresh: () => _load(askPermission: false),
      child: MaxWidthBox(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            _FeedHeader(
              nearby: _feed?.nearby ?? false,
              location: _location,
              onFixLocation: _fixLocation,
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: _load, child: Text(context.l10n.tryAgain)),
                  ],
                ),
              )
            else if (posts.isEmpty)
              Padding(
                padding: EdgeInsets.all(32),
                child: Text(context.l10n.noPostsHereYetSignIn, textAlign: TextAlign.center),
              )
            else
              ...posts.map((post) => _GuestPostCard(post: post, onSignInNeeded: _prompt)),
            _JoinCard(
              onJoin: () => _prompt('Sign in to post, react and chat with people near you.'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedHeader extends StatelessWidget {
  final bool nearby;
  final DeviceLocation? location;
  final VoidCallback onFixLocation;

  const _FeedHeader({required this.nearby, required this.location, required this.onFixLocation});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final noLocation = location != null && !location!.available;
    final title = nearby ? l10n.happeningNearYou : l10n.popularAcrossIndia;
    final subtitle = nearby
        ? l10n.postsFromWithin25Km
        : noLocation
        ? l10n.turnOnLocationToSeePosts
        : l10n.nothingPostedNearYouYetHere;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Icon(nearby ? Icons.near_me : Icons.public, color: nikatOrange),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: Colors.black54)),
              ],
            ),
          ),
          if (noLocation)
            TextButton(
              onPressed: onFixLocation,
              child: Text(
                location!.reason == LocationUnavailable.servicesOff
                    ? context.l10n.turnOn
                    : context.l10n.allow,
              ),
            ),
        ],
      ),
    );
  }
}

class _GuestPostCard extends StatelessWidget {
  final AreaPost post;
  final void Function(String reason) onSignInNeeded;

  const _GuestPostCard({required this.post, required this.onSignInNeeded});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = post.user;
    final mediaUrl = post.imageUrls.isNotEmpty
        ? post.imageUrls.first
        : post.videoUrl != null
        ? videoThumbnailUrl(post.videoUrl!)
        : null;

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => onSignInNeeded('Sign in to see the full post, comments and replies.'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: Row(
                children: [
                  UserAvatar(avatarUrl: user?.avatarUrl, radius: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                user?.name ?? context.l10n.someone,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                            if (user?.verified ?? false) ...[
                              const SizedBox(width: 4),
                              const Icon(Icons.verified, size: 16, color: nikatNavy),
                            ],
                          ],
                        ),
                        Text(
                          '${post.area} · ${relativeTime(post.createdAt)}',
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: Icon(areaPostKindIcon(post.kind), size: 16),
                    label: Text(areaPostKindLabel(post.kind)),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                post.title,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            if (post.description.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                child: Text(post.description, maxLines: 3, overflow: TextOverflow.ellipsis),
              ),
            if (mediaUrl != null) ...[
              const SizedBox(height: 10),
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: mediaUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, _) =>
                          ColoredBox(color: theme.colorScheme.surfaceContainerHighest),
                      errorWidget: (_, _, _) => ColoredBox(
                        color: theme.colorScheme.surfaceContainerHighest,
                        child: const Icon(Icons.image, size: 40),
                      ),
                    ),
                    if (post.videoUrl != null && post.imageUrls.isEmpty)
                      const ColoredBox(
                        color: Colors.black26,
                        child: Icon(Icons.play_circle_fill, size: 56, color: Colors.white),
                      ),
                  ],
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  TextButton.icon(
                    onPressed: () => onSignInNeeded('Sign in to react to posts.'),
                    icon: const Icon(Icons.favorite_border, size: 20),
                    label: Text(
                      post.reactionCount > 0 ? '${post.reactionCount}' : context.l10n.react,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => onSignInNeeded('Sign in to comment and reply.'),
                    icon: const Icon(Icons.chat_bubble_outline, size: 20),
                    label: Text(context.l10n.actionComment),
                  ),
                  const Spacer(),
                  if (post.interestCount > 0)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(
                        context.l10n.interested2(post.interestCount),
                        style: theme.textTheme.bodySmall?.copyWith(color: Colors.black54),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JoinCard extends StatelessWidget {
  final VoidCallback onJoin;

  const _JoinCard({required this.onJoin});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      color: nikatNavy,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              context.l10n.yourLocalityInOneApp,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              context.l10n.postUpdatesFindShopsAndServices,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: nikatOrange),
              onPressed: onJoin,
              child: Text(context.l10n.joinNikatItSFree),
            ),
          ],
        ),
      ),
    );
  }
}

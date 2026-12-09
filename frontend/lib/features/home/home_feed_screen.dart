import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api_client.dart';
import '../../core/locale/language_picker.dart';
import '../../core/media_urls.dart';
import '../../core/relative_time.dart';
import '../../core/session/session_controller.dart';
import '../../core/widgets/ai_generated_badge.dart';
import '../../core/widgets/max_width_box.dart';
import '../../models/area_post.dart';
import '../../models/campaign.dart';
import '../ads/campaigns_repository.dart';
import '../ads/sponsored_post_card.dart';
import '../area/area_post_kind_ui.dart';
import '../area/area_repository.dart';
import '../area/create_area_post_screen.dart';
import '../area/nearby_activity_banner.dart';
import '../emergency/emergency_sos_screen.dart';
import '../live/go_live_screen.dart';
import '../live/live_now_bar.dart';
import '../stories/stories_bar.dart';

import 'package:frontend/l10n/l10n.dart';

/// One sponsored campaign is interleaved after every this-many posts, so
/// ads stay noticeable without dominating an organic feed.
const _sponsoredEveryN = 5;

/// Primary screen after login: a social-style feed of everything posted in
/// this app for your area - shops, help requests, sports invites, updates,
/// and so on. The map view is one tap away (AppBar action) for anyone who
/// wants to see things spatially instead. Reached only once the user has
/// completed location onboarding (see LocationSetupScreen).
class HomeFeedScreen extends ConsumerStatefulWidget {
  const HomeFeedScreen({super.key});

  @override
  ConsumerState<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends ConsumerState<HomeFeedScreen> {
  AreaPostKind? _filter;
  bool _loading = true;
  bool _forYou = false;
  String? _error;
  List<AreaPost> _posts = [];
  List<Campaign> _campaigns = [];
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final user = ref.read(sessionControllerProvider).value?.user;
    if (user?.area == null) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final posts = _forYou
          ? await ref.read(areaRepositoryProvider).forYou(user!.area!)
          : await ref.read(areaRepositoryProvider).list(user!.area!, kind: _filter);
      setState(() => _posts = posts);
      // Sponsored posts are a nice-to-have overlay on the real feed - never
      // let an ads outage block the feed itself from loading.
      unawaited(
        ref
            .read(campaignsRepositoryProvider)
            .feed()
            .then((campaigns) {
              if (mounted) setState(() => _campaigns = campaigns);
            })
            .catchError((_) {}),
      );
    } catch (e) {
      setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<AreaPost> get _visiblePosts {
    if (_query.trim().isEmpty) return _posts;
    final q = _query.trim().toLowerCase();
    return _posts.where((post) {
      return post.title.toLowerCase().contains(q) ||
          post.description.toLowerCase().contains(q) ||
          (post.user?.name?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  /// Interleaves one sponsored campaign after every [_sponsoredEveryN]
  /// organic posts, cycling through the active campaigns. Skipped entirely
  /// while the user is searching, so ads never show up as false matches.
  List<Object> _mergeWithSponsored(List<AreaPost> posts) {
    if (_campaigns.isEmpty || _query.trim().isNotEmpty) return posts;
    final merged = <Object>[];
    var adIndex = 0;
    for (var i = 0; i < posts.length; i++) {
      merged.add(posts[i]);
      if ((i + 1) % _sponsoredEveryN == 0) {
        merged.add(_campaigns[adIndex % _campaigns.length]);
        adIndex++;
      }
    }
    return merged;
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(sessionControllerProvider).value?.user;
    final posts = _visiblePosts;
    // The area changes under us when the automatic location sync moves the
    // user to a new locality - reload so the feed matches the title.
    ref.listen(sessionControllerProvider.select((s) => s.value?.user?.area), (previous, next) {
      if (next != null && previous != next) _load();
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(user?.area ?? 'NIKAT'),
        actions: [
          const LanguageButton(),
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: context.l10n.searchEverything,
            onPressed: () => context.push('/home/search'),
          ),
          IconButton(
            icon: const Icon(Icons.person_search_outlined),
            tooltip: context.l10n.findPeople,
            onPressed: () => context.push('/home/search-people'),
          ),
          IconButton(
            icon: const Icon(Icons.map_outlined),
            tooltip: context.l10n.viewOnMap,
            onPressed: () => context.push('/home/map'),
          ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          // Scrolls, so Settings / Log out stay reachable on short or
          // large-font screens instead of overflowing off the bottom.
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              DrawerHeader(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      user?.name ?? context.l10n.you,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(user?.area ?? ''),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.person),
                title: Text(context.l10n.myProfile),
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/home/profile');
                },
              ),
              ListTile(
                leading: const Icon(Icons.chat_bubble_outline),
                title: Text(context.l10n.messages),
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/home/messages');
                },
              ),
              ListTile(
                leading: const Icon(Icons.apartment),
                title: Text(context.l10n.mySociety),
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/home/society');
                },
              ),
              ListTile(
                leading: const Icon(Icons.local_fire_department_outlined),
                title: Text(context.l10n.goalCommunities),
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/home/goals');
                },
              ),
              ListTile(
                leading: const Icon(Icons.event_outlined),
                title: Text(context.l10n.eventsAroundYou),
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/home/events-map');
                },
              ),
              ListTile(
                leading: const Icon(Icons.work_outline),
                title: Text(context.l10n.jobs),
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/home/jobs');
                },
              ),
              ListTile(
                leading: const Icon(Icons.shuffle),
                title: Text(context.l10n.niikatConnect),
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/home/connect');
                },
              ),
              ListTile(
                leading: const Icon(Icons.storefront_outlined),
                title: Text(context.l10n.niikatBusiness),
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/home/business');
                },
              ),
              ListTile(
                leading: const Icon(Icons.translate),
                title: Text(context.l10n.language),
                subtitle: Text(currentLanguageName(context)),
                onTap: () {
                  Navigator.of(context).pop();
                  showLanguagePicker(context, ref);
                },
              ),
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: Text(context.l10n.settings),
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/home/settings');
                },
              ),
              const Spacer(),
              ListTile(
                leading: const Icon(Icons.logout),
                title: Text(context.l10n.logOut),
                onTap: () {
                  Navigator.of(context).pop();
                  ref.read(sessionControllerProvider.notifier).logout();
                },
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton(
            heroTag: 'sos-fab',
            backgroundColor: Colors.red.shade700,
            tooltip: context.l10n.pillarEmergencyTitle,
            onPressed: () async {
              final posted = await Navigator.of(
                context,
              ).push<bool>(MaterialPageRoute(builder: (_) => const EmergencySosScreen()));
              if (posted == true) _load();
            },
            child: const Icon(Icons.emergency, color: Colors.white),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'go-live-fab',
            tooltip: context.l10n.goLive,
            onPressed: () {
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GoLiveScreen()));
            },
            child: const Icon(Icons.videocam),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'new-post-fab',
            onPressed: () async {
              final posted = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => CreateAreaPostScreen(initialKind: _filter ?? AreaPostKind.update),
                ),
              );
              if (posted == true) _load();
            },
            icon: const Icon(Icons.add),
            label: Text(context.l10n.newPost),
          ),
        ],
      ),
      body: MaxWidthBox(
        child: Column(
          children: [
            const StoriesBar(),
            const LiveNowBar(),
            const NearbyActivityBanner(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: context.l10n.searchPostsShopsPeople,
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                    value: false,
                    label: Text(context.l10n.latest),
                    icon: Icon(Icons.schedule),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text(context.l10n.forYou),
                    icon: Icon(Icons.auto_awesome),
                  ),
                ],
                selected: {_forYou},
                onSelectionChanged: (selection) {
                  setState(() => _forYou = selection.first);
                  _load();
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: Text(context.l10n.all),
                      selected: _filter == null,
                      onSelected: _forYou
                          ? null
                          : (_) {
                              setState(() => _filter = null);
                              _load();
                            },
                    ),
                    const SizedBox(width: 8),
                    ...allAreaPostKinds.map(
                      (kind) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          avatar: Icon(areaPostKindIcon(kind), size: 18),
                          label: Text(areaPostKindLabel(kind)),
                          selected: _filter == kind,
                          onSelected: _forYou
                              ? null
                              : (_) {
                                  setState(() => _filter = kind);
                                  _load();
                                },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _load,
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(child: Text(_error!))
                    : posts.isEmpty
                    ? ListView(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              _query.isNotEmpty
                                  ? context.l10n.noPostsMatch(_query)
                                  : context.l10n.nothingHereYetBeTheFirst,
                            ),
                          ),
                        ],
                      )
                    : Builder(
                        builder: (context) {
                          final feedItems = _mergeWithSponsored(posts);
                          return ListView.builder(
                            padding: const EdgeInsets.only(bottom: 80),
                            itemCount: feedItems.length,
                            itemBuilder: (context, index) {
                              final item = feedItems[index];
                              if (item is Campaign) {
                                return SponsoredPostCard(campaign: item);
                              }
                              final post = item as AreaPost;
                              return _PostCard(
                                post: post,
                                onTap: () => context.push('/home/posts/${post.id}'),
                                onChanged: _load,
                              );
                            },
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PostCard extends ConsumerWidget {
  final AreaPost post;
  final VoidCallback onTap;
  final VoidCallback onChanged;

  const _PostCard({required this.post, required this.onTap, required this.onChanged});

  String? get _posterLocation {
    final u = post.user;
    if (u == null) return null;
    final parts = [u.area, u.city].where((p) => p != null && p.isNotEmpty).toList();
    return parts.isEmpty ? null : parts.join(', ');
  }

  Future<void> _toggleInterest(WidgetRef ref, BuildContext context) async {
    try {
      await ref.read(areaRepositoryProvider).toggleInterest(post.id);
      onChanged();
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }

  Future<void> _toggleSave(WidgetRef ref, BuildContext context) async {
    try {
      await ref.read(areaRepositoryProvider).toggleSave(post.id);
      onChanged();
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = post.user?.name ?? 'Someone';
    final hasImage = post.imageUrls.isNotEmpty;
    final hasVideo = post.videoUrl != null;
    final hasAudio = post.audioUrl != null && !hasVideo;
    final locationLine = _posterLocation;

    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(
            bottom: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: 0.4)),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?')),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                name,
                                style: Theme.of(context).textTheme.titleSmall,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (post.user?.verified == true) ...[
                              const SizedBox(width: 4),
                              Icon(
                                Icons.verified,
                                size: 14,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ],
                          ],
                        ),
                        if (locationLine != null)
                          Text(
                            locationLine,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        Text(
                          relativeTime(post.createdAt),
                          style: Theme.of(context).textTheme.bodySmall,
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
              const SizedBox(height: 10),
              Text(post.title, style: Theme.of(context).textTheme.titleMedium),
              if (post.aiGenerated == true) ...[
                const SizedBox(height: 4),
                AiGeneratedBadge(confidence: post.aiGeneratedConfidence),
              ],
              const SizedBox(height: 4),
              Text(
                post.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              if (post.kind == AreaPostKind.sportsInvite &&
                  (post.sportName != null ||
                      post.activityTime != null ||
                      post.partnersNeeded != null)) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (post.sportName != null) Text(context.l10n.activity2('${post.sportName}')),
                      if (post.activityTime != null)
                        Text(context.l10n.time2('${post.activityTime}')),
                      if (post.partnersNeeded != null)
                        Text(context.l10n.lookingForPartnerS('${post.partnersNeeded}')),
                    ],
                  ),
                ),
              ],
              if (hasImage || hasVideo) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CachedNetworkImage(
                          imageUrl: hasImage
                              ? post.imageUrls.first
                              : videoThumbnailUrl(post.videoUrl!),
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) => ColoredBox(
                            color: Theme.of(context).colorScheme.surfaceContainerHighest,
                            child: const Icon(Icons.image, size: 40),
                          ),
                        ),
                        if (hasVideo)
                          Container(
                            color: Colors.black26,
                            child: const Icon(
                              Icons.play_circle_fill,
                              size: 56,
                              color: Colors.white,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              if (hasAudio) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.mic, size: 18),
                      SizedBox(width: 8),
                      Text(context.l10n.voiceNoteAttached),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  _PostActionButton(
                    icon: Icons.favorite_border,
                    iconWidget: post.myInterest
                        ? ClipOval(
                            child: Image.asset(
                              'assets/images/nikat_logo.jpg',
                              height: 18,
                              width: 18,
                              fit: BoxFit.cover,
                            ),
                          )
                        : null,
                    label: context.l10n.interested(post.interestCount),
                    onTap: () => _toggleInterest(ref, context),
                  ),
                  _PostActionButton(
                    icon: Icons.chat_bubble_outline,
                    label: context.l10n.actionComment,
                    onTap: onTap,
                  ),
                  _PostActionButton(
                    icon: Icons.share_outlined,
                    label: context.l10n.actionShare,
                    onTap: () => shareAreaPost(post),
                  ),
                  _PostActionButton(
                    icon: post.mySaved ? Icons.bookmark : Icons.bookmark_border,
                    label: context.l10n.actionSave,
                    onTap: () => _toggleSave(ref, context),
                  ),
                ],
              ),
              if (post.kind == AreaPostKind.sportsInvite) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _toggleInterest(ref, context),
                    icon: Icon(post.myInterest ? Icons.check_circle : Icons.people),
                    label: Text(post.myInterest ? context.l10n.youReIn : context.l10n.iMAvailable),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PostActionButton extends StatelessWidget {
  final IconData icon;
  final Widget? iconWidget;
  final String label;
  final VoidCallback onTap;

  const _PostActionButton({
    required this.icon,
    this.iconWidget,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              iconWidget ?? Icon(icon, size: 18),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

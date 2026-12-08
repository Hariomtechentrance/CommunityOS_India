import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/api_client.dart';
import '../../core/locale/locale_controller.dart';
import '../../core/media_upload_service.dart';
import '../../core/session/session_controller.dart';
import '../../core/widgets/max_width_box.dart';
import '../../models/area_post.dart';
import '../../models/user.dart';
import '../../core/widgets/user_avatar.dart';
import '../calls/call_service.dart';
import '../profile/avatar_picker_screen.dart';
import '../projects/professional_profile_section.dart';
import '../reputation/reputation_badges.dart';
import '../users/choose_username_screen.dart';
import '../users/user_repository.dart';
import 'area_post_kind_ui.dart';
import 'area_repository.dart';
import 'create_area_post_screen.dart';

import 'package:frontend/l10n/l10n.dart';

class AreaProfileScreen extends ConsumerStatefulWidget {
  const AreaProfileScreen({super.key});

  @override
  ConsumerState<AreaProfileScreen> createState() => _AreaProfileScreenState();
}

class _AreaProfileScreenState extends ConsumerState<AreaProfileScreen> {
  bool _loading = true;
  String? _error;
  List<AppUser> _neighbours = [];
  List<AreaPost> _myPosts = [];
  bool _uploadingAvatar = false;

  Future<void> _applyAvatar(String url) async {
    setState(() => _uploadingAvatar = true);
    try {
      await ref.read(userRepositoryProvider).updateAvatar(url);
      await ref.read(sessionControllerProvider.notifier).refreshUser();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  Future<void> _pickAndUploadPhoto() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (file == null) return;
    final url = await ref.read(mediaUploadServiceProvider).upload(file);
    await _applyAvatar(url);
  }

  Future<void> _chooseAvatarSource() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo),
              title: Text(context.l10n.choosePhoto),
              onTap: () => Navigator.of(context).pop('photo'),
            ),
            ListTile(
              leading: const Icon(Icons.auto_awesome),
              title: Text(context.l10n.generateAvatar),
              onTap: () => Navigator.of(context).pop('generate'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'photo') {
      await _pickAndUploadPhoto();
    } else {
      await Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const AvatarPickerScreen()));
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final user = ref.read(sessionControllerProvider).value?.user;
    if (user?.area == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ref.read(userRepositoryProvider).listNeighbours(user!.area!),
        ref.read(areaRepositoryProvider).list(user.area!, mine: true),
      ]);
      setState(() {
        _neighbours = results[0] as List<AppUser>;
        _myPosts = results[1] as List<AreaPost>;
      });
    } catch (e) {
      setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openChooseUsername() => Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const ChooseUsernameScreen()),
      );

  Future<void> _editProfessionalProfile(AppUser user) async {
    final headlineController = TextEditingController(text: user.headline ?? '');
    final skillsController = TextEditingController(text: user.skills.join(', '));
    final availableForController = TextEditingController(text: user.availableFor.join(', '));
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.l10n.professionalProfile, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            TextField(
              controller: headlineController,
              decoration: InputDecoration(
                labelText: context.l10n.headline,
                hintText: context.l10n.softwareDeveloper,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: skillsController,
              decoration: InputDecoration(
                labelText: context.l10n.skillsCommaSeparated,
                hintText: context.l10n.reactFlutterNodeJs,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: availableForController,
              decoration: InputDecoration(
                labelText: context.l10n.availableForCommaSeparated,
                hintText: context.l10n.freelanceJobsCollaboration,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(context.l10n.actionSave),
            ),
          ],
        ),
      ),
    );
    if (saved != true) return;

    List<String> parseCsv(String text) =>
        text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

    try {
      await ref
          .read(userRepositoryProvider)
          .updateProfessionalProfile(
            headline: headlineController.text.trim(),
            skills: parseCsv(skillsController.text),
            availableFor: parseCsv(availableForController.text),
          );
      await ref.read(sessionControllerProvider.notifier).refreshUser();
      if (mounted) setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(sessionControllerProvider).value?.user;
    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.myProfile),
        actions: [
          IconButton(
            icon: const Icon(Icons.language),
            tooltip: AppLocalizations.of(context)!.language,
            onPressed: () => _showLanguagePicker(context, ref),
          ),
          IconButton(
            icon: const Icon(Icons.bookmark_border),
            tooltip: context.l10n.savedPosts,
            onPressed: () => context.push('/home/saved'),
          ),
          IconButton(
            icon: const Icon(Icons.campaign_outlined),
            tooltip: context.l10n.adCampaigns,
            onPressed: () => context.push('/home/ads/mine'),
          ),
          IconButton(
            icon: const Icon(Icons.edit_location_alt),
            tooltip: context.l10n.editAddressArea,
            onPressed: () async {
              await context.push('/home/profile/edit-location');
              _load();
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: context.l10n.settings,
            onPressed: () => context.push('/home/settings'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final posted = await Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (_) => const CreateAreaPostScreen(initialKind: AreaPostKind.update),
            ),
          );
          if (posted == true) _load();
        },
        icon: const Icon(Icons.add),
        label: Text(context.l10n.newPost),
      ),
      body: MaxWidthBox(
        child: RefreshIndicator(
          onRefresh: _load,
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? Center(child: Text(_error!))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            InkWell(
                              customBorder: const CircleBorder(),
                              onTap: _uploadingAvatar ? null : _chooseAvatarSource,
                              child: Stack(
                                children: [
                                  CircleAvatar(
                                    radius: 32,
                                    backgroundImage: user.avatarUrl != null
                                        ? NetworkImage(user.avatarUrl!)
                                        : null,
                                    child: _uploadingAvatar
                                        ? const SizedBox(
                                            height: 20,
                                            width: 20,
                                            child: CircularProgressIndicator(strokeWidth: 2),
                                          )
                                        : user.avatarUrl == null
                                        ? const Icon(Icons.person, size: 32)
                                        : null,
                                  ),
                                  Positioned(
                                    bottom: 0,
                                    right: 0,
                                    child: CircleAvatar(
                                      radius: 11,
                                      backgroundColor: Theme.of(context).colorScheme.primary,
                                      child: const Icon(
                                        Icons.camera_alt,
                                        size: 13,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.name ?? context.l10n.you,
                                    style: Theme.of(context).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(Icons.place, size: 16),
                                      const SizedBox(width: 4),
                                      Expanded(child: Text(user.area ?? '')),
                                    ],
                                  ),
                                  if (user.username != null) ...[
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '@${user.username}',
                                            style: const TextStyle(color: Colors.black54),
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.share_outlined, size: 20),
                                          tooltip: context.l10n.shareMyProfile,
                                          visualDensity: VisualDensity.compact,
                                          onPressed: () => SharePlus.instance.share(
                                            ShareParams(
                                              text: context.l10n.findMeOnNikat('${user.username}'),
                                              subject: 'My NIKAT profile',
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.edit_outlined, size: 20),
                                          tooltip: context.l10n.changeUsername,
                                          visualDensity: VisualDensity.compact,
                                          onPressed: _openChooseUsername,
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (!user.hasChosenUsername && user.username != null) ...[
                      const SizedBox(height: 12),
                      Card(
                        color: Theme.of(context).colorScheme.secondaryContainer,
                        child: ListTile(
                          leading: const Icon(Icons.alternate_email),
                          title: Text(context.l10n.pickUsernameTitle),
                          subtitle: Text(context.l10n.pickUsernameBody(user.username!)),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: _openChooseUsername,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    ReputationBadges(userId: user.id),
                    ProfessionalProfileSection(user: user, isSelf: true),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => _editProfessionalProfile(user),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: Text(context.l10n.editSkillsAvailability),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      context.l10n.neighbours(_neighbours.length),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    if (_neighbours.isEmpty)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(context.l10n.noOneElseHasJoinedThis),
                      )
                    else
                      ..._neighbours.map(
                        (n) => Card(
                          child: ListTile(
                            leading: UserAvatar(avatarUrl: n.avatarUrl),
                            title: Text(n.name ?? context.l10n.someone),
                            onTap: () => context.push('/home/users/${n.id}'),
                            trailing: _NeighbourCallButton(neighbour: n),
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),
                    Text(
                      context.l10n.myPosts(_myPosts.length),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    if (_myPosts.isEmpty)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(context.l10n.youHavenTPostedAnythingYet),
                      )
                    else
                      ..._myPosts.map(
                        (post) => Card(
                          child: ListTile(
                            leading: Icon(areaPostKindIcon(post.kind)),
                            title: Text(post.title),
                            subtitle: Text(areaPostKindLabel(post.kind)),
                            onTap: () => context.push('/home/posts/${post.id}'),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

Future<void> _showLanguagePicker(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context)!;
  final current = ref.read(localeControllerProvider).value;
  final choice = await showDialog<Locale?>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(l10n.chooseLanguage),
      children: [
        RadioListTile<Locale?>(
          value: const Locale('en'),
          groupValue: current,
          title: Text(l10n.languageEnglish),
          onChanged: (v) => Navigator.of(context).pop(v),
        ),
        RadioListTile<Locale?>(
          value: const Locale('hi'),
          groupValue: current,
          title: Text(l10n.languageHindi),
          onChanged: (v) => Navigator.of(context).pop(v),
        ),
      ],
    ),
  );
  if (choice == current) return;
  await ref.read(localeControllerProvider.notifier).setLocale(choice);
}

class _NeighbourCallButton extends ConsumerWidget {
  final AppUser neighbour;

  const _NeighbourCallButton({required this.neighbour});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final callService = ref.watch(callServiceProvider);
    final myName = ref.watch(sessionControllerProvider).value?.user?.name ?? 'Someone';
    return IconButton.filled(
      // Filled button = navy background, so the icon must be white
      // (the theme makes icon-button icons navy).
      style: IconButton.styleFrom(foregroundColor: Colors.white),
      icon: const Icon(Icons.call),
      tooltip: 'Call ${neighbour.name ?? 'neighbour'} (no number shared)',
      onPressed: callService == null ? null : () => callService.call(neighbour.id, myName),
    );
  }
}

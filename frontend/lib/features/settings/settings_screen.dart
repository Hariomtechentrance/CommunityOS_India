import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/api_client.dart';
import '../../core/locale/language_picker.dart';
import '../../core/session/session_controller.dart';
import '../../core/settings/data_saver_controller.dart';
import '../../core/settings/text_scale_controller.dart';
import '../../core/widgets/max_width_box.dart';
import '../auth/auth_repository.dart';
import '../users/choose_username_screen.dart';
import '../users/user_repository.dart';

import 'package:frontend/l10n/l10n.dart';
import '../../core/legal.dart';

// Placeholder support inbox until a dedicated niikat.app address exists -
// swap this one constant when that's ready, nothing else needs to change.
const supportEmail = 'deployratech@gmail.com';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _contactSupport(BuildContext context) async {
    final uri = Uri(
      scheme: 'mailto',
      path: supportEmail,
      query: 'subject=${Uri.encodeComponent('NIKAT Support Request')}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.emailUsAt(supportEmail))));
    }
  }

  Future<void> _toggleActivityNotifications(
    BuildContext context,
    WidgetRef ref,
    bool enabled,
  ) async {
    try {
      await ref
          .read(userRepositoryProvider)
          .updateNotificationSettings(activityNotificationsEnabled: enabled);
      await ref.read(sessionControllerProvider.notifier).refreshUser();
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }

  Future<void> _toggleHideLikeCounts(BuildContext context, WidgetRef ref, bool enabled) async {
    try {
      await ref.read(userRepositoryProvider).updateNotificationSettings(hideLikeCounts: enabled);
      await ref.read(sessionControllerProvider.notifier).refreshUser();
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }

  Future<void> _toggleAllowMessages(BuildContext context, WidgetRef ref, bool allowEveryone) async {
    try {
      await ref
          .read(userRepositoryProvider)
          .updateNotificationSettings(allowMessagesFrom: allowEveryone ? 'EVERYONE' : 'NO_ONE');
      await ref.read(sessionControllerProvider.notifier).refreshUser();
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionControllerProvider).value?.user;
    final dataSaverOn = ref.watch(dataSaverControllerProvider).value ?? false;

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.settings)),
      body: MaxWidthBox(
        child: ListView(
          children: [
            const _SectionHeader('Account'),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(context.l10n.editProfile),
              onTap: () => context.push('/home/profile'),
            ),
            ListTile(
              leading: const Icon(Icons.alternate_email),
              title: Text(context.l10n.usernameLabel),
              subtitle: user?.username != null ? Text('@${user!.username}') : null,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ChooseUsernameScreen()),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.language),
              title: Text(context.l10n.language),
              subtitle: Text(currentLanguageName(context)),
              onTap: () => showLanguagePicker(context, ref),
            ),
            ListTile(
              leading: const Icon(Icons.location_on_outlined),
              title: Text(context.l10n.changeLocation),
              subtitle: Text(context.l10n.updatesAutomaticallyWhenLocationIsOn),
              onTap: () => context.push('/home/profile/edit-location'),
            ),
            // Phone is optional since Google sign-in became the main login.
            if ((user?.phone ?? '').isEmpty)
              ListTile(
                leading: const Icon(Icons.phone_outlined),
                title: Text(context.l10n.addMobileNumber),
                subtitle: Text(context.l10n.optional),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/home/settings/add-phone'),
              )
            else
              ListTile(
                leading: const Icon(Icons.phone_outlined),
                title: Text(context.l10n.mobileNumber),
                subtitle: Text(user!.phone),
              ),
            const Divider(height: 1),
            const _SectionHeader('Privacy & safety'),
            ListTile(
              leading: const Icon(Icons.block_outlined),
              title: Text(context.l10n.blockedAccounts),
              onTap: () => context.push('/home/settings/blocked'),
            ),
            ListTile(
              leading: const Icon(Icons.volume_off_outlined),
              title: Text(context.l10n.mutedAccounts),
              onTap: () => context.push('/home/settings/muted'),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.mail_outline),
              title: Text(context.l10n.allowMessagesFromAnyone),
              subtitle: Text(context.l10n.turnThisOffToStopNew),
              value: (user?.allowMessagesFrom ?? 'EVERYONE') == 'EVERYONE',
              onChanged: (v) => _toggleAllowMessages(context, ref, v),
            ),
            const Divider(height: 1),
            const _SectionHeader('Notifications'),
            SwitchListTile(
              secondary: const Icon(Icons.notifications_outlined),
              title: Text(context.l10n.activityNotifications),
              subtitle: Text(context.l10n.updatesFromPeopleYouFollow),
              value: user?.activityNotificationsEnabled ?? true,
              onChanged: (v) => _toggleActivityNotifications(context, ref, v),
            ),
            const Divider(height: 1),
            const _SectionHeader('Data usage'),
            SwitchListTile(
              secondary: const Icon(Icons.data_saver_on_outlined),
              title: Text(context.l10n.dataSaver),
              subtitle: Text(context.l10n.donTAutoPlayReelsWhile),
              value: dataSaverOn,
              onChanged: (v) => ref.read(dataSaverControllerProvider.notifier).setEnabled(v),
            ),
            const Divider(height: 1),
            const _SectionHeader('Accessibility'),
            ListTile(
              leading: const Icon(Icons.text_fields),
              title: Text(context.l10n.textSize),
              onTap: () => _showTextSizePicker(context, ref),
            ),
            const Divider(height: 1),
            const _SectionHeader('Content'),
            ListTile(
              leading: const Icon(Icons.bookmark_border),
              title: Text(context.l10n.savedPosts),
              onTap: () => context.push('/home/saved'),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.visibility_off_outlined),
              title: Text(context.l10n.hideLikeCountsOnMyPosts),
              subtitle: Text(context.l10n.othersSeeLikedByAFew),
              value: user?.hideLikeCounts ?? false,
              onChanged: (v) => _toggleHideLikeCounts(context, ref, v),
            ),
            ListTile(
              leading: const Text('🪙', style: TextStyle(fontSize: 20)),
              title: Text(context.l10n.niikatCoins),
              onTap: () => context.push('/home/wallet'),
            ),
            const Divider(height: 1),
            const _SectionHeader('Support'),
            ListTile(
              leading: const Icon(Icons.feedback_outlined),
              title: Text(context.l10n.sendFeedback),
              subtitle: Text(context.l10n.reportABugSuggestAFeature),
              onTap: () => context.push('/home/feedback'),
            ),
            ListTile(
              leading: const Icon(Icons.email_outlined),
              title: Text(context.l10n.contactSupport),
              subtitle: const Text(supportEmail),
              onTap: () => _contactSupport(context),
            ),
            const Divider(height: 1),
            _SectionHeader('Legal'),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: Text(context.l10n.privacyPolicy),
              onTap: () => openLegalPage(LegalPage.privacy),
            ),
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: Text(context.l10n.termsOfService),
              onTap: () => openLegalPage(LegalPage.terms),
            ),
            ListTile(
              leading: const Icon(Icons.groups_outlined),
              title: Text(context.l10n.communityGuidelines),
              onTap: () => openLegalPage(LegalPage.communityGuidelines),
            ),
            ListTile(
              leading: const Icon(Icons.child_care_outlined),
              title: Text(context.l10n.childSafetyStandards),
              onTap: () => openLegalPage(LegalPage.childSafety),
            ),
            const _SectionHeader('About'),
            ListTile(
              leading: Icon(Icons.info_outline),
              title: Text(context.l10n.appVersion),
              // Filled in by scripts/build_release.sh from pubspec.yaml.
              subtitle: Text(const String.fromEnvironment('APP_VERSION', defaultValue: 'dev')), // l10n-ignore
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: Text(context.l10n.logOut, style: TextStyle(color: Colors.red)),
              onTap: () => ref.read(sessionControllerProvider.notifier).logout(),
            ),
            ListTile(
              leading: const Icon(Icons.devices_other, color: Colors.red),
              title: Text(context.l10n.logOutOfAllDevices, style: TextStyle(color: Colors.red)),
              subtitle: Text(context.l10n.useThisIfYouLostYour),
              onTap: () => _confirmLogoutEverywhere(context, ref),
            ),
            ListTile(
              leading: const Icon(Icons.delete_forever_outlined, color: Colors.red),
              title: Text(context.l10n.deleteAccount, style: TextStyle(color: Colors.red)),
              subtitle: Text(context.l10n.permanentlyRemovesYourProfilePostsAnd),
              onTap: () => _confirmDeleteAccount(context, ref),
            ),
          ],
        ),
      ),
    );
  }

  /// Ends every session of this account - all phones and browsers, this one
  /// included - e.g. after a lost or stolen phone.
  Future<void> _confirmLogoutEverywhere(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.logOutOfAllDevices2),
        content: Text(context.l10n.youWillBeSignedOutEverywhere),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(context.l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(context.l10n.logOutEverywhere),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(authRepositoryProvider).logoutEverywhere();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
      }
      return;
    }
    await ref.read(sessionControllerProvider.notifier).logout();
  }

  Future<void> _confirmDeleteAccount(BuildContext context, WidgetRef ref) async {
    final confirmController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(context.l10n.deleteYourAccount),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.l10n.thisPermanentlyDeletesYourProfilePosts),
              const SizedBox(height: 16),
              Text(context.l10n.typeDeleteToConfirm, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 4),
              TextField(
                controller: confirmController,
                decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.actionCancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: confirmController.text.trim() == 'DELETE'
                  ? () => Navigator.pop(context, true)
                  : null,
              child: Text(context.l10n.deleteForever),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref.read(userRepositoryProvider).deleteAccount();
      await ref.read(sessionControllerProvider.notifier).logout();
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

const _textSizePresets = {'Small': 0.85, 'Default': 1.0, 'Large': 1.15, 'Extra large': 1.3};

Future<void> _showTextSizePicker(BuildContext context, WidgetRef ref) async {
  final current = ref.read(textScaleControllerProvider).value ?? TextScaleController.defaultScale;
  final choice = await showDialog<double>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(context.l10n.textSize),
      children: [
        for (final entry in _textSizePresets.entries)
          RadioListTile<double>(
            value: entry.value,
            groupValue: current,
            title: Text(entry.key, style: TextStyle(fontSize: 16 * entry.value)),
            onChanged: (v) => Navigator.of(context).pop(v),
          ),
      ],
    ),
  );
  if (choice == null || choice == current) return;
  await ref.read(textScaleControllerProvider.notifier).setScale(choice);
}

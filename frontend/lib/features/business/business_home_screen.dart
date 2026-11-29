import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../core/widgets/max_width_box.dart';
import '../../models/business.dart';
import 'business_repository.dart';

import 'package:frontend/l10n/l10n.dart';

/// Entry point for "Niikat Business" from the drawer. No profile yet -> a
/// setup pitch (this is the WhatsApp-Business-alternative pitch in-product);
/// profile exists -> a dashboard linking to catalog/broadcasts/analytics.
class BusinessHomeScreen extends ConsumerStatefulWidget {
  const BusinessHomeScreen({super.key});

  @override
  ConsumerState<BusinessHomeScreen> createState() => _BusinessHomeScreenState();
}

class _BusinessHomeScreenState extends ConsumerState<BusinessHomeScreen> {
  bool _loading = true;
  BusinessProfile? _profile;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await ref.read(businessRepositoryProvider).getMyProfile();
      setState(() => _profile = profile);
    } catch (e) {
      setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.niikatBusiness)),
      body: MaxWidthBox(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(child: Text(_error!))
            : RefreshIndicator(
                onRefresh: _load,
                child: _profile == null
                    ? _buildPitch(context)
                    : _buildDashboard(context, _profile!),
              ),
      ),
    );
  }

  Widget _buildPitch(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Icon(Icons.storefront, size: 72, color: nikatOrange),
        const SizedBox(height: 16),
        Text(
          context.l10n.aStorefrontForYourBusinessFree,
          style: Theme.of(context).textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(context.l10n.setUpAVerifiedBusinessProfile, textAlign: TextAlign.center),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () async {
            final created = await context.push<bool>('/home/business/edit');
            if (created == true) _load();
          },
          child: Text(context.l10n.setUpMyBusinessProfile),
        ),
      ],
    );
  }

  Widget _buildDashboard(BuildContext context, BusinessProfile profile) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundImage: profile.logoUrl != null ? NetworkImage(profile.logoUrl!) : null,
              child: profile.logoUrl == null ? const Icon(Icons.storefront) : null,
            ),
            title: Row(
              children: [
                Flexible(child: Text(profile.businessName, overflow: TextOverflow.ellipsis)),
                if (profile.isVerified) ...[
                  const SizedBox(width: 6),
                  const Icon(Icons.verified, size: 16, color: nikatNavy),
                ],
              ],
            ),
            subtitle: Text(profile.category),
            trailing: TextButton(
              onPressed: () async {
                final updated = await context.push<bool>('/home/business/edit');
                if (updated == true) _load();
              },
              child: Text(context.l10n.actionEdit),
            ),
          ),
        ),
        const SizedBox(height: 16),
        _DashboardTile(
          icon: Icons.inventory_2_outlined,
          title: context.l10n.catalog,
          subtitle: context.l10n.items(profile.catalogItemCount),
          onTap: () => context.push('/home/business/catalog'),
        ),
        _DashboardTile(
          icon: Icons.campaign_outlined,
          title: context.l10n.broadcasts,
          subtitle: context.l10n.sent(profile.broadcastCount),
          onTap: () => context.push('/home/business/broadcast'),
        ),
        _DashboardTile(
          icon: Icons.bar_chart_outlined,
          title: context.l10n.analytics,
          subtitle: context.l10n.reachAndEngagement,
          onTap: () => context.push('/home/business/analytics'),
        ),
        _DashboardTile(
          icon: Icons.visibility_outlined,
          title: context.l10n.viewPublicStorefront,
          subtitle: context.l10n.whatCustomersSee,
          onTap: () => context.push('/home/business/view/${profile.userId}'),
        ),
      ],
    );
  }
}

class _DashboardTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _DashboardTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: nikatNavy),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api_client.dart';
import '../../core/session/session_controller.dart';
import '../../core/widgets/max_width_box.dart';
import '../../core/widgets/user_avatar.dart';
import '../../models/membership.dart';
import 'membership_repository.dart';

import 'package:frontend/l10n/l10n.dart';

class ManageMembersScreen extends ConsumerStatefulWidget {
  const ManageMembersScreen({super.key});

  @override
  ConsumerState<ManageMembersScreen> createState() => _ManageMembersScreenState();
}

class _ManageMembersScreenState extends ConsumerState<ManageMembersScreen> {
  bool _loading = true;
  String? _error;
  List<Membership> _pending = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final societyId = ref.read(sessionControllerProvider).value?.society?.id;
    if (societyId == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final pending = await ref
          .read(membershipRepositoryProvider)
          .listForSociety(societyId, status: MembershipStatus.pending);
      setState(() => _pending = pending);
    } catch (e) {
      setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _decide(Membership membership, MembershipStatus status) async {
    final societyId = ref.read(sessionControllerProvider).value?.society?.id;
    if (societyId == null) return;
    try {
      await ref.read(membershipRepositoryProvider).updateStatus(societyId, membership.id, status);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.manageMembers)),
      body: MaxWidthBox(
        child: RefreshIndicator(
          onRefresh: _load,
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? Center(child: Text(_error!))
              : _pending.isEmpty
              ? ListView(
                  children: [
                    Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(context.l10n.noPendingJoinRequests),
                    ),
                  ],
                )
              : ListView.builder(
                  itemCount: _pending.length,
                  itemBuilder: (context, index) {
                    final membership = _pending[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: ListTile(
                        leading: UserAvatar(avatarUrl: membership.user?.avatarUrl, radius: 18),
                        title: Text(membership.user?.name ?? context.l10n.someone),
                        // Tap to open their profile, where you can message or
                        // call them in-app before deciding (no number shown).
                        onTap: () => context.push('/home/users/${membership.userId}'),
                        subtitle: Text(
                          membership.collegeEmail != null
                              ? context.l10n.claimedCollegeEmail('${membership.collegeEmail}')
                              : membership.unitNumber != null
                              ? context.l10n.unit('${membership.unitNumber}')
                              : context.l10n.noUnitSpecified,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.check_circle, color: Colors.green),
                              tooltip: context.l10n.approve,
                              onPressed: () => _decide(membership, MembershipStatus.approved),
                            ),
                            IconButton(
                              icon: const Icon(Icons.cancel, color: Colors.red),
                              tooltip: context.l10n.reject,
                              onPressed: () => _decide(membership, MembershipStatus.rejected),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}

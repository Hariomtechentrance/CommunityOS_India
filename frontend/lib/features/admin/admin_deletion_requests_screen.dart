import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/relative_time.dart';
import '../../core/widgets/max_width_box.dart';
import 'admin_repository.dart';

/// Requests from the public niikat.com/delete-account form. Workflow:
/// contact the account owner to confirm it's really them (Verifying), then
/// delete the account from "View account" and mark the request Completed -
/// or Rejected if it can't be verified.
class AdminDeletionRequestsScreen extends ConsumerStatefulWidget {
  const AdminDeletionRequestsScreen({super.key});

  @override
  ConsumerState<AdminDeletionRequestsScreen> createState() => _AdminDeletionRequestsScreenState();
}

class _AdminDeletionRequestsScreenState extends ConsumerState<AdminDeletionRequestsScreen> {
  String? _status = 'PENDING';
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];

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
      final page = await ref.read(adminRepositoryProvider).listDeletionRequests(status: _status);
      setState(() => _items = (page['items'] as List).cast<Map<String, dynamic>>());
    } catch (e) {
      setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _setStatus(String id, String status) async {
    try {
      await ref.read(adminRepositoryProvider).setDeletionRequestStatus(id, status);
      _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Deletion requests')),
      body: MaxWidthBox(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final (value, label) in const [
                    ('PENDING', 'New'),
                    ('VERIFYING', 'Verifying'),
                    ('COMPLETED', 'Completed'),
                    ('REJECTED', 'Rejected'),
                    (null, 'All'),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: _status == value,
                      onSelected: (_) {
                        setState(() => _status = value);
                        _load();
                      },
                    ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                'Confirm with the account owner (reply from the registered email/phone) before deleting. '
                'Google Play and our policy promise completion within 30 days.',
                style: TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _load,
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? ListView(children: [Padding(padding: const EdgeInsets.all(24), child: Text(_error!))])
                    : _items.isEmpty
                    ? ListView(children: const [Padding(padding: EdgeInsets.all(24), child: Text('No requests.'))])
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 24),
                        itemCount: _items.length,
                        itemBuilder: (context, i) => _card(_items[i]),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(Map<String, dynamic> r) {
    final user = r['matchedUser'] as Map<String, dynamic>?;
    final created = DateTime.parse(r['createdAt'] as String);
    final ageDays = DateTime.now().difference(created).inDays;
    final status = r['status'] as String;
    final open = status == 'PENDING' || status == 'VERIFYING';

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(r['contact'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                Text(
                  '$status · ${relativeTime(created)}',
                  style: TextStyle(color: open && ageDays >= 20 ? Colors.red : Colors.black54, fontSize: 12),
                ),
              ],
            ),
            if ((r['userIdText'] as String?)?.isNotEmpty ?? false) Text('User ID given: ${r['userIdText']}'),
            if ((r['reason'] as String?)?.isNotEmpty ?? false)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Reason: ${r['reason']}', style: const TextStyle(fontStyle: FontStyle.italic)),
              ),
            const SizedBox(height: 6),
            Text(
              user == null
                  ? 'No matching account found - reply asking which number/email they signed up with.'
                  : 'Matches: ${user['name'] ?? 'unnamed'}${user['username'] != null ? ' (@${user['username']})' : ''}'
                        '${user['email'] != null ? ' · ${user['email']}' : ''}${user['phone'] != null ? ' · ${user['phone']}' : ''}',
              style: TextStyle(color: user == null ? Colors.orange.shade800 : null),
            ),
            if (open && ageDays >= 20)
              const Text('Due soon: 30-day deadline', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (user != null)
                  OutlinedButton(
                    onPressed: () => context.push('/admin/users/${user['id']}'),
                    child: const Text('View account'),
                  ),
                if (status == 'PENDING')
                  TextButton(onPressed: () => _setStatus(r['id'] as String, 'VERIFYING'), child: const Text('Mark verifying')),
                if (open)
                  FilledButton(
                    onPressed: () => _setStatus(r['id'] as String, 'COMPLETED'),
                    child: const Text('Mark completed'),
                  ),
                if (open)
                  TextButton(onPressed: () => _setStatus(r['id'] as String, 'REJECTED'), child: const Text('Reject')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

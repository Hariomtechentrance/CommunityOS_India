import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api_client.dart';
import '../../models/society.dart';
import 'society_repository.dart';

import 'package:frontend/l10n/l10n.dart';

class SocietySearchScreen extends ConsumerStatefulWidget {
  const SocietySearchScreen({super.key});

  @override
  ConsumerState<SocietySearchScreen> createState() => _SocietySearchScreenState();
}

class _SocietySearchScreenState extends ConsumerState<SocietySearchScreen> {
  final _queryController = TextEditingController();
  final _pincodeController = TextEditingController();
  SocietyType? _type;
  bool _loading = false;
  String? _error;
  List<Society>? _results;

  Future<void> _search() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await ref
          .read(societyRepositoryProvider)
          .search(
            query: _queryController.text.trim(),
            pincode: _pincodeController.text.trim(),
            type: _type,
          );
      setState(() => _results = results);
    } catch (e) {
      setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _queryController.dispose();
    _pincodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.findYourSociety)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<SocietyType?>(
                  segments: [
                    ButtonSegment(value: null, label: Text(context.l10n.all)),
                    ButtonSegment(
                      value: SocietyType.apartment,
                      label: Text(context.l10n.apartments),
                    ),
                    ButtonSegment(value: SocietyType.college, label: Text(context.l10n.colleges)),
                    ButtonSegment(value: SocietyType.business, label: Text(context.l10n.local)),
                  ],
                  selected: {_type},
                  onSelectionChanged: (s) => setState(() => _type = s.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _queryController,
                  decoration: InputDecoration(
                    labelText: _type == SocietyType.college
                        ? context.l10n.collegeName
                        : context.l10n.societyName,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _pincodeController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: context.l10n.pincode,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _loading ? null : _search,
                  child: _loading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(context.l10n.search),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
                const SizedBox(height: 16),
                if (_results != null)
                  if (_results!.isEmpty)
                    Text(context.l10n.noSocietiesFoundTryCreatingOne)
                  else
                    ..._results!.map(
                      (society) => Card(
                        child: ListTile(
                          leading: Icon(
                            society.type == SocietyType.college ? Icons.school : Icons.apartment,
                          ),
                          title: Text(society.name),
                          subtitle: Text(
                            '${society.addressLine}, ${society.city}, ${society.state} - ${society.pincode}',
                          ),
                          trailing: FilledButton(
                            onPressed: () => context.push('/societies/join', extra: society),
                            child: Text(context.l10n.join),
                          ),
                        ),
                      ),
                    ),
                const SizedBox(height: 24),
                OutlinedButton(
                  onPressed: () => context.push('/societies/create'),
                  child: Text(context.l10n.createANewSociety),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

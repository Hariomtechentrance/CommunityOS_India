import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api_client.dart';
import 'goal_communities_repository.dart';

import 'package:frontend/l10n/l10n.dart';

class CreateGoalCommunityScreen extends ConsumerStatefulWidget {
  const CreateGoalCommunityScreen({super.key});

  @override
  ConsumerState<CreateGoalCommunityScreen> createState() => _CreateGoalCommunityScreenState();
}

class _CreateGoalCommunityScreenState extends ConsumerState<CreateGoalCommunityScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _categoryController = TextEditingController();
  final _joinCostController = TextEditingController(text: '0');
  int _durationDays = 30;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _categoryController.dispose();
    _joinCostController.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_titleController.text.trim().isEmpty || _descriptionController.text.trim().isEmpty) {
      setState(() => _error = l10n.titleAndDescriptionAreRequired);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(goalCommunitiesRepositoryProvider)
          .create(
            title: _titleController.text.trim(),
            description: _descriptionController.text.trim(),
            durationDays: _durationDays,
            category: _categoryController.text.trim(),
            joinCostCoins: int.tryParse(_joinCostController.text.trim()) ?? 0,
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.startAGoalCommunity)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _titleController,
            decoration: InputDecoration(
              labelText: context.l10n.title,
              hintText: context.l10n.text100DaysCodingChallenge,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _descriptionController,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: context.l10n.description,
              hintText: context.l10n.whatCountsAsACheckIn,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _categoryController,
            decoration: InputDecoration(
              labelText: context.l10n.categoryOptional,
              hintText: context.l10n.codingFitnessReading,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            context.l10n.durationDays(_durationDays),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Slider(
            value: _durationDays.toDouble(),
            min: 7,
            max: 365,
            divisions: 358,
            label: context.l10n.days(_durationDays),
            onChanged: (v) => setState(() => _durationDays = v.round()),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _joinCostController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: context.l10n.joinCostCoinsOptional,
              hintText: context.l10n.text0FreeToJoin,
              helperText: context.l10n.paidOnceWhenSomeoneJoinsGoes,
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _create,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(context.l10n.start),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api_client.dart';
import '../../core/session/session_controller.dart';
import '../../core/widgets/max_width_box.dart';
import '../../models/job.dart';
import 'jobs_repository.dart';

import 'package:frontend/l10n/l10n.dart';

class CreateJobScreen extends ConsumerStatefulWidget {
  const CreateJobScreen({super.key});

  @override
  ConsumerState<CreateJobScreen> createState() => _CreateJobScreenState();
}

class _CreateJobScreenState extends ConsumerState<CreateJobScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _companyController = TextEditingController();
  final _salaryMinController = TextEditingController();
  final _salaryMaxController = TextEditingController();
  final _locationController = TextEditingController();
  final _phoneController = TextEditingController();
  JobType _jobType = JobType.fullTime;
  String _salaryPeriod = 'monthly';
  bool _submitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _companyController.dispose();
    _salaryMinController.dispose();
    _salaryMaxController.dispose();
    _locationController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final area = ref.read(sessionControllerProvider).value?.user?.area;
    if (area == null) return;
    if (_titleController.text.trim().isEmpty || _descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.titleAndDescriptionAreRequired)));
      return;
    }

    setState(() => _submitting = true);
    try {
      await ref
          .read(jobsRepositoryProvider)
          .create(
            area: area,
            title: _titleController.text.trim(),
            description: _descriptionController.text.trim(),
            companyName: _companyController.text.trim(),
            jobType: _jobType,
            salaryMin: int.tryParse(_salaryMinController.text.trim()),
            salaryMax: int.tryParse(_salaryMaxController.text.trim()),
            salaryPeriod: _salaryPeriod,
            location: _locationController.text.trim(),
            contactPhone: _phoneController.text.trim(),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.jobPosted)));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.postAJob)),
      body: MaxWidthBox(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              spacing: 8,
              children: allJobTypes
                  .map(
                    (type) => ChoiceChip(
                      label: Text(jobTypeLabel(type)),
                      selected: _jobType == type,
                      onSelected: (_) => setState(() => _jobType = type),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: context.l10n.title,
                hintText: context.l10n.deliveryStaffNeeded,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descriptionController,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: context.l10n.description,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _companyController,
              decoration: InputDecoration(
                labelText: context.l10n.companyBusinessNameOptional,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _salaryMinController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: context.l10n.salaryMinOptional,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _salaryMaxController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: context.l10n.salaryMaxOptional,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _salaryPeriod,
              decoration: InputDecoration(
                labelText: context.l10n.salaryPeriod,
                border: OutlineInputBorder(),
              ),
              items: [
                DropdownMenuItem(value: 'monthly', child: Text(context.l10n.monthly)),
                DropdownMenuItem(value: 'daily', child: Text(context.l10n.daily)),
                DropdownMenuItem(value: 'project', child: Text(context.l10n.perProject)),
              ],
              onChanged: (v) => setState(() => _salaryPeriod = v ?? 'monthly'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _locationController,
              decoration: InputDecoration(
                labelText: context.l10n.locationOptional,
                hintText: context.l10n.nearSatpurMidcSignal,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: context.l10n.contactPhoneOptional,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(context.l10n.postJob),
            ),
          ],
        ),
      ),
    );
  }
}

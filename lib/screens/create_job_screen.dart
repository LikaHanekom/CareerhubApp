import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/create_job_request.dart';
import '../providers/employer_job_providers.dart';
import '../providers/auth_notifier.dart';
import '../models/auth_state.dart';

class CreateJobScreen extends ConsumerStatefulWidget {
  const CreateJobScreen({super.key});

  @override
  ConsumerState<CreateJobScreen> createState() => _CreateJobScreenState();
}

class _CreateJobScreenState extends ConsumerState<CreateJobScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _salaryMinController = TextEditingController();
  final _salaryMaxController = TextEditingController();

  String _type = 'FullTime';
  DateTime? _expiresAt;

  static const _typeOptions = ['FullTime', 'PartTime', 'Contract', 'Internship'];

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    _salaryMinController.dispose();
    _salaryMaxController.dispose();
    super.dispose();
  }

  Future<void> _pickExpiryDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _expiresAt = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_expiresAt == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose an expiry date.')),
      );
      return;
    }

    final authState = ref.read(authProvider).asData?.value;
    if (authState is! Authenticated || !authState.user.isEmployer) return;

    final companyId = authState.user.companyId!; // safe: isEmployer checked above

    final request = CreateJobRequest(
      title: _titleController.text.trim(),
      companyId: companyId,
      expiresAt: _expiresAt!,
      location: _locationController.text.trim(),
      description: _descriptionController.text.trim(),
      type: _type,
      salaryMin: double.tryParse(_salaryMinController.text.trim()),
      salaryMax: double.tryParse(_salaryMaxController.text.trim()),
    );

    final ok = await ref.read(createJobControllerProvider.notifier).submit(request);
    if (!mounted) return;

    if (ok) {
      context.pop();
    } else {
      final error = ref.read(createJobControllerProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.error?.toString() ?? 'Failed to create listing.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final submitState = ref.watch(createJobControllerProvider);
    final isSubmitting = submitState.isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('New Listing')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Job title'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _locationController,
              decoration: const InputDecoration(labelText: 'Location'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Employment type'),
              items: _typeOptions
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) => setState(() => _type = v ?? _type),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 5,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _salaryMinController,
                    decoration: const InputDecoration(labelText: 'Salary min (optional)'),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _salaryMaxController,
                    decoration: const InputDecoration(labelText: 'Salary max (optional)'),
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      final min = double.tryParse(_salaryMinController.text.trim());
                      final max = double.tryParse(v?.trim() ?? '');
                      if (min != null && max != null && max < min) {
                        return 'Max must be ≥ min';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(_expiresAt == null
                  ? 'Choose expiry date'
                  : 'Expires: ${_expiresAt!.toLocal().toString().split(' ').first}'),
              trailing: const Icon(Icons.calendar_today),
              onTap: _pickExpiryDate,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: isSubmitting ? null : _submit,
              child: isSubmitting
                  ? const SizedBox(
                  height: 20, width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Post Listing'),
            ),
          ],
        ),
      ),
    );
  }
}
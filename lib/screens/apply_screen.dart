import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';

import '../models/auth_state.dart';
import '../models/job.dart';
import '../providers/auth_notifier.dart';
import '../providers/applications_notifier.dart'; // generates applicationsProvider (riverpod_generator strips the "Notifier" suffix)
import '../providers/jobs_notifier.dart'; // generates jobsProvider

/// Resolves jobId -> Job the same way JobDetailScreen does (watching the
/// raw jobsProvider rather than any filtered/visible variant, since this
/// screen can be reached directly, e.g. via a restored route on relaunch).
class ApplyScreen extends ConsumerWidget {
  const ApplyScreen({super.key, required this.jobId});

  final String jobId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobsAsync = ref.watch(jobsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Apply for this job')),
      body: jobsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Text(err.toString().replaceFirst('Exception: ', '')),
        ),
        data: (jobs) {
          Job? job;
          for (final j in jobs) {
            if (j.id == jobId) {
              job = j;
              break;
            }
          }

          if (job == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.search_off, size: 48),
                  const SizedBox(height: 8),
                  Text('No job found with id "$jobId".'),
                ],
              ),
            );
          }

          return _ApplyForm(job: job);
        },
      ),
    );
  }
}

class _ApplyForm extends HookConsumerWidget {
  const _ApplyForm({required this.job});

  final Job job;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Stable across rebuilds — created once, survives every build of
    // this widget until it unmounts. If this were a plain local
    // variable, a new GlobalKey would be created on every build and
    // FormBuilder would be unmounted/remounted, wiping field state.
    final formKey = useMemoized(() => GlobalKey<FormBuilderState>());

    // One-time read — the logged-in user's email doesn't change while
    // this screen is open, so ref.watch would just be an unnecessary
    // subscription.
    final authState = ref.read(authProvider).asData?.value;
    final userEmail = authState is Authenticated ? authState.user.email : null;

    // Tracks in-flight submission so we can disable the button and
    // show a spinner instead of letting someone double-tap and fire
    // two POSTs.
    final isSubmitting = useState(false);

    Future<void> submit() async {
      final isValid = formKey.currentState?.saveAndValidate() ?? false;
      if (!isValid) return;

      final applicantId = authState is Authenticated ? authState.user.id : null;
      if (applicantId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You must be logged in to apply.')),
        );
        return;
      }

      final values = formKey.currentState!.value;
      final startDate = values['start_date'] as DateTime;

      // applyToJob() wants these precomputed rather than a raw date.
      final today = DateTime.now();
      final startDay = DateTime(startDate.year, startDate.month, startDate.day);
      final todayDay = DateTime(today.year, today.month, today.day);
      final daysUntilStart = startDay.difference(todayDay).inDays;
      final availableImmediately = daysUntilStart <= 0;
      final noticePeriodWeeks =
      availableImmediately ? 0 : (daysUntilStart / 7).ceil();

      isSubmitting.value = true;

      // Goes through the notifier (not the repository directly) so a
      // successful submit also triggers refresh() — otherwise the
      // applications list wouldn't reflect the new entry until some
      // unrelated rebuild happened to refetch it.
      try {
        await ref.read(applicationsProvider.notifier).apply(
          job: job,
          applicantId: applicantId,
          fullName: values['full_name'] as String,
          email: values['email'] as String,
          phone: values['phone'] as String?,
          yearsOfExperience: int.parse(values['years_experience'] as String),
          coverLetter: values['cover_letter'] as String,
          linkedInUrl: values['linkedin_url'] as String?,
          availableImmediately: availableImmediately,
          noticePeriodWeeks: noticePeriodWeeks,
        );

        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Application submitted!')),
        );
        Navigator.of(context).pop();
      } catch (e) {
        if (!context.mounted) return;
        // apply() rethrows as Exception(message) — strip the "Exception: "
        // prefix so the snackbar shows just the server's message.
        final message = e.toString().replaceFirst('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      } finally {
        if (context.mounted) isSubmitting.value = false;
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: FormBuilder(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FormBuilderTextField(
              name: 'full_name',
              decoration: const InputDecoration(labelText: 'Full name'),
              validator: FormBuilderValidators.compose([
                FormBuilderValidators.required(
                  errorText: 'This field is required.',
                ),
                FormBuilderValidators.minLength(2),
              ]),
            ),
            const SizedBox(height: 16),

            FormBuilderTextField(
              name: 'email',
              initialValue: userEmail,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
              validator: FormBuilderValidators.compose([
                FormBuilderValidators.required(
                  errorText: 'This field is required.',
                ),
                FormBuilderValidators.email(),
              ]),
            ),
            const SizedBox(height: 16),

            // Optional in the backend DTO (Phone is `string?`), so no
            // required validator here.
            FormBuilderTextField(
              name: 'phone',
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone (optional)',
              ),
            ),
            const SizedBox(height: 16),

            FormBuilderTextField(
              name: 'cover_letter',
              minLines: 5,
              maxLines: 10,
              decoration: const InputDecoration(
                labelText: 'Cover letter',
                alignLabelWithHint: true,
              ),
              validator: FormBuilderValidators.compose([
                FormBuilderValidators.required(
                  errorText: 'This field is required.',
                ),
                FormBuilderValidators.minLength(
                  50,
                  errorText: 'Cover letter must be at least 50 characters.',
                ),
              ]),
            ),
            const SizedBox(height: 16),

            FormBuilderTextField(
              name: 'years_experience',
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Years of experience',
              ),
              validator: FormBuilderValidators.compose([
                FormBuilderValidators.required(
                  errorText: 'This field is required.',
                ),
                    (value) {
                  final parsed = int.tryParse(value ?? '');
                  if (parsed == null || parsed < 0) {
                    return 'Enter a valid non-negative number';
                  }
                  return null;
                },
              ]),
            ),
            const SizedBox(height: 16),

            FormBuilderDateTimePicker(
              name: 'start_date',
              inputType: InputType.date,
              decoration: const InputDecoration(
                labelText: 'Earliest start date',
              ),
              validator: FormBuilderValidators.compose([
                FormBuilderValidators.required(
                  errorText: 'This field is required.',
                ),
                    (value) {
                  if (value == null) return 'Please select a date';
                  final today = DateTime.now().copyWith(
                    hour: 0,
                    minute: 0,
                    second: 0,
                    millisecond: 0,
                    microsecond: 0,
                  );
                  final selected = value.copyWith(
                    hour: 0,
                    minute: 0,
                    second: 0,
                    millisecond: 0,
                    microsecond: 0,
                  );
                  if (selected.isBefore(today)) {
                    return 'Start date cannot be in the past';
                  }
                  return null;
                },
              ]),
            ),
            const SizedBox(height: 16),

            // Renamed from "portfolio_url" — the backend DTO only has
            // LinkedInUrl, so this now actually asks for what it sends.
            FormBuilderTextField(
              name: 'linkedin_url',
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'LinkedIn URL (optional)',
              ),
              validator: (value) {
                if (value == null || value.isEmpty) return null;
                return FormBuilderValidators.url(
                  errorText: 'Enter a valid URL.',
                )(value);
              },
            ),
            const SizedBox(height: 16),

            FormBuilderCheckbox(
              name: 'terms',
              title: const Text(
                'I confirm my application is accurate and complete.',
              ),
              validator: (value) {
                if (value != true) {
                  return 'You must confirm before submitting';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),

            FilledButton(
              onPressed: isSubmitting.value ? null : submit,
              child: isSubmitting.value
                  ? const SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : const Text('Submit application'),
            ),
          ],
        ),
      ),
    );
  }
}

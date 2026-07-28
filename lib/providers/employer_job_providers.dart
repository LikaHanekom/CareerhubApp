import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../models/job.dart';
import '../models/create_job_request.dart';
import '../data/jobs_repository.dart';
import '../data/api_result.dart';
import 'auth_notifier.dart';
import '../models/auth_state.dart';

part 'employer_job_providers.g.dart';

/// The logged-in employer's own listings, including inactive/expired ones.
/// Mirrors the shape/pattern of jobsProvider (AsyncNotifier + refresh()),
/// but scoped to companyId and includeInactive:true so nothing gets
/// silently hidden from the employer viewing their own dashboard.
@riverpod
class EmployerJobs extends _$EmployerJobs {
  @override
  Future<List<Job>> build() async {
    final authState = ref.watch(authProvider).asData?.value;
    if (authState is! Authenticated || !authState.user.isEmployer) return [];

    final companyId = authState.user.companyId!;
    final repo = ref.watch(jobsRepositoryProvider);
    final result = await repo.getJobs(companyId: companyId, includeInactive: true);

    return switch (result) {
      Success(:final data) => data,
      NetworkFailure(:final message) => throw Exception(message),
      ServerFailure(:final message) => throw Exception(message),
      UnknownFailure(:final message) => throw Exception(message),
    };
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}

/// One-shot submission state for the create-job form. Not a data provider —
/// just tracks in-flight/error/success so CreateJobScreen can show a
/// spinner and disable the submit button without managing that locally.
@riverpod
class CreateJobController extends _$CreateJobController {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> submit(CreateJobRequest request) async {
    state = const AsyncLoading();
    final repo = ref.read(jobsRepositoryProvider);
    final result = await repo.createJob(request);

    return switch (result) {
      Success() => () {
        state = const AsyncData(null);
        ref.invalidate(employerJobsProvider);
        return true;
      }(),
      NetworkFailure(:final message) => () {
        state = AsyncError(message, StackTrace.current);
        return false;
      }(),
      ServerFailure(:final message) => () {
        state = AsyncError(message, StackTrace.current);
        return false;
      }(),
      UnknownFailure(:final message) => () {
        state = AsyncError(message, StackTrace.current);
        return false;
      }(),
    };
  }
}
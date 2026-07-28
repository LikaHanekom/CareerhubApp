import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../data/api_result.dart';
import '../data/application_repository.dart';
import '../data/auth_repository.dart';
import '../providers/auth_provider.dart'; // for onUnauthenticatedProvider/ for onUnauthenticatedProvider
import '../models/job_application.dart';
import '../models/job.dart';
import '../models/auth_state.dart';
import 'auth_notifier.dart';

part 'applications_notifier.g.dart';

@riverpod
class ApplicationsNotifier extends _$ApplicationsNotifier {
  @override
  Future<List<JobApplication>> build() async {
    final repository = ref.watch(applicationsRepositoryProvider);
    final authRepository = ref.read(authRepositoryProvider);
    final onUnauthenticated = ref.read(onUnauthenticatedProvider);

    final authState = ref.read(authProvider).value;

    if (authState is! Authenticated) {
      return [];
    }

    final applicantId = authState.user.id;

    final cachedData = repository.getCachedApplications();

    if (cachedData.isNotEmpty) {
      state = AsyncData(cachedData);
    }

    final result = await repository.fetchAndCacheApplications(
      applicantId: applicantId,
    );

    if (result case ServerFailure(statusCode: 401)) {
      await authRepository.logout();
      onUnauthenticated();
      throw Exception('Your session has expired. Please log in again.');
    }

    return switch (result) {
      Success(:final data) => data,
      NetworkFailure(:final message) ||
      ServerFailure(:final message) ||
      UnknownFailure(:final message) =>
      cachedData.isNotEmpty ? cachedData : throw Exception(message),
    };
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    ref.invalidateSelf();
    await future;
  }

  Future<void> apply({
    required Job job,
    required String applicantId,
    required String fullName,
    required String email,
    String? phone,
    required int yearsOfExperience,
    required String coverLetter,
    String? linkedInUrl,
    required bool availableImmediately,
    required int noticePeriodWeeks,
  }) async {
    final repository = ref.read(applicationsRepositoryProvider);
    final authRepository = ref.read(authRepositoryProvider);
    final onUnauthenticated = ref.read(onUnauthenticatedProvider);

    final result = await repository.applyToJob(
      job: job,
      applicantId: applicantId,
      fullName: fullName,
      email: email,
      phone: phone,
      yearsOfExperience: yearsOfExperience,
      coverLetter: coverLetter,
      linkedInUrl: linkedInUrl,
      availableImmediately: availableImmediately,
      noticePeriodWeeks: noticePeriodWeeks,
    );

    if (result case ServerFailure(statusCode: 401)) {
      await authRepository.logout();
      onUnauthenticated();
      throw Exception('Your session has expired. Please log in again.');
    }

    switch (result) {
      case Success():
        ref.invalidateSelf();
        return;
      case NetworkFailure(:final message) ||
      ServerFailure(:final message) ||
      UnknownFailure(:final message):
        throw Exception(message);
    }
  }
}
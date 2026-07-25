import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:careerhub/data/jobs_repository.dart';
import 'package:careerhub/data/api_result.dart';
import 'package:careerhub/models/job.dart';
import 'package:careerhub/providers/jobs_notifier.dart';

class MockJobsRepository extends Mock implements JobsRepository {}

// Top-level fixtures — shared across tests, never rebuilt per-test, so a
// change to the Job model can't cause the same "fixture" to silently
// diverge between two tests that were each constructing their own copy.
final _fixtureJobs = <Job>[
  Job(
    id: '1',
    title: 'Flutter Developer',
    company: 'Acme Corp',
    location: 'Remote',
    salary: 45000,
    employmentType: 'Full-time',
    isOpen: true,
  ),
  Job(
    id: '2',
    title: 'Backend Engineer',
    company: 'Widgets Inc',
    location: 'Cape Town',
    salary: 50000,
    employmentType: 'Contract',
    isOpen: true,
  ),
];

void main() {
  late MockJobsRepository mockRepository;

  setUp(() {
    mockRepository = MockJobsRepository();
  });

  // Shared container builder — overrides jobsRepositoryProvider with the
  // mock and registers disposal, so every test gets a clean Riverpod
  // world without duplicating this setup inline.
  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [jobsRepositoryProvider.overrideWithValue(mockRepository)],
      // AsyncNotifier retries a failed build automatically with backoff.
      // That's desirable in production, but in tests it makes failures
      // non-deterministic — a retry can silently succeed before our
      // assertion runs, or keep retrying until the test times out.
      // Disabling it here means one failed build stays failed.
      retry: (retryCount, error) => null,
    );
    addTearDown(container.dispose);
    // jobsProvider is autoDispose. Reading .future without an active
    // listener lets Riverpod schedule disposal the moment the read
    // resolves, which races with error emission and throws a StateError
    // instead of the notifier's real exception. A no-op listener keeps
    // the provider alive for the container's lifetime, matching how a
    // real widget's ref.watch would behave.
    container.listen(jobsProvider, (_, __) {});
    return container;
  }

  group('JobsNotifier', () {
    test(
      'transitions from loading to data when getJobsRepository returns Success',
          () async {
        when(() => mockRepository.getCachedJobs())
            .thenAnswer((_) async => <Job>[]);
        when(() => mockRepository.getJobs())
            .thenAnswer((_) async => Success(_fixtureJobs));

        final container = makeContainer();

        expect(container.read(jobsProvider), const AsyncLoading<List<Job>>());

        final result = await container.read(jobsProvider.future);

        expect(result, _fixtureJobs);
        expect(container.read(jobsProvider).value, _fixtureJobs);
        verify(() => mockRepository.getJobs()).called(1);
      },
    );

    test(
      'transitions from loading to error when getJobsRepository returns Failure',
          () async {
        when(() => mockRepository.getCachedJobs())
            .thenAnswer((_) async => <Job>[]);
        when(() => mockRepository.getJobs()).thenAnswer(
              (_) async => const NetworkFailure('No internet connection.'),
        );

        final container = makeContainer();

        expect(container.read(jobsProvider), const AsyncLoading<List<Job>>());

        await expectLater(
          container.read(jobsProvider.future),
          throwsA(isA<Exception>()),
        );

        expect(container.read(jobsProvider), isA<AsyncError<List<Job>>>());
        verify(() => mockRepository.getJobs()).called(1);
      },
    );

    test('recovers to data after refresh() following an error', () async {
      var callCount = 0;

      when(() => mockRepository.getCachedJobs())
          .thenAnswer((_) async => <Job>[]);
      when(() => mockRepository.getJobs()).thenAnswer((_) async {
        callCount++;
        if (callCount == 1) {
          return const ServerFailure('Server error.', 500);
        }
        return Success(_fixtureJobs);
      });

      final container = makeContainer();

      // First build fails.
      await expectLater(
        container.read(jobsProvider.future),
        throwsA(isA<Exception>()),
      );
      expect(container.read(jobsProvider), isA<AsyncError<List<Job>>>());

      // refresh() invalidates and rebuilds — second call succeeds.
      await container.read(jobsProvider.notifier).refresh();

      expect(container.read(jobsProvider).value, _fixtureJobs);
      verify(() => mockRepository.getJobs()).called(2);
    });
  });
}

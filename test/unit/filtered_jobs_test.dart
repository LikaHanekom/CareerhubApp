import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:careerhub/models/job.dart';
import 'package:careerhub/providers/jobs_notifier.dart';
import 'package:careerhub/providers/job_providers.dart'
    show filteredJobsProvider;
import 'package:careerhub/providers/filter_notifier.dart';
import 'package:careerhub/core/prefs_provider.dart';

// Subclass-override pattern: no repository, no mocktail — we hardcode
// build() to return data synchronously, so filteredJobsProvider's own
// filtering logic is the only thing under test.
class FakeJobsNotifier extends JobsNotifier {
  @override
  Future<List<Job>> build() async => _fixtureJobs;
}

// Fixture set: two distinct filter categories that match the real
// filter chip options from Assignment 3.1 ('All', 'Remote', 'Full-time'),
// plus one job that matches neither non-'All' filter, so 'All' vs a
// specific filter are meaningfully different lengths.
final _fixtureJobs = <Job>[
  Job(
    id: '1',
    title: 'Flutter Developer',
    company: 'Acme Corp',
    location: 'Cape Town',
    employmentType: 'Full-time',
    isOpen: true,
  ),
  Job(
    id: '2',
    title: 'Backend Engineer',
    company: 'Widgets Inc',
    location: 'Remote',
    employmentType: 'Contract',
    isOpen: true,
  ),
  Job(
    id: '3',
    title: 'QA Analyst',
    company: 'Beta Ltd',
    location: 'Johannesburg',
    employmentType: 'Contract',
    isOpen: true,
  ),
];

void main() {
  Future<ProviderContainer> makeContainer() async {
    // FilterNotifier.build() reads prefsProvider, which throws unless
    // overridden — mock SharedPreferences so filterProvider can build.
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final container = ProviderContainer(
      overrides: [
        jobsProvider.overrideWith(FakeJobsNotifier.new),
        prefsProvider.overrideWithValue(prefs),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  group('filteredJobsProvider', () {
    test('All filter returns the full list', () async {
      final container = await makeContainer();
      await container.read(jobsProvider.future);

      final result = container.read(filteredJobsProvider).value;

      expect(result, isNotNull);
      expect(result!.length, _fixtureJobs.length);
    });

    test('a specific filter returns only the matching subset', () async {
      final container = await makeContainer();
      await container.read(jobsProvider.future);

      container.read(filterProvider.notifier).select('Full-time');
      final result = container.read(filteredJobsProvider).value;

      expect(result, isNotNull);
      expect(result!.length, 1);
      expect(result.single.id, '1');
      expect(result.any((job) => job.id == '2'), isFalse);
      expect(result.any((job) => job.id == '3'), isFalse);
    });

    test('changing the filter updates the result', () async {
      final container = await makeContainer();
      await container.read(jobsProvider.future);

      container.read(filterProvider.notifier).select('Full-time');
      final firstResult = container.read(filteredJobsProvider).value;

      container.read(filterProvider.notifier).select('Remote');
      final secondResult = container.read(filteredJobsProvider).value;

      expect(firstResult, isNot(equals(secondResult)));
      expect(firstResult!.every((job) => job.employmentType == 'Full-time'),
          isTrue);
      expect(secondResult!.every((job) => job.location == 'Remote'), isTrue);
    });
  });
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../services/application_hub_service.dart';
import 'applications_notifier.dart';

/// Plain (non-generated) Provider — deliberately not @riverpod, since
/// this needs to run its connect() side effect exactly once when first
/// watched, and be torn down via ref.onDispose when the /applications
/// screen leaves the widget tree.
final applicationHubProvider = Provider<ApplicationHubService>((ref) {
  final service = ApplicationHubService();

  service.connect(() {
    // Invalidate rather than mutate in place — the notifier's build()
    // will re-fetch from fetchAndCacheApplications(), which is the
    // simplest correct behaviour for this assignment. Part 8's Stretch C
    // covers in-place mutation as an alternative for the employer
    // dashboard.
    ref.invalidate(applicationsProvider);
  });

  ref.onDispose(() {
    service.disconnect();
  });

  return service;
});
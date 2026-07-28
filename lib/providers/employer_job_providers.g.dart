// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'employer_job_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The logged-in employer's own listings, including inactive/expired ones.
/// Mirrors the shape/pattern of jobsProvider (AsyncNotifier + refresh()),
/// but scoped to companyId and includeInactive:true so nothing gets
/// silently hidden from the employer viewing their own dashboard.

@ProviderFor(EmployerJobs)
final employerJobsProvider = EmployerJobsProvider._();

/// The logged-in employer's own listings, including inactive/expired ones.
/// Mirrors the shape/pattern of jobsProvider (AsyncNotifier + refresh()),
/// but scoped to companyId and includeInactive:true so nothing gets
/// silently hidden from the employer viewing their own dashboard.
final class EmployerJobsProvider
    extends $AsyncNotifierProvider<EmployerJobs, List<Job>> {
  /// The logged-in employer's own listings, including inactive/expired ones.
  /// Mirrors the shape/pattern of jobsProvider (AsyncNotifier + refresh()),
  /// but scoped to companyId and includeInactive:true so nothing gets
  /// silently hidden from the employer viewing their own dashboard.
  EmployerJobsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'employerJobsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$employerJobsHash();

  @$internal
  @override
  EmployerJobs create() => EmployerJobs();
}

String _$employerJobsHash() => r'4b61a51b74968dad27393de73658920f225d6d95';

/// The logged-in employer's own listings, including inactive/expired ones.
/// Mirrors the shape/pattern of jobsProvider (AsyncNotifier + refresh()),
/// but scoped to companyId and includeInactive:true so nothing gets
/// silently hidden from the employer viewing their own dashboard.

abstract class _$EmployerJobs extends $AsyncNotifier<List<Job>> {
  FutureOr<List<Job>> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<List<Job>>, List<Job>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<Job>>, List<Job>>,
              AsyncValue<List<Job>>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// One-shot submission state for the create-job form. Not a data provider —
/// just tracks in-flight/error/success so CreateJobScreen can show a
/// spinner and disable the submit button without managing that locally.

@ProviderFor(CreateJobController)
final createJobControllerProvider = CreateJobControllerProvider._();

/// One-shot submission state for the create-job form. Not a data provider —
/// just tracks in-flight/error/success so CreateJobScreen can show a
/// spinner and disable the submit button without managing that locally.
final class CreateJobControllerProvider
    extends $NotifierProvider<CreateJobController, AsyncValue<void>> {
  /// One-shot submission state for the create-job form. Not a data provider —
  /// just tracks in-flight/error/success so CreateJobScreen can show a
  /// spinner and disable the submit button without managing that locally.
  CreateJobControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'createJobControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$createJobControllerHash();

  @$internal
  @override
  CreateJobController create() => CreateJobController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<void> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<void>>(value),
    );
  }
}

String _$createJobControllerHash() =>
    r'5b1cd51c70260c36493d7c9dd39fc9b2a916a14d';

/// One-shot submission state for the create-job form. Not a data provider —
/// just tracks in-flight/error/success so CreateJobScreen can show a
/// spinner and disable the submit button without managing that locally.

abstract class _$CreateJobController extends $Notifier<AsyncValue<void>> {
  AsyncValue<void> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, AsyncValue<void>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, AsyncValue<void>>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

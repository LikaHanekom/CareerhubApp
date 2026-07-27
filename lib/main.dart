import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar_community/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'router/app_router.dart';
import 'core/isar_provider.dart';
import 'core/prefs_provider.dart';
import 'data/job_application_isar.dart';
import 'data/job_cache.dart';
import 'config/app_config.dart';

void main() {
  runZonedGuarded<void>(() async {
    // Ensure engine bindings are ready for native plugins. This must be
    // the first statement inside the zone: it creates the
    // BinaryMessenger that Flutter's platform channels use to talk to
    // native code, and every plugin call below (path_provider,
    // shared_preferences, Isar's native bindings) goes through it.
    WidgetsFlutterBinding.ensureInitialized();

    // Routes Flutter framework errors (widget build exceptions,
    // assertion failures, missing ancestor widgets) to the same sink
    // Dart async errors go through below. FlutterError.presentError
    // keeps the red error screen in debug builds; _reportError is the
    // funnel that also forwards to crash reporting in production.
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      _reportError(details.exception, details.stack);
    };

    // Fetch local document directory for Isar storage
    final dir = await getApplicationDocumentsDirectory();

    //  Open Isar with both collection schemas: existing application cache
    //  plus the new job cache added in this assignment.
    final isar = await Isar.open(
      [JobApplicationIsarSchema, JobCacheSchema],
      directory: dir.path,
    );

    //  Initialize shared preferences for filter state
    final sharedPrefs = await SharedPreferences.getInstance();

    //debugRepaintRainbowEnabled = true;
    // Run the app with runtime overrides injected into ProviderScope
    runApp(
      ProviderScope(
        overrides: [
          isarProvider.overrideWithValue(isar),
          prefsProvider.overrideWithValue(sharedPrefs),
        ],
        child: const CareerHubApp(),
      ),
    );
  }, _reportError);
}

/// Single funnel for both error surfaces: FlutterError.onError above
/// (Flutter framework errors) and runZonedGuarded's second argument
/// (Dart async errors that escape try/catch — a Future that rejects
/// with no handler, a Stream error, an async function called without
/// await). In development this prints to the debug console only; in
/// production it forwards to a crash reporter.
///
/// Gated on AppConfig.isProduction — a compile-time constant baked into
/// the binary at build time — rather than a runtime flag stored in
/// shared preferences. A runtime flag lives in mutable storage on the
/// device: it could be tampered with, reset, or simply wrong if a
/// dev-build APK is ever installed with a stale preferences file,
/// silently flipping crash reporting on in a debug build or off in a
/// release build. A compile-time constant can't be altered by anything
/// running inside the already-compiled binary.
void _reportError(Object error, StackTrace? stackTrace) {
  if (!AppConfig.isProduction) {
    debugPrint('[UNCAUGHT ERROR] $error');
    if (stackTrace != null) {
      debugPrint(stackTrace.toString());
    }
    return;
  }

  // TODO: FirebaseCrashlytics.instance.recordError(error, stackTrace, fatal: true);
  // — or the equivalent Sentry call — once a crash reporter is added.
}

class CareerHubApp extends ConsumerWidget {
  const CareerHubApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'CareerHub',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}

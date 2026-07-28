import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:go_router/go_router.dart';

import '../screens/create_job_screen.dart';
import '../screens/employer_dashboard_screen.dart';
import '../screens/home_screen.dart';
import '../screens/job_detail_screen.dart';
import '../screens/saved_screen.dart';
import '../widgets/scaffold_with_nav_bar.dart';
import '../screens/applications_screen.dart';
import '../screens/login_screen.dart';
import '../models/auth_state.dart';
import '../providers/auth_notifier.dart';
import '../providers/auth_provider.dart';
import '../screens/register_screen.dart';
import '../screens/apply_screen.dart';

part 'app_router.g.dart';

@riverpod
GoRouter router(Ref ref) {
  final authListenable = ref.watch(authStateListenableProvider);

  return GoRouter(
    initialLocation: '/jobs',
    refreshListenable: authListenable,
    redirect: (context, state) {
      final authValue = ref.read(authProvider);

      if (authValue.isLoading) return null;

      final authState = authValue.asData?.value;
      final isAuthenticated = authState is Authenticated;
      final isOnAuthFlow = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';

      if (!isAuthenticated && !isOnAuthFlow) return '/login';

      if (isAuthenticated && isOnAuthFlow) {
        // Send each role to its own home tab right after login.
        return authState.user.isEmployer ? '/dashboard' : '/jobs';
      }

      // A JobSeeker landing on an Employer-only route (or vice versa)
      // gets redirected to their own home instead of a broken screen.
      final isEmployerRoute = state.matchedLocation.startsWith('/dashboard');
      if (isAuthenticated && isEmployerRoute && !authState.user.isEmployer) {
        return '/jobs';
      }
      if (isAuthenticated && !isEmployerRoute && authState.user.isEmployer
          && (state.matchedLocation == '/jobs' || state.matchedLocation == '/saved'
              || state.matchedLocation == '/applications')) {
        return '/dashboard';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return ScaffoldWithNavBar(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/jobs',
                builder: (context, state) => const HomeScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (context, state) {
                      final id = state.pathParameters['id']!;
                      return JobDetailScreen(jobId: id);
                    },
                    routes: [
                      GoRoute(
                        path: 'apply',
                        builder: (context, state) {
                          final id = state.pathParameters['id']!;
                          return ApplyScreen(jobId: id);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/saved', builder: (context, state) => const SavedScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/applications', builder: (context, state) => const ApplicationsScreen()),
            ],
          ),
          // New Employer branch
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const EmployerDashboardScreen(),
                routes: [
                  GoRoute(
                    path: 'create',
                    builder: (context, state) => const CreateJobScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
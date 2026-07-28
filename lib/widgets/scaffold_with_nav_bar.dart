import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/auth_state.dart';
import '../providers/auth_notifier.dart';

class ScaffoldWithNavBar extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const ScaffoldWithNavBar({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).uri.toString();
    final onDetailScreen = RegExp(r'^/jobs/[^/]+$').hasMatch(location);

    final authState = ref.watch(authProvider).asData?.value;
    final isEmployer = authState is Authenticated && authState.user.isEmployer;

    // Branch indices are fixed by declaration order in app_router.dart:
    // 0 = /jobs, 1 = /saved, 2 = /applications, 3 = /dashboard.
    // Each role only ever sees a subset, so we map "displayed position"
    // to "actual branch index" explicitly rather than assuming they match.
    final destinations = isEmployer
        ? const [
      NavigationDestination(
        icon: Icon(Icons.dashboard_outlined),
        selectedIcon: Icon(Icons.dashboard),
        label: 'Dashboard',
      ),
    ]
        : const [
      NavigationDestination(
        icon: Icon(Icons.work_outline),
        selectedIcon: Icon(Icons.work),
        label: 'Jobs',
      ),
      NavigationDestination(
        icon: Icon(Icons.bookmark_outline),
        selectedIcon: Icon(Icons.bookmark),
        label: 'Saved',
      ),
      NavigationDestination(
        icon: Icon(Icons.description_outlined),
        selectedIcon: Icon(Icons.description),
        label: 'Applications',
      ),
    ];

    final branchIndices = isEmployer ? const [3] : const [0, 1, 2];

    final displayedIndex = branchIndices.indexOf(navigationShell.currentIndex);

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: (onDetailScreen || isEmployer)
          ? null
          : NavigationBar(
        selectedIndex: displayedIndex < 0 ? 0 : displayedIndex,
        destinations: destinations,
        onDestinationSelected: (displayedIdx) {
          final branchIndex = branchIndices[displayedIdx];
          navigationShell.goBranch(
            branchIndex,
            initialLocation: branchIndex == navigationShell.currentIndex,
          );
        },
      ),
    );
  }
}
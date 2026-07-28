import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/job.dart';
import '../providers/employer_job_providers.dart';
import '../providers/auth_notifier.dart';
import '../widgets/jobs_shimmer.dart';

class EmployerDashboardScreen extends ConsumerWidget {
  const EmployerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobsAsync = ref.watch(employerJobsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Listings'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(employerJobsProvider.notifier).refresh(),
          ),
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authProvider.notifier).logout(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/dashboard/create'),
        icon: const Icon(Icons.add),
        label: const Text('New Listing'),
      ),
      body: jobsAsync.when(
        loading: () => const JobsShimmer(),
        error: (err, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 8),
              Text(
                err.toString().replaceFirst('Exception: ', ''),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => ref.invalidate(employerJobsProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (jobs) {
          if (jobs.isEmpty) {
            return const Center(
              child: Text("You haven't posted any listings yet."),
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.read(employerJobsProvider.notifier).refresh(),
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: jobs.length,
              itemBuilder: (context, index) => _EmployerJobTile(job: jobs[index]),
            ),
          );
        },
      ),
    );
  }
}

class _EmployerJobTile extends StatelessWidget {
  final Job job;
  const _EmployerJobTile({required this.job});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        title: Text(job.title),
        subtitle: Text('${job.location} · ${job.displaySalary}'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Chip(
              label: Text(job.isOpen ? 'Active' : 'Closed'),
              backgroundColor: job.isOpen
                  ? Colors.green.shade100
                  : Colors.grey.shade300,
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
            ),
            const SizedBox(height: 4),
            Text('${job.applicationCount} applicants',
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
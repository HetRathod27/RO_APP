import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/jobs_repository.dart';
import '../models/job_model.dart';

final jobsRepositoryProvider = Provider<JobsRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return JobsRepository(apiClient: apiClient);
});

class JobStatusFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setFilter(String? val) => state = val;

  @override
  set state(String? val) => super.state = val;
}

final jobStatusFilterProvider =
    NotifierProvider<JobStatusFilterNotifier, String?>(
      () => JobStatusFilterNotifier(),
    );

final jobsListProvider = FutureProvider.autoDispose<List<JobModel>>((
  ref,
) async {
  ref.watch(
    authProvider.select((s) => (s.isAuthenticated, s.user?.businessId)),
  );
  final repository = ref.watch(jobsRepositoryProvider);
  final statusFilter = ref.watch(jobStatusFilterProvider);
  if (statusFilter == 'OPEN') {
    final all = await repository.getJobs();
    return all.where((j) => !j.isTerminal).toList();
  }
  return repository.getJobs(status: statusFilter);
});

final jobDetailProvider = FutureProvider.autoDispose.family<JobModel, String>((
  ref,
  jobId,
) async {
  ref.watch(
    authProvider.select((s) => (s.isAuthenticated, s.user?.businessId)),
  );
  final repository = ref.watch(jobsRepositoryProvider);
  return repository.getJobById(jobId);
});
final assignedVisitsProvider = FutureProvider.autoDispose((ref) {
  ref.watch(
    authProvider.select((s) => (s.isAuthenticated, s.user?.businessId)),
  );
  return ref.watch(jobsRepositoryProvider).getJobs(openVisits: true);
});

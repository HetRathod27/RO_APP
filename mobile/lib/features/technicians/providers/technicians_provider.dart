import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/technicians_repository.dart';
import '../models/technician_model.dart';
import '../../jobs/models/job_model.dart';

final technicianProfileProvider = FutureProvider.autoDispose
    .family<TechnicianModel, String>((ref, id) {
      ref.watch(authProvider.select((s) => (s.isOwner, s.user?.businessId)));
      return ref.watch(techniciansRepositoryProvider).getTechnicianById(id);
    });

typedef TechnicianWorkQuery = ({String id, bool completed, int page});

final technicianWorkProvider = FutureProvider.autoDispose
    .family<({List<JobModel> jobs, int pages}), TechnicianWorkQuery>((
      ref,
      query,
    ) {
      ref.watch(authProvider.select((s) => (s.isOwner, s.user?.businessId)));
      return ref
          .watch(techniciansRepositoryProvider)
          .getWorkPage(
            membershipId: query.id,
            completed: query.completed,
            page: query.page,
          );
    });

final techniciansRepositoryProvider = Provider<TechniciansRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return TechniciansRepository(apiClient: apiClient);
});

final techniciansListProvider =
    FutureProvider.autoDispose<List<TechnicianModel>>((ref) async {
      ref.watch(
        authProvider.select((s) => (s.isAuthenticated, s.user?.businessId)),
      );
      final repository = ref.watch(techniciansRepositoryProvider);
      return repository.getTechnicians();
    });

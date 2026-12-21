import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/technicians_repository.dart';
import '../models/technician_model.dart';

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

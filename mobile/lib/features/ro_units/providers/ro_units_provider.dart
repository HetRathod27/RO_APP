import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/ro_units_repository.dart';
import '../models/ro_unit_model.dart';

final roUnitsRepositoryProvider = Provider<ROUnitsRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return ROUnitsRepository(apiClient: apiClient);
});

final roUnitsByCustomerProvider = FutureProvider.autoDispose
    .family<List<ROUnitModel>, String>((ref, customerId) async {
      ref.watch(
        authProvider.select((s) => (s.isAuthenticated, s.user?.businessId)),
      );
      final repository = ref.watch(roUnitsRepositoryProvider);
      return repository.getROUnits(customerId: customerId);
    });

final roUnitDetailProvider = FutureProvider.autoDispose
    .family<ROUnitModel, String>((ref, unitId) async {
      ref.watch(
        authProvider.select((s) => (s.isAuthenticated, s.user?.businessId)),
      );
      final repository = ref.watch(roUnitsRepositoryProvider);
      return repository.getROUnitById(unitId);
    });

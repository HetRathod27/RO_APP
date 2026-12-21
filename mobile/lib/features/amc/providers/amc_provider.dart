import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/amc_repository.dart';
import '../models/amc_model.dart';

final amcRepositoryProvider = Provider<AMCRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return AMCRepository(apiClient: apiClient);
});

class AMCFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void setFilter(String? filter) => state = filter;
}

final amcFilterProvider = NotifierProvider<AMCFilterNotifier, String?>(
  () => AMCFilterNotifier(),
);

final coverageProvider = FutureProvider.autoDispose
    .family<List<AMCModel>, String>((ref, customerId) {
      ref.watch(authProvider.select((s) => s.user?.businessId));
      return ref
          .watch(amcRepositoryProvider)
          .getContracts(customerId: customerId, status: 'ACTIVE');
    });

final amcListProvider = FutureProvider.autoDispose<List<AMCModel>>((ref) async {
  ref.watch(
    authProvider.select((s) => (s.isAuthenticated, s.user?.businessId)),
  );
  final repository = ref.watch(amcRepositoryProvider);
  final filter = ref.watch(amcFilterProvider);
  if (filter == 'EXPIRING') {
    final active = await repository.getContracts(status: 'ACTIVE');
    DateTime indiaDay(DateTime value) {
      final d = value.toUtc().add(const Duration(minutes: 330));
      return DateTime.utc(d.year, d.month, d.day);
    }

    final today = indiaDay(DateTime.now());
    final cutoff = today.add(const Duration(days: 31));
    return active.where((c) {
      final endDay = indiaDay(c.endDate);
      return !endDay.isBefore(today) && endDay.isBefore(cutoff);
    }).toList();
  }
  if (filter == 'EXPIRED' || filter == 'ACTIVE') {
    final rows = await repository.getContracts();
    return rows.where((row) => row.status == filter).toList();
  }
  return repository.getContracts(status: filter);
});

final amcDetailProvider = FutureProvider.autoDispose.family<AMCModel, String>((
  ref,
  id,
) async {
  ref.watch(
    authProvider.select((s) => (s.isAuthenticated, s.user?.businessId)),
  );
  final repository = ref.watch(amcRepositoryProvider);
  return repository.getContractById(id);
});

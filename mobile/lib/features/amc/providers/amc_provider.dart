import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/amc_repository.dart';
import '../models/amc_model.dart';

final amcRepositoryProvider = Provider<AMCRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return AMCRepository(apiClient: apiClient);
});

final amcListProvider = FutureProvider.autoDispose<List<AMCModel>>((ref) async {
  final repository = ref.watch(amcRepositoryProvider);
  return repository.getContracts();
});

final amcDetailProvider = FutureProvider.autoDispose.family<AMCModel, String>((ref, id) async {
  final repository = ref.watch(amcRepositoryProvider);
  return repository.getContractById(id);
});


import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/inventory_repository.dart';
import '../models/inventory_item_model.dart';

final inventoryRepositoryProvider = Provider<InventoryRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return InventoryRepository(apiClient: apiClient);
});

class InventorySearchNotifier extends Notifier<String> {
  @override
  String build() => '';

  @override
  set state(String val) => super.state = val;
}

final inventorySearchQueryProvider =
    NotifierProvider<InventorySearchNotifier, String>(() => InventorySearchNotifier());

class InventoryLowStockNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  @override
  set state(bool val) => super.state = val;
}

final inventoryLowStockFilterProvider =
    NotifierProvider<InventoryLowStockNotifier, bool>(() => InventoryLowStockNotifier());

final inventoryListProvider = FutureProvider.autoDispose<List<InventoryItemModel>>((ref) async {
  final repository = ref.watch(inventoryRepositoryProvider);
  final search = ref.watch(inventorySearchQueryProvider);
  final lowStockOnly = ref.watch(inventoryLowStockFilterProvider);
  return repository.getItems(search: search, lowStockOnly: lowStockOnly);
});

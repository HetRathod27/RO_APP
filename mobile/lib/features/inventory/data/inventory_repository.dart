import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/inventory_item_model.dart';

class InventoryRepository {
  final ApiClient apiClient;

  InventoryRepository({required this.apiClient});

  Future<List<InventoryItemModel>> getItems({
    String? search,
    bool lowStockOnly = false,
  }) async {
    final response = await apiClient.get(
      ApiEndpoints.inventory,
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'lowStockOnly': lowStockOnly,
      },
    );

    final rawList = response is List
        ? response
        : (response is Map ? (response['items'] ?? response['data']) : null);
    if (rawList is List) {
      return rawList
          .map((e) => InventoryItemModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return [];
  }

  Future<InventoryItemModel> getItemById(String id) async {
    final response = await apiClient.get('${ApiEndpoints.inventory}/$id');
    return InventoryItemModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<InventoryItemModel> createItem(InventoryItemModel item) async {
    final response = await apiClient.post(
      ApiEndpoints.inventory,
      data: item.toJson(),
    );
    return InventoryItemModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<void> adjustStock(
    String id, {
    required int quantityDelta,
    required String reasonCode,
    String? notes,
  }) async {
    await apiClient.post(
      ApiEndpoints.inventoryAdjust(id),
      data: {
        'delta': quantityDelta,
        'reasonCode': reasonCode,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
    );
  }
}


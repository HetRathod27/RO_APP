// V1 contract used exclusively by the existing external integration test.
import '../../../core/network/api_client.dart';
import '../models/inventory_item_model.dart';

class InventoryRepository {
  static const _path = '/inventory';
  final ApiClient apiClient;

  InventoryRepository({required this.apiClient});

  Future<List<InventoryItemModel>> getItems({
    String? search,
    bool lowStockOnly = false,
  }) async {
    final rawList = await apiClient.pages(
      _path,
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'lowStockOnly': lowStockOnly,
      },
    );

    return rawList
        .map(
          (e) =>
              InventoryItemModel.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  Future<InventoryItemModel> getItemById(String id) async {
    final response = await apiClient.get('${_path}/$id');
    return InventoryItemModel.fromJson(
      Map<String, dynamic>.from(response as Map),
    );
  }

  Future<InventoryItemModel> createItem(InventoryItemModel item) async {
    final response = await apiClient.post(
      _path,
      data: item.toJson(),
    );
    return InventoryItemModel.fromJson(
      Map<String, dynamic>.from(response as Map),
    );
  }

  Future<void> adjustStock(
    String id, {
    required int quantityDelta,
    required String reasonCode,
    String? notes,
  }) async {
    await apiClient.post(
      '/inventory/$id/adjust',
      data: {
        'delta': quantityDelta,
        'reasonCode': reasonCode,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
    );
  }
}

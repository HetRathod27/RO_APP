import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/ro_unit_model.dart';

class ROUnitsRepository {
  final ApiClient apiClient;

  ROUnitsRepository({required this.apiClient});

  Future<List<ROUnitModel>> getROUnits({
    String? customerId,
    bool isArchived = false,
  }) async {
    final response = await apiClient.get(
      ApiEndpoints.roUnits,
      queryParameters: {
        if (customerId != null) 'customerId': customerId,
        'isArchived': isArchived,
      },
    );

    final rawList = response is List
        ? response
        : (response is Map ? (response['items'] ?? response['data']) : null);
    if (rawList is List) {
      return rawList
          .map((e) => ROUnitModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return [];
  }

  Future<ROUnitModel> getROUnitById(String id) async {
    final response = await apiClient.get('${ApiEndpoints.roUnits}/$id');
    return ROUnitModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<ROUnitModel> createROUnit(
    ROUnitModel unit, {
    String? installationJobId,
  }) async {
    final response = await apiClient.post(
      installationJobId == null
          ? ApiEndpoints.roUnits
          : '${ApiEndpoints.roUnits}/installation/$installationJobId',
      data: unit.toJson(),
    );
    return ROUnitModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<ROUnitModel> updateROUnit(String id, ROUnitModel unit) async {
    final response = await apiClient.patch(
      '${ApiEndpoints.roUnits}/$id',
      data: unit.toJson()..remove('customerId'),
    );
    return ROUnitModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<void> archiveROUnit(String id) async {
    await apiClient.delete('${ApiEndpoints.roUnits}/$id');
  }
}

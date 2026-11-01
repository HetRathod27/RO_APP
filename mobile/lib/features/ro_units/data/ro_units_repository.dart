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

    if (response is List) {
      return response.map((e) => ROUnitModel.fromJson(e)).toList();
    }
    return [];
  }

  Future<ROUnitModel> getROUnitById(String id) async {
    final response = await apiClient.get('${ApiEndpoints.roUnits}/$id');
    return ROUnitModel.fromJson(response);
  }

  Future<ROUnitModel> createROUnit(ROUnitModel unit) async {
    final response = await apiClient.post(
      ApiEndpoints.roUnits,
      data: unit.toJson(),
    );
    return ROUnitModel.fromJson(response);
  }

  Future<ROUnitModel> updateROUnit(String id, ROUnitModel unit) async {
    final response = await apiClient.patch(
      '${ApiEndpoints.roUnits}/$id',
      data: unit.toJson(),
    );
    return ROUnitModel.fromJson(response);
  }

  Future<void> archiveROUnit(String id) async {
    await apiClient.delete('${ApiEndpoints.roUnits}/$id');
  }
}


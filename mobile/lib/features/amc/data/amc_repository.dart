import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/amc_model.dart';

class AMCRepository {
  final ApiClient apiClient;

  AMCRepository({required this.apiClient});

  Future<List<AMCModel>> getContracts({
    String? customerId,
    String? status,
  }) async {
    final response = await apiClient.get(
      ApiEndpoints.amc,
      queryParameters: {
        if (customerId != null) 'customerId': customerId,
        if (status != null) 'status': status,
      },
    );

    if (response is List) {
      return response.map((e) => AMCModel.fromJson(e)).toList();
    } else if (response is Map && response['data'] is List) {
      return (response['data'] as List).map((e) => AMCModel.fromJson(e)).toList();
    }
    return [];
  }

  Future<AMCModel> getContractById(String id) async {
    final response = await apiClient.get('${ApiEndpoints.amc}/$id');
    return AMCModel.fromJson(response);
  }

  Future<AMCModel> createContract(AMCModel contract) async {
    final response = await apiClient.post(
      ApiEndpoints.amc,
      data: contract.toJson(),
    );
    return AMCModel.fromJson(response);
  }

  Future<AMCModel> updateContract(String id, {String? status, String? notes}) async {
    final response = await apiClient.patch(
      '${ApiEndpoints.amc}/$id',
      data: {
        if (status != null) 'status': status,
        if (notes != null) 'notes': notes,
      },
    );
    return AMCModel.fromJson(response);
  }
}


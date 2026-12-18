import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/technician_model.dart';

class TechniciansRepository {
  final ApiClient apiClient;

  TechniciansRepository({required this.apiClient});

  Future<List<TechnicianModel>> getTechnicians() async {
    final response = await apiClient.get(ApiEndpoints.technicians);
    if (response is List) {
      return response.map((e) => TechnicianModel.fromJson(e)).toList();
    }
    return [];
  }

  Future<TechnicianModel> getTechnicianById(String id) async {
    final response = await apiClient.get('${ApiEndpoints.technicians}/$id');
    return TechnicianModel.fromJson(response);
  }

  Future<TechnicianModel> createTechnician({
    required String name,
    required String email,
    required String password,
    required String phone,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.technicians,
      data: {
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
        'phone': phone.trim(),
      },
    );
    return TechnicianModel.fromJson(response);
  }

  Future<TechnicianModel> updateStatus(String id, String status) async {
    final response = await apiClient.patch(
      '${ApiEndpoints.technicians}/$id',
      data: {'status': status},
    );
    return TechnicianModel.fromJson(response);
  }
}


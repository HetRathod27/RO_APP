import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../jobs/models/job_model.dart';
import '../models/technician_model.dart';

class TechniciansRepository {
  final ApiClient apiClient;

  TechniciansRepository({required this.apiClient});

  Future<List<TechnicianModel>> getTechnicians() async {
    final response = await apiClient.get(ApiEndpoints.technicians);
    final rawList = response is List
        ? response
        : (response is Map ? (response['items'] ?? response['data']) : null);
    if (rawList is List) {
      return rawList
          .map(
            (e) =>
                TechnicianModel.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
    }
    return [];
  }

  Future<TechnicianModel> getTechnicianById(String id) async {
    final response = await apiClient.get('${ApiEndpoints.technicians}/$id');
    return TechnicianModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<({List<JobModel> jobs, int pages})> getWorkPage({
    required String membershipId,
    required bool completed,
    required int page,
  }) async {
    final response = await apiClient.get(
      ApiEndpoints.jobs,
      queryParameters: {
        'technicianId': membershipId,
        if (completed) 'status': 'COMPLETED' else 'schedule': 'open',
        'page': page,
        'limit': 5,
      },
    );
    return (
      jobs: (response['items'] as List)
          .map(
            (row) => JobModel.fromJson(Map<String, dynamic>.from(row as Map)),
          )
          .toList(),
      pages: response['meta']['pages'] as int,
    );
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
    return TechnicianModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<TechnicianModel> updateStatus(String id, String status) async {
    final response = await apiClient.patch(
      '${ApiEndpoints.technicians}/$id',
      data: {'status': status},
    );
    return TechnicianModel.fromJson(Map<String, dynamic>.from(response as Map));
  }
}

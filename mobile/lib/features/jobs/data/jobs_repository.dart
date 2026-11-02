import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/job_model.dart';

class JobsRepository {
  final ApiClient apiClient;

  JobsRepository({required this.apiClient});

  Future<List<JobModel>> getJobs({
    String? status,
    String? priority,
    String? technicianId,
    int page = 1,
    int limit = 50,
  }) async {
    final response = await apiClient.get(
      ApiEndpoints.jobs,
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
        if (priority != null && priority.isNotEmpty) 'priority': priority,
        if (technicianId != null && technicianId.isNotEmpty) 'technicianId': technicianId,
        'page': page,
        'limit': limit,
      },
    );

    final rawList = response is List
        ? response
        : (response is Map ? (response['items'] ?? response['data']) : null);
    if (rawList is List) {
      return rawList
          .map((e) => JobModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return [];
  }

  Future<JobModel> getJobById(String id) async {
    final response = await apiClient.get('${ApiEndpoints.jobs}/$id');
    return JobModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<JobModel> createJob(JobModel job) async {
    final response = await apiClient.post(
      ApiEndpoints.jobs,
      data: job.toJson(),
    );
    return JobModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<JobModel> updateStatus(
    String id, {
    required String status,
    String? reason,
  }) async {
    final response = await apiClient.patch(
      ApiEndpoints.jobStatus(id),
      data: {
        'status': status,
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
    return JobModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<JobModel> reschedule(
    String id, {
    required DateTime newScheduledAt,
    required String reason,
  }) async {
    final response = await apiClient.patch(
      ApiEndpoints.jobReschedule(id),
      data: {
        'newScheduledAt': newScheduledAt.toIso8601String(),
        'reason': reason.trim(),
      },
    );
    return JobModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<JobModel> assignTechnician(
    String id, {
    required String technicianId,
  }) async {
    final response = await apiClient.patch(
      ApiEndpoints.jobAssign(id),
      data: {'technicianMembershipId': technicianId},
    );
    return JobModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<void> usePartOnJob(
    String jobId, {
    required String inventoryItemId,
    required int quantityUsed,
  }) async {
    await apiClient.post(
      ApiEndpoints.jobPartUse(jobId),
      data: {
        'inventoryItemId': inventoryItemId,
        'quantityUsed': quantityUsed,
      },
    );
  }
}


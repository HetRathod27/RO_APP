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
    int? page,
    int limit = 100,
  }) async {
    final rawList = await apiClient.pages(
      ApiEndpoints.jobs,
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
        if (priority != null && priority.isNotEmpty) 'priority': priority,
        if (technicianId != null && technicianId.isNotEmpty)
          'technicianId': technicianId,
        if (page != null) 'page': page,
        'limit': limit,
      },
    );

    return rawList
        .map((e) => JobModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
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
        'newScheduledAt': newScheduledAt.toUtc().toIso8601String(),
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
      data: {'inventoryItemId': inventoryItemId, 'quantityUsed': quantityUsed},
    );
  }
}

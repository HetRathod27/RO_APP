import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/reminder_model.dart';

class RemindersRepository {
  final ApiClient apiClient;

  RemindersRepository({required this.apiClient});

  Future<List<ReminderModel>> getReminders({String? status}) async {
    final response = await apiClient.get(
      ApiEndpoints.reminders,
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );

    if (response is List) {
      return response.map((e) => ReminderModel.fromJson(e)).toList();
    } else if (response is Map && response['data'] is List) {
      return (response['data'] as List).map((e) => ReminderModel.fromJson(e)).toList();
    }
    return [];
  }

  Future<ReminderModel> getReminderById(String id) async {
    final response = await apiClient.get('${ApiEndpoints.reminders}/$id');
    return ReminderModel.fromJson(response);
  }

  Future<ReminderModel> createReminder({
    required String title,
    String? description,
    required DateTime dueDate,
    String? customerId,
    String? serviceJobId,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.reminders,
      data: {
        'title': title,
        if (description != null && description.isNotEmpty) 'description': description,
        'dueDate': dueDate.toIso8601String(),
        if (customerId != null && customerId.isNotEmpty) 'customerId': customerId,
        if (serviceJobId != null && serviceJobId.isNotEmpty) 'serviceJobId': serviceJobId,
      },
    );
    return ReminderModel.fromJson(response);
  }

  Future<ReminderModel> updateReminder(
    String id, {
    String? status,
    String? description,
  }) async {
    final response = await apiClient.patch(
      '${ApiEndpoints.reminders}/$id',
      data: {
        if (status != null) 'status': status,
        if (description != null) 'description': description,
      },
    );
    return ReminderModel.fromJson(response);
  }
}


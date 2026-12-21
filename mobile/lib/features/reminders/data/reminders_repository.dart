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

    final rawList = response is List
        ? response
        : (response is Map ? (response['items'] ?? response['data']) : null);
    if (rawList is List) {
      return rawList
          .map(
            (e) => ReminderModel.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
    }
    return [];
  }

  Future<ReminderModel> getReminderById(String id) async {
    final response = await apiClient.get('${ApiEndpoints.reminders}/$id');
    return ReminderModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<ReminderModel> createReminder({
    required String title,
    String? description,
    required DateTime dueDate,
    String? customerId,
    String? serviceJobId,
    String category = 'GENERAL',
    String? productId,
    String? addressId,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.reminders,
      data: {
        'title': title,
        'category': category,
        if (productId != null) 'productId': productId,
        if (addressId != null) 'addressId': addressId,
        if (description != null && description.isNotEmpty)
          'description': description,
        'dueDate': dueDate.toUtc().toIso8601String(),
        if (customerId != null && customerId.isNotEmpty)
          'customerId': customerId,
        if (serviceJobId != null && serviceJobId.isNotEmpty)
          'serviceJobId': serviceJobId,
      },
    );
    return ReminderModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<ReminderModel> updateReminder(
    String id, {
    String? status,
    DateTime? dueDate,
    String? title,
    String? category,
    String? description,
  }) async {
    final response = await apiClient.patch(
      '${ApiEndpoints.reminders}/$id',
      data: {
        if (category != null) 'category': category,
        if (title != null) 'title': title,
        if (dueDate != null) 'dueDate': dueDate.toUtc().toIso8601String(),
        if (status != null) 'status': status,
        if (description != null) 'description': description,
      },
    );
    return ReminderModel.fromJson(response);
  }
}

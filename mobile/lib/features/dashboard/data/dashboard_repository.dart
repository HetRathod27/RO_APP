import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/dashboard_summary_model.dart';

class DashboardRepository {
  final ApiClient apiClient;

  DashboardRepository({required this.apiClient});

  Future<DashboardSummaryModel> getSummary() async {
    final response = await apiClient.get(ApiEndpoints.reportSummary);
    return DashboardSummaryModel.fromJson(response);
  }
}


import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/customer_model.dart';

class CustomersRepository {
  final ApiClient apiClient;

  CustomersRepository({required this.apiClient});

  Future<List<CustomerModel>> getCustomers({
    String? search,
    bool isArchived = false,
    int page = 1,
    int limit = 50,
  }) async {
    final response = await apiClient.get(
      ApiEndpoints.customers,
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'isArchived': isArchived,
        'page': page,
        'limit': limit,
      },
    );

    final rawList = response is List
        ? response
        : (response is Map ? (response['items'] ?? response['data']) : null);
    if (rawList is List) {
      return rawList
          .map((e) => CustomerModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return [];
  }

  Future<CustomerModel> getCustomerById(String id) async {
    final response = await apiClient.get('${ApiEndpoints.customers}/$id');
    return CustomerModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<CustomerModel> createCustomer(CustomerModel customer) async {
    final response = await apiClient.post(
      ApiEndpoints.customers,
      data: customer.toJson(),
    );
    return CustomerModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<CustomerModel> updateCustomer(String id, CustomerModel customer) async {
    final response = await apiClient.patch(
      '${ApiEndpoints.customers}/$id',
      data: customer.toJson(),
    );
    return CustomerModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<void> archiveCustomer(String id) async {
    await apiClient.delete('${ApiEndpoints.customers}/$id');
  }
}


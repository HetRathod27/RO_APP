import 'package:dio/dio.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/customer_model.dart';

class CustomersRepository {
  final ApiClient apiClient;

  CustomersRepository({required this.apiClient});

  Future<List<CustomerModel>> getCustomers({
    String? search,
    bool isArchived = false,
    int? page,
    int limit = 100,
    CancelToken? cancelToken,
  }) async {
    final rawList = await apiClient.pages(
      ApiEndpoints.customers,
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'isArchived': isArchived,
        if (page != null) 'page': page,
        'limit': limit,
      },
      cancelToken: cancelToken,
    );

    return rawList
        .map((e) => CustomerModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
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

  Future<CustomerModel> updateCustomer(
    String id,
    CustomerModel customer, {
    CustomerModel? original,
  }) async {
    final data = customer.toJson();
    if (original != null) {
      final before = original.toJson();
      data.removeWhere((key, value) => before[key] == value);
    }
    final response = await apiClient.patch(
      '${ApiEndpoints.customers}/$id',
      data: data,
    );
    return CustomerModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<void> restoreCustomer(String id) async {
    await apiClient.patch(
      '${ApiEndpoints.customers}/$id',
      data: {'isArchived': false},
    );
  }

  Future<void> archiveCustomer(String id) async {
    await apiClient.delete('${ApiEndpoints.customers}/$id');
  }
}

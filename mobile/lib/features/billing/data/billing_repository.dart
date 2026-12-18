import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/invoice_model.dart';

class BillingRepository {
  final ApiClient apiClient;

  BillingRepository({required this.apiClient});

  Future<List<InvoiceModel>> getInvoices({
    String? status,
    String? customerId,
  }) async {
    final response = await apiClient.get(
      ApiEndpoints.invoices,
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
        if (customerId != null) 'customerId': customerId,
      },
    );

    if (response is List) {
      return response.map((e) => InvoiceModel.fromJson(e)).toList();
    } else if (response is Map && response['data'] is List) {
      return (response['data'] as List).map((e) => InvoiceModel.fromJson(e)).toList();
    }
    return [];
  }

  Future<InvoiceModel> getInvoiceById(String id) async {
    final response = await apiClient.get('${ApiEndpoints.invoices}/$id');
    return InvoiceModel.fromJson(response);
  }

  Future<InvoiceModel> createInvoice({
    required String customerId,
    String? serviceJobId,
    required List<InvoiceItemModel> items,
    int taxPaise = 0,
    String? notes,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.invoices,
      data: {
        'customerId': customerId,
        if (serviceJobId != null) 'serviceJobId': serviceJobId,
        'taxAmountPaise': taxPaise,
        'lineItems': items.map((i) => i.toJson()).toList(),
      },
    );
    return InvoiceModel.fromJson(response);
  }

  Future<void> recordPayment(
    String invoiceId, {
    required int amountPaise,
    required String paymentMethod,
    String? referencePaymentId,
    String? notes,
  }) async {
    await apiClient.post(
      ApiEndpoints.invoicePayments(invoiceId),
      data: {
        'amountPaise': amountPaise,
        'method': paymentMethod,
        if (referencePaymentId != null) 'referenceNumber': referencePaymentId,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
    );
  }

  Future<List<PaymentModel>> getPayments(String invoiceId) async {
    final response = await apiClient.get(ApiEndpoints.invoicePayments(invoiceId));
    if (response is List) {
      return response.map((e) => PaymentModel.fromJson(e)).toList();
    }
    return [];
  }
}


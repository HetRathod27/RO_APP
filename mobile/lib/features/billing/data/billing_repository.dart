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
    final rawList = await apiClient.pages(
      ApiEndpoints.invoices,
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
        if (customerId != null) 'customerId': customerId,
      },
    );

    return rawList
        .map((e) => InvoiceModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<InvoiceModel> getInvoiceById(String id) async {
    final response = await apiClient.get('${ApiEndpoints.invoices}/$id');
    return InvoiceModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<List<Map<String, dynamic>>> getUnallocatedIncome({
    required String customerId,
    String? jobId,
  }) async {
    final response = await apiClient.get(
      '${ApiEndpoints.invoices}/income',
      queryParameters: {
        'customerId': customerId,
        if (jobId != null && jobId.isNotEmpty) 'jobId': jobId,
      },
    );
    if (response is List) {
      return response.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return const [];
  }

  Future<InvoiceModel> createInvoice({
    required String customerId,
    String? serviceJobId,
    required List<InvoiceItemModel> items,
    int taxPaise = 0,
    int? taxPercentBps,
    int discountPaise = 0,
    String? notes,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.invoices,
      data: {
        'customerId': customerId,
        if (serviceJobId != null) 'serviceJobId': serviceJobId,
        'taxAmountPaise': taxPaise,
        if (taxPercentBps != null && taxPercentBps > 0)
          'taxPercentBps': taxPercentBps,
        'discountPaise': discountPaise,
        'lineItems': items.map((i) => i.toJson()).toList(),
      },
    );
    return InvoiceModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<void> recordPayment(
    String invoiceId, {
    required int amountPaise,
    required String paymentMethod,
    String? type,
    String? referencePaymentId,
    String? notes,
  }) async {
    await apiClient.post(
      ApiEndpoints.invoicePayments(invoiceId),
      data: {
        'amountPaise': amountPaise,
        'method': paymentMethod,
        if (type != null && type.isNotEmpty) 'type': type,
        if (referencePaymentId != null)
          'referencePaymentId': referencePaymentId,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
    );
  }

  Future<List<PaymentModel>> getPayments(String invoiceId) async {
    final response = await apiClient.get(
      ApiEndpoints.invoicePayments(invoiceId),
    );
    if (response is List) {
      return response.map((e) => PaymentModel.fromJson(e)).toList();
    }
    return [];
  }
}

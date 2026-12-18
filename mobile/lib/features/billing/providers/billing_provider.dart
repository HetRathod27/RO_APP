import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/billing_repository.dart';
import '../models/invoice_model.dart';

final billingRepositoryProvider = Provider<BillingRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return BillingRepository(apiClient: apiClient);
});

final invoiceListProvider = FutureProvider.autoDispose<List<InvoiceModel>>((ref) async {
  final repository = ref.watch(billingRepositoryProvider);
  return repository.getInvoices();
});

final invoiceDetailProvider = FutureProvider.autoDispose.family<InvoiceModel, String>((ref, id) async {
  final repository = ref.watch(billingRepositoryProvider);
  return repository.getInvoiceById(id);
});


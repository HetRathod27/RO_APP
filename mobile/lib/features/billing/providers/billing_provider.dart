import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/billing_repository.dart';
import '../models/invoice_model.dart';

final billingRepositoryProvider = Provider<BillingRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return BillingRepository(apiClient: apiClient);
});

class InvoiceFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void setFilter(String? filter) => state = filter;
}

final invoiceFilterProvider = NotifierProvider<InvoiceFilterNotifier, String?>(
  () => InvoiceFilterNotifier(),
);

final invoiceListProvider = FutureProvider.autoDispose<List<InvoiceModel>>((
  ref,
) async {
  ref.watch(
    authProvider.select((s) => (s.isAuthenticated, s.user?.businessId)),
  );
  final repository = ref.watch(billingRepositoryProvider);
  final filter = ref.watch(invoiceFilterProvider);
  if (filter == 'OUTSTANDING') {
    final all = await repository.getInvoices();
    return all.where((inv) => inv.balancePaise > 0).toList();
  }
  return repository.getInvoices(status: filter);
});

final invoiceDetailProvider = FutureProvider.autoDispose
    .family<InvoiceModel, String>((ref, id) async {
      ref.watch(
        authProvider.select((s) => (s.isAuthenticated, s.user?.businessId)),
      );
      final repository = ref.watch(billingRepositoryProvider);
      return repository.getInvoiceById(id);
    });

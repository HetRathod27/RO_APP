import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/customers_repository.dart';
import '../models/customer_model.dart';

final customersRepositoryProvider = Provider<CustomersRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return CustomersRepository(apiClient: apiClient);
});

class CustomerSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';
  void setQuery(String query) => state = query;
  @override
  set state(String val) => super.state = val;
}

final customerSearchQueryProvider =
    NotifierProvider<CustomerSearchQueryNotifier, String>(
      () => CustomerSearchQueryNotifier(),
    );

class ArchivedFilter extends Notifier<bool> {
  @override
  bool build() => false;
  void toggle() => state = !state;
  void reset() => state = false;
}

final archivedProvider = NotifierProvider<ArchivedFilter, bool>(
  ArchivedFilter.new,
);
final customersListProvider = FutureProvider.autoDispose<List<CustomerModel>>((
  ref,
) async {
  ref.watch(
    authProvider.select((s) => (s.isAuthenticated, s.user?.businessId)),
  );
  final repository = ref.watch(customersRepositoryProvider);
  final archived = ref.watch(archivedProvider);
  final search = ref.watch(customerSearchQueryProvider);
  final cancelToken = CancelToken();
  ref.onDispose(() {
    if (!cancelToken.isCancelled) cancelToken.cancel();
  });
  if (search.isNotEmpty) {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!ref.mounted) return [];
  }
  return repository.getCustomers(
    search: search,
    page: 1,
    limit: 40,
    isArchived: archived,
    cancelToken: cancelToken,
  );
});

final customerListProvider = customersListProvider;

final customerDetailProvider = FutureProvider.autoDispose
    .family<CustomerModel, String>((ref, id) async {
      ref.watch(
        authProvider.select((s) => (s.isAuthenticated, s.user?.businessId)),
      );
      final repository = ref.watch(customersRepositoryProvider);
      return repository.getCustomerById(id);
    });

final customerPickerProvider = FutureProvider.autoDispose<List<CustomerModel>>((
  ref,
) {
  ref.watch(
    authProvider.select((s) => (s.isAuthenticated, s.user?.businessId)),
  );
  return ref
      .watch(customersRepositoryProvider)
      .getCustomers(page: 1, limit: 100);
});

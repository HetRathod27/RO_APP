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
    NotifierProvider<CustomerSearchQueryNotifier, String>(() => CustomerSearchQueryNotifier());

final customersListProvider = FutureProvider.autoDispose<List<CustomerModel>>((ref) async {
  final repository = ref.watch(customersRepositoryProvider);
  final search = ref.watch(customerSearchQueryProvider);
  return repository.getCustomers(search: search);
});

final customerListProvider = customersListProvider;

final customerDetailProvider = FutureProvider.autoDispose.family<CustomerModel, String>((ref, id) async {
  final repository = ref.watch(customersRepositoryProvider);
  return repository.getCustomerById(id);
});

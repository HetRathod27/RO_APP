import 'package:flutter/material.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../app/localization/app_localization.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/customers_provider.dart';
import '../models/customer_model.dart';

class CustomerListScreen extends ConsumerStatefulWidget {
  const CustomerListScreen({super.key});

  @override
  ConsumerState<CustomerListScreen> createState() => _CustomerListState();
}

class _CustomerListState extends ConsumerState<CustomerListScreen> {
  final extra = <CustomerModel>[];
  int generation = 0;
  CancelToken? _pageToken;
  bool busy = false, ended = false, failed = false;
  Future<void> more() async {
    if (busy || ended) return;
    final token = generation;
    final cancelToken = _pageToken = CancelToken();
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final items = await ref
          .read(customersRepositoryProvider)
          .getCustomers(
            search: ref.read(customerSearchQueryProvider),
            page: 2 + extra.length ~/ customerPageSize,
            limit: customerPageSize,
            cancelToken: cancelToken,
            isArchived: ref.read(archivedProvider),
          );
      if (!mounted || token != generation) return;
      setState(() {
        extra.addAll(items);
        ended = items.length < customerPageSize;
        busy = false;
      });
    } catch (_) {
      if (mounted && token == generation) {
        setState(() {
          failed = true;
          busy = false;
        });
      }
    }
  }

  late final _search = TextEditingController(
    text: ref.read(customerSearchQueryProvider),
  );
  @override
  void dispose() {
    _pageToken?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _makeCall(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^\d+]'), '');
    final uri = Uri(scheme: 'tel', path: cleanPhone);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(customersListProvider, (before, after) {
      _pageToken?.cancel();
      generation++;
      extra.clear();
      busy = ended = failed = false;
    });
    final archived = ref.watch(archivedProvider);
    final isOwner = ref.watch(authProvider.select((s) => s.isOwner));
    final customersAsync = ref.watch(customersListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(context.tr('customers_title')),
        actions: [
          if (isOwner)
            IconButton(
              tooltip: context.tr('archive_filter'),
              icon: Icon(archived ? Icons.archive : Icons.archive_outlined),
              onPressed: () => ref.read(archivedProvider.notifier).toggle(),
            ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            onPressed: () => ref.refresh(customersListProvider),
          ),
        ],
      ),
      floatingActionButton: !isOwner
          ? null
          : FloatingActionButton.extended(
              heroTag: null,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.person_add_rounded),
              label: Text(context.tr('add_customer')),
              onPressed: () => context.push('/customers/create'),
            ),
      body: Column(
        children: [
          // Search input bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: TextField(
              controller: _search,
              decoration: InputDecoration(
                hintText: Localizations.localeOf(context).languageCode == 'gu'
                    ? 'નામ, મોબાઇલ અથવા સરનામું શોધો...'
                    : 'Search name, mobile or address...',
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.textSecondary,
                ),
                suffixIcon: ref.watch(customerSearchQueryProvider).isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _search.clear();
                          ref.read(customerSearchQueryProvider.notifier).state =
                              '';
                        },
                      )
                    : null,
              ),
              onChanged: (val) {
                ref.read(customerSearchQueryProvider.notifier).state = val;
              },
            ),
          ),

          // Customer list view
          if (customersAsync.isLoading && customersAsync.hasValue)
            const LinearProgressIndicator(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => ref.refresh(customersListProvider),
              child: Builder(
                builder: (context) {
                  final first = customersAsync.value;
                  if (first == null) {
                    if (customersAsync.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.error_outline,
                                size: 40,
                                color: AppColors.error,
                              ),
                              const SizedBox(height: 12),
                              Text(context.tr('load_failed')),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: () =>
                                    ref.refresh(customersListProvider),
                                child: Text(context.tr('ui_retry')),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    return LoadingIndicator(
                      message: context.tr('loading_customers'),
                    );
                  }
                  final customers = [...first, ...extra];
                  final hasMore = first.length == customerPageSize && !ended;
                  if (customers.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.people_outline_rounded,
                      title: context.tr('no_customers'),
                      subtitle:
                          ref.watch(customerSearchQueryProvider).isNotEmpty
                          ? context.tr('search_again')
                          : isOwner
                          ? context.tr('first_customer')
                          : (Localizations.localeOf(context).languageCode ==
                                    'gu'
                                ? 'તમને સોંપેલ મુલાકાતોના ગ્રાહકો અહીં દેખાશે.'
                                : 'Customers from your assigned visits will appear here.'),
                      actionText: isOwner ? context.tr('add_customer') : null,
                      onAction: isOwner
                          ? () => context.push('/customers/create')
                          : null,
                    );
                  }

                  return ListView.separated(
                    key: const PageStorageKey('customers-list-scroll'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount: customers.length + (hasMore ? 1 : 0),
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      if (index == customers.length) {
                        if (failed) {
                          return TextButton(
                            onPressed: more,
                            child: Text(context.tr('ui_retry')),
                          );
                        }
                        final token = generation;
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted && generation == token && !failed) more();
                        });
                        return const Center(child: CircularProgressIndicator());
                      }
                      final customer = customers[index];
                      return AppCard(
                        key: ValueKey(customer.id),
                        onTap: () => context.push('/customers/${customer.id}'),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.08),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  customer.name.isNotEmpty
                                      ? customer.name[0].toUpperCase()
                                      : 'C',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    customer.name,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '+91 ${customer.phone}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  if (customer.city != null &&
                                      customer.city!.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      customer.city!,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.phone_outlined,
                                color: AppColors.primary,
                                size: 22,
                              ),
                              onPressed: () => _makeCall(customer.phone),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textMuted,
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

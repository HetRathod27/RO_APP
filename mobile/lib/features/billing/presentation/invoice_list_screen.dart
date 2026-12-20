import '../../../app/localization/app_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/status_badge.dart';
import '../providers/billing_provider.dart';

class InvoiceListScreen extends ConsumerWidget {
  const InvoiceListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoicesAsync = ref.watch(invoiceListProvider);
    final selectedFilter = ref.watch(invoiceFilterProvider);
    final gu = Localizations.localeOf(context).languageCode == 'gu';
    final filters = [
      (null, gu ? 'બધાં' : 'All'),
      ('OUTSTANDING', gu ? 'બાકી રકમ' : 'Outstanding'),
      ('UNPAID', gu ? 'અવેતન' : 'Unpaid'),
      ('PARTIALLY_PAID', gu ? 'આંશિક ચુકવણી' : 'Partially Paid'),
      ('PAID', gu ? 'ચૂકવેલ' : 'Paid'),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(context.tr('ui_receipts_invoicing')),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            onPressed: () => ref.refresh(invoiceListProvider),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.receipt_long_rounded),
        label: Text(context.tr('ui_new_receipt')),
        onPressed: () => context.push('/invoices/create'),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                for (final f in filters)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      selected: selectedFilter == f.$1,
                      label: Text(f.$2),
                      labelStyle: TextStyle(
                        color: selectedFilter == f.$1
                            ? Colors.white
                            : AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9999),
                        side: BorderSide(
                          color: selectedFilter == f.$1
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                      onSelected: (_) => ref
                          .read(invoiceFilterProvider.notifier)
                          .setFilter(f.$1),
                    ),
                  ),
              ],
            ),
          ),
          if (invoicesAsync.isLoading && invoicesAsync.hasValue)
            const LinearProgressIndicator(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => ref.refresh(invoiceListProvider),
              child: Builder(
                builder: (context) {
                  final invoices = invoicesAsync.value;
                  if (invoices == null) {
                    if (invoicesAsync.hasError) {
                      return Center(
                        child: Text('Error: ${invoicesAsync.error}'),
                      );
                    }
                    return const LoadingIndicator(
                      message: 'Loading receipts ledger...',
                    );
                  }
                  if (invoices.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.receipt_long_outlined,
                      title: 'No Service Receipts Found',
                      subtitle: selectedFilter != null
                          ? 'No receipts match this filter.'
                          : 'Generate sequential service receipts for customers.',
                      actionText: 'Generate Receipt',
                      onAction: () => context.push('/invoices/create'),
                    );
                  }

                  return ListView.separated(
                    key: const PageStorageKey('invoices-list-scroll'),
                    padding: const EdgeInsets.all(16),
                    itemCount: invoices.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final inv = invoices[index];
                      return AppCard(
                        onTap: () => context.push('/invoices/${inv.id}'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  inv.invoiceNumber,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: AppColors.primary,
                                  ),
                                ),
                                StatusBadge.fromInvoiceStatus(inv.status),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              inv.customerName ?? 'Customer',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today_outlined,
                                  size: 12,
                                  color: AppColors.textSecondary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  DateFormatter.formatDate(inv.createdAt),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      context.tr('ui_total_amount'),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      CurrencyFormatter.formatPaise(
                                        inv.totalPaise,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      context.tr('ui_balance_due'),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      CurrencyFormatter.formatPaise(
                                        inv.balancePaise,
                                      ),
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: inv.balancePaise > 0
                                            ? AppColors.warning
                                            : AppColors.success,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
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

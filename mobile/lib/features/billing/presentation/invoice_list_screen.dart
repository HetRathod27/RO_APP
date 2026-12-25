import '../../../app/localization/app_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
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
      ('UNPAID', gu ? 'ચુકવણી બાકી' : 'Unpaid'),
      ('PARTIALLY_PAID', gu ? 'આંશિક ચુકવણી' : 'Partially Paid'),
      ('PAID', gu ? 'ચૂકવેલ' : 'Paid'),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(context.tr('ui_receipts_invoicing')),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppLayout.inset,
              vertical: AppLayout.small,
            ),
            child: Wrap(
              spacing: AppLayout.small,
              children: [
                for (final f in filters)
                  ChoiceChip(
                    selected: selectedFilter == f.$1,
                    showCheckmark: false,
                    selectedColor: AppColors.ocean,
                    backgroundColor: AppColors.surface,
                    label: Text(
                      f.$2,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: selectedFilter == f.$1
                            ? AppColors.surface
                            : AppColors.ocean,
                      ),
                    ),
                    onSelected: (_) => ref
                        .read(invoiceFilterProvider.notifier)
                        .setFilter(f.$1),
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
                        child: TextButton.icon(
                          icon: const Icon(Icons.refresh),
                          label: Text(context.tr('ui_retry')),
                          onPressed: () => ref.invalidate(invoiceListProvider),
                        ),
                      );
                    }
                    return LoadingIndicator(
                      message: context.tr('loading_bill'),
                    );
                  }
                  if (invoices.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.receipt_long_outlined,
                      title: context.tr('no_bills'),
                      subtitle: selectedFilter != null
                          ? context.tr('no_bill_matches')
                          : context.tr('bill_intro'),
                    );
                  }

                  return ListView.separated(
                    key: const PageStorageKey('invoices-list-scroll'),
                    padding: AppLayout.listWithAction,
                    itemCount: invoices.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final inv = invoices[index];
                      return AppCard(
                        onTap: () => context.push('/invoices/${inv.id}'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 8,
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
                            ),
                            const SizedBox(height: 6),
                            Text(
                              inv.customerName ?? context.tr('customer'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 17,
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
                                  context.displayDate(inv.createdAt),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        context.tr('ui_total_amount'),
                                        style: TextStyle(
                                          fontSize: 13,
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
                                          fontSize: 13,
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

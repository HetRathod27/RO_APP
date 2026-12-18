import '../../../app/localization/app_localization.dart';
import '../../../core/utils/date_formatter.dart';
import 'package:sterling_ro/features/dashboard/providers/dashboard_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../models/inventory_item_model.dart';
import '../providers/inventory_provider.dart';
import 'widgets/adjust_stock_dialog.dart';

class InventoryListScreen extends ConsumerWidget {
  const InventoryListScreen({super.key});

  Future<void> _handleAdjust(
    BuildContext context,
    WidgetRef ref,
    InventoryItemModel item,
  ) async {
    final result = await AdjustStockDialog.show(context: context, item: item);
    if (result != null) {
      try {
        await ref
            .read(inventoryRepositoryProvider)
            .adjustStock(
              item.id,
              quantityDelta: result['quantityDelta'] as int,
              reasonCode: result['reasonCode'] as String,
              notes: result['notes'] as String?,
            );
        ref.invalidate(inventoryListProvider);
        ref.invalidate(dashboardSummaryProvider);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Stock adjusted successfully'),
              backgroundColor: AppColors.success,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Adjustment failed: $e'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(inventoryListProvider);
    final isLowStockOnly = ref.watch(inventoryLowStockFilterProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(context.tr('ui_parts_inventory')),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            onPressed: () => ref.invalidate(inventoryListProvider),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: Text(context.tr('ui_add_part')),
        onPressed: () => context.push('/inventory/create'),
      ),
      body: Column(
        children: [
          // Search & Filter Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search part name or part #...',
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.textSecondary,
                      ),
                      suffixIcon:
                          ref.watch(inventorySearchQueryProvider).isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () =>
                                  ref
                                          .read(
                                            inventorySearchQueryProvider
                                                .notifier,
                                          )
                                          .state =
                                      '',
                            )
                          : null,
                    ),
                    onChanged: (val) {
                      ref.read(inventorySearchQueryProvider.notifier).state =
                          val;
                    },
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: Text(context.tr('ui_low_stock')),
                  selected: isLowStockOnly,
                  selectedColor: AppColors.warningBg,
                  labelStyle: TextStyle(
                    color: isLowStockOnly
                        ? const Color(0xFF92400E)
                        : AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide(
                    color: isLowStockOnly
                        ? AppColors.warning
                        : AppColors.border,
                  ),
                  onSelected: (val) {
                    ref.read(inventoryLowStockFilterProvider.notifier).state =
                        val;
                  },
                ),
              ],
            ),
          ),

          // Inventory List
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => ref.invalidate(inventoryListProvider),
              child: itemsAsync.when(
                loading: () => const LoadingIndicator(
                  message: 'Loading inventory catalog...',
                ),
                error: (err, _) => Center(child: Text('Error: $err')),
                data: (items) {
                  if (items.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.inventory_2_outlined,
                      title: 'No Inventory Parts Found',
                      subtitle: isLowStockOnly
                          ? 'No items are currently below reorder levels.'
                          : 'Register replacement filters, membranes, and fittings.',
                      actionText: 'Add First Part',
                      onAction: () => context.push('/inventory/create'),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return AppCard(
                        onTap: () => showModalBottomSheet<void>(
                          context: context,
                          showDragHandle: true,
                          builder: (ctx) => SafeArea(
                            child: FutureBuilder(
                              future: ref
                                  .read(inventoryRepositoryProvider)
                                  .getItemById(item.id),
                              builder: (context, snapshot) {
                                if (snapshot.hasError) {
                                  return const ListTile(
                                    title: Text('Could not load stock history'),
                                  );
                                }
                                if (!snapshot.hasData) {
                                  return const Center(
                                    child: CircularProgressIndicator(),
                                  );
                                }
                                return ListView(
                                  shrinkWrap: true,
                                  children: [
                                    ListTile(
                                      title: Text(item.name),
                                      subtitle: Text(
                                        Localizations.localeOf(
                                                  context,
                                                ).languageCode ==
                                                'gu'
                                            ? 'સ્ટોકમાં છેલ્લાં ફેરફારો'
                                            : 'Recent stock changes',
                                      ),
                                    ),
                                    for (final a in snapshot.data!.adjustments)
                                      ListTile(
                                        title: Text(
                                          a.reasonCode
                                              .replaceAll('_', ' ')
                                              .toLowerCase(),
                                        ),
                                        subtitle: Text(
                                          DateFormatter.formatDateTime(
                                            a.createdAt,
                                          ),
                                        ),
                                        trailing: Text('${a.quantityDelta}'),
                                      ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),

                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: item.isLowStock
                                    ? AppColors.warningBg
                                    : AppColors.primary.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.settings_input_component_rounded,
                                color: item.isLowStock
                                    ? AppColors.warning
                                    : AppColors.primary,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      if (item.isLowStock)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.warningBg,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                            border: Border.all(
                                              color: AppColors.warningBorder,
                                            ),
                                          ),
                                          child: const Text(
                                            'LOW STOCK',
                                            style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFF92400E),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Unit Rate: ${CurrencyFormatter.formatPaise(item.unitPricePaise)}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Available: ${item.stockQuantity} units',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: item.isLowStock
                                          ? AppColors.warning
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                minimumSize: Size.zero,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                elevation: 0,
                              ),
                              onPressed: () =>
                                  _handleAdjust(context, ref, item),
                              child: Text(context.tr('ui_adjust')),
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

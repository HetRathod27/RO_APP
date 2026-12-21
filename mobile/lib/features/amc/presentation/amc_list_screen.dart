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
import '../providers/amc_provider.dart';

class AMCListScreen extends ConsumerWidget {
  const AMCListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contractsAsync = ref.watch(amcListProvider);
    final selectedFilter = ref.watch(amcFilterProvider);
    final gu = Localizations.localeOf(context).languageCode == 'gu';
    final filters = [
      (null, gu ? 'બધાં' : 'All'),
      ('ACTIVE', gu ? 'સક્રિય' : 'Active'),
      ('EXPIRING', gu ? '૩૦ દિવસમાં સમાપ્ત' : 'Expiring (30d)'),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(context.tr('ui_amc_maintenance_contracts')),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            onPressed: () => ref.refresh(amcListProvider),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.verified_outlined),
        label: Text(context.tr('ui_new_contract')),
        onPressed: () => context.push('/amc/create'),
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
                      onSelected: (_) =>
                          ref.read(amcFilterProvider.notifier).setFilter(f.$1),
                    ),
                  ),
              ],
            ),
          ),
          if (contractsAsync.isLoading && contractsAsync.hasValue)
            const LinearProgressIndicator(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => ref.refresh(amcListProvider),
              child: Builder(
                builder: (context) {
                  final contracts = contractsAsync.value;
                  if (contracts == null) {
                    if (contractsAsync.hasError) {
                      return Center(child: Text(context.tr('load_failed')));
                    }
                    return LoadingIndicator(message: context.tr('loading_amc'));
                  }
                  if (contracts.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.verified_user_outlined,
                      title: context.tr('no_contracts'),
                      subtitle: selectedFilter != null
                          ? context.tr('no_contract_matches')
                          : context.tr('amc_intro'),
                      actionText: context.tr('new_amc'),
                      onAction: () => context.push('/amc/create'),
                    );
                  }

                  return ListView.separated(
                    key: const PageStorageKey('amc-list-scroll'),
                    padding: const EdgeInsets.all(16),
                    itemCount: contracts.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final amc = contracts[index];
                      return AppCard(
                        onTap: () => context.push('/amc/${amc.id}'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    amc.customerName ?? context.tr('customer'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                StatusBadge.fromAMCStatus(amc.status),
                              ],
                            ),
                            const SizedBox(height: 8),

                            Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today_outlined,
                                  size: 14,
                                  color: AppColors.textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${context.displayDate(amc.startDate)} → ${context.displayDate(amc.endDate)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              runSpacing: 8,
                              spacing: 10,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    gu
                                        ? 'મુલાકાતો: ${amc.visitsUsed} / ${amc.totalVisitsAllowed} · બાકી ${amc.remainingVisits}'
                                        : 'Visits: ${amc.visitsUsed} / ${amc.totalVisitsAllowed} Used (${amc.remainingVisits} Left)',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                if (amc.amountPaise != null)
                                  Text(
                                    CurrencyFormatter.formatPaise(
                                      amc.amountPaise,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.success,
                                    ),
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

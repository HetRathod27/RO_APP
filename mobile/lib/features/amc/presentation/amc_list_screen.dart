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
import '../providers/amc_provider.dart';

class AMCListScreen extends ConsumerWidget {
  const AMCListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contractsAsync = ref.watch(amcListProvider);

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
      body: RefreshIndicator(
        onRefresh: () async => ref.refresh(amcListProvider),
        child: contractsAsync.when(
          loading: () =>
              const LoadingIndicator(message: 'Loading contracts...'),
          error: (err, _) => Center(child: Text('Error: $err')),
          data: (contracts) {
            if (contracts.isEmpty) {
              return EmptyStateView(
                icon: Icons.verified_user_outlined,
                title: 'No AMC Contracts Found',
                subtitle: 'Issue maintenance contracts with visit allowances.',
                actionText: 'Create AMC Contract',
                onAction: () => context.push('/amc/create'),
              );
            }

            return ListView.separated(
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
                              amc.customerName ?? 'Customer',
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
                            '${DateFormatter.formatDate(amc.startDate)} → ${DateFormatter.formatDate(amc.endDate)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                              'Visits: ${amc.visitsUsed} / ${amc.totalVisitsAllowed} Used (${amc.remainingVisits} Left)',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          if (amc.amountPaise != null)
                            Text(
                              CurrencyFormatter.formatPaise(amc.amountPaise),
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
    );
  }
}

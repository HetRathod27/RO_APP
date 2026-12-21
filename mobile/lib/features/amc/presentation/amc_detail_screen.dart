import '../../../app/localization/app_localization.dart';
import 'package:sterling_ro/features/dashboard/providers/dashboard_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/status_badge.dart';
import '../providers/amc_provider.dart';

class AMCDetailScreen extends ConsumerWidget {
  final String contractId;

  const AMCDetailScreen({super.key, required this.contractId});

  Future<void> _cancelContract(BuildContext context, WidgetRef ref) async {
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: 'Cancel AMC Contract',
      message:
          'Are you sure you want to cancel this AMC contract? No further service visits will be covered.',
      confirmText: 'Cancel Contract',
      isDestructive: true,
    );

    if (confirmed) {
      await ref
          .read(amcRepositoryProvider)
          .updateContract(contractId, status: 'CANCELLED');
      ref.invalidate(amcDetailProvider(contractId));
      ref.invalidate(amcListProvider);
      ref.invalidate(dashboardSummaryProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contractAsync = ref.watch(amcDetailProvider(contractId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(context.tr('ui_amc_contract_details'))),
      body: contractAsync.when(
        loading: () =>
            const LoadingIndicator(message: 'Loading contract specs...'),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (amc) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              amc.customerName ?? 'Customer Contract',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusBadge.fromAMCStatus(amc.status),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (amc.customerPhone != null)
                        Text(
                          '+91 ${amc.customerPhone}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      if (amc.unitBrand != null) Text(amc.unitBrand!),
                      const Divider(height: 24),
                      _RowItem(
                        label: context.tr('ui_contract_period'),
                        value:
                            '${DateFormatter.formatDate(amc.startDate)} to ${DateFormatter.formatDate(amc.endDate)}',
                      ),
                      _RowItem(
                        label: context.tr('ui_total_visits_allowed'),
                        value: '${amc.totalVisitsAllowed} visits',
                      ),
                      _RowItem(
                        label: context.tr('ui_visits_consumed'),
                        value: '${amc.visitsUsed} visits used',
                      ),
                      _RowItem(
                        label: context.tr('ui_visits_remaining'),
                        value: '${amc.remainingVisits} visits available',
                      ),
                      if (amc.amountPaise != null)
                        _RowItem(
                          label: context.tr('ui_contract_value'),
                          value: CurrencyFormatter.formatPaise(amc.amountPaise),
                        ),
                      if (amc.notes != null)
                        _RowItem(
                          label: context.tr('ui_contract_terms'),
                          value: amc.notes!,
                          isLast: true,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                if (amc.visits.isNotEmpty) ...[
                  Text(
                    Localizations.localeOf(context).languageCode == 'gu'
                        ? 'કરારની મુલાકાતો'
                        : 'Contract visits',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  for (final visit in amc.visits)
                    ListTile(
                      title: Text(
                        context.tr(visit['serviceType'] ?? 'SERVICE'),
                      ),
                      subtitle: Text(
                        visit['scheduledAt'] == null
                            ? (Localizations.localeOf(context).languageCode ==
                                      'gu'
                                  ? 'સમય નક્કી નથી'
                                  : 'Unscheduled')
                            : DateFormatter.formatDateTime(
                                visit['scheduledAt'],
                              ),
                      ),
                      trailing: StatusBadge.fromJobStatus(visit['status']),
                      onTap: () => context.push('/jobs/${visit['id']}'),
                    ),
                ],
                if (amc.isActive) ...[
                  if (amc.remainingVisits <= 0)
                    Text(
                      Localizations.localeOf(context).languageCode == 'gu'
                          ? 'મુલાકાતો બાકી નથી'
                          : 'All visits used',
                    )
                  else
                    AppButton(
                      text: context.tr('ui_schedule_amc_visit_for_customer'),
                      icon: Icons.calendar_today_rounded,
                      onPressed: () => context.push(
                        Uri(
                          path: '/jobs/create',
                          queryParameters: {
                            'customerId': amc.customerId,
                            'amcContractId': amc.id,
                            if (amc.roUnitId != null) 'roUnitId': amc.roUnitId!,
                          },
                        ).toString(),
                      ),
                    ),
                  const SizedBox(height: 12),
                  AppButton(
                    text: context.tr('ui_cancel_amc_contract'),
                    variant: AppButtonVariant.destructive,
                    onPressed: () => _cancelContract(context, ref),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _RowItem extends StatelessWidget {
  final String label;
  final String value;
  final bool isLast;

  const _RowItem({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

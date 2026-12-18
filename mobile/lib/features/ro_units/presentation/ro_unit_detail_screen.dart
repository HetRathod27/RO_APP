import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../providers/ro_units_provider.dart';

class ROUnitDetailScreen extends ConsumerWidget {
  final String unitId;

  const ROUnitDetailScreen({super.key, required this.unitId});

  Future<void> _archiveUnit(BuildContext context, WidgetRef ref) async {
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: 'Archive RO Purifier',
      message: 'Are you sure you want to archive this RO unit? Historical service logs will remain intact.',
      confirmText: 'Archive',
      isDestructive: true,
    );

    if (confirmed) {
      await ref.read(roUnitsRepositoryProvider).archiveROUnit(unitId);
      if (context.mounted) {
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unitAsync = ref.watch(roUnitDetailProvider(unitId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('RO Purifier Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.archive_outlined, color: AppColors.error),
            onPressed: () => _archiveUnit(context, ref),
          ),
        ],
      ),
      body: unitAsync.when(
        loading: () => const LoadingIndicator(message: 'Loading purifier specs...'),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (unit) {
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
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.secondary.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.water_drop_rounded, color: AppColors.secondary, size: 28),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  unit.brand,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                if (unit.model != null)
                                  Text(
                                    'Model: ${unit.model}',
                                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      _DetailRow(
                        label: 'Serial Number',
                        value: unit.serialNumber ?? 'Not specified',
                      ),
                      _DetailRow(
                        label: 'Installation Date',
                        value: DateFormatter.formatDate(unit.installationDate),
                      ),
                      if (unit.address != null)
                        _DetailRow(
                          label: 'Installation Location',
                          value: unit.address!,
                        ),
                      if (unit.notes != null)
                        _DetailRow(
                          label: 'Technical Remarks',
                          value: unit.notes!,
                          isLast: true,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Fast Action: Schedule job for this unit
                AppButton(
                  text: 'Schedule Service for this Unit',
                  icon: Icons.calendar_today_rounded,
                  onPressed: () => context.push(
                    '/jobs/create?customerId=${unit.customerId}&roUnitId=${unit.id}',
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isLast;

  const _DetailRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}


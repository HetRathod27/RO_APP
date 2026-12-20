import '../../../app/localization/app_localization.dart';
import 'package:flutter/material.dart';
import 'product_photos.dart';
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
      message:
          'Are you sure you want to archive this RO unit? Historical service logs will remain intact.',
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
        title: Text(context.tr('ui_ro_purifier_details')),
        actions: [
          IconButton(
            icon: const Icon(Icons.photo_camera_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => ProductPhotos(product: unitId),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.archive_outlined, color: AppColors.error),
            onPressed: () => _archiveUnit(context, ref),
          ),
        ],
      ),
      body: unitAsync.when(
        loading: () =>
            const LoadingIndicator(message: 'Loading purifier specs...'),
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
                            child: const Icon(
                              Icons.water_drop_rounded,
                              color: AppColors.secondary,
                              size: 28,
                            ),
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
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      _DetailRow(
                        label: context.tr('ui_serial_number'),
                        value: unit.serialNumber ?? 'Not specified',
                      ),
                      _DetailRow(
                        label: context.tr('ui_installation_date'),
                        value: DateFormatter.formatDate(unit.installationDate),
                      ),
                      if (unit.address != null)
                        _DetailRow(
                          label: context.tr('ui_installation_location'),
                          value: unit.address!,
                        ),
                      if (unit.notes != null)
                        _DetailRow(
                          label: context.tr('ui_technical_remarks'),
                          value: unit.notes!,
                          isLast: true,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                if (unit.history.isNotEmpty)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(
                      Localizations.localeOf(context).languageCode == 'gu'
                          ? 'છેલ્લી સેવાઓ'
                          : 'Recent services',
                    ),
                    children: [
                      for (final visit in unit.history)
                        ListTile(
                          title: Text(visit.description),
                          subtitle: Text(
                            DateFormatter.formatDateTime(visit.scheduledAt),
                          ),
                          trailing: Icon(
                            visit.isCompleted
                                ? Icons.check_circle_outline
                                : Icons.chevron_right,
                          ),
                          onTap: () => context.push('/jobs/${visit.id}'),
                        ),
                    ],
                  ),
                // Fast Action: Schedule job for this unit
                AppButton(
                  text: context.tr('ui_schedule_service_for_this_unit'),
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
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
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

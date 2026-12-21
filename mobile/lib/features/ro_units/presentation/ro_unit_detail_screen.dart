import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../app/localization/app_localization.dart';
import '../../auth/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'product_photos.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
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
      title: context.tr('archive_product'),
      message: context.tr('archive_help'),
      confirmText: context.tr('archive_action'),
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
    final isOwner = ref.watch(authProvider.select((s) => s.isOwner));
    final gu = Localizations.localeOf(context).languageCode == 'gu';

    Future<void> openPhotos() async {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => ProductPhotos(product: unitId)),
      );
      if (context.mounted) {
        ref.invalidate(roUnitDetailProvider(unitId));
        final loaded = ref.read(roUnitDetailProvider(unitId)).value;
        if (loaded != null) {
          ref.invalidate(roUnitsByCustomerProvider(loaded.customerId));
        }
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(context.tr('ui_ro_purifier_details')),
        actions: [
          IconButton(
            tooltip: gu ? 'ફોટા' : 'Photos',
            icon: const Icon(Icons.photo_camera_outlined),
            onPressed: openPhotos,
          ),
          if (isOwner && unitAsync.value != null)
            IconButton(
              tooltip: context.tr('edit'),
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push(
                '/ro-units/$unitId/edit?customerId=${unitAsync.value!.customerId}',
              ),
            ),
          if (isOwner)
            IconButton(
              icon: const Icon(Icons.archive_outlined, color: AppColors.error),
              onPressed: () => _archiveUnit(context, ref),
            ),
        ],
      ),
      body: unitAsync.when(
        loading: () => LoadingIndicator(message: context.tr('loading_product')),
        error: (err, _) => Center(child: Text(context.tr('load_failed'))),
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
                                    '${context.tr('model_label')}: ${unit.model}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (unit.status != 'ACTIVE')
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.warningBg,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AppColors.warningBorder,
                                ),
                              ),
                              child: Text(
                                unit.status == 'REPLACED'
                                    ? (gu ? 'બદલાયેલ' : 'Replaced')
                                    : (gu ? 'નિષ્ક્રિય' : 'Inactive'),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF92400E),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const Divider(height: 24),
                      _DetailRow(
                        label: context.tr('category'),
                        value: unit.category == 'RO'
                            ? 'RO'
                            : context.tr(unit.category.toLowerCase()),
                      ),
                      if (unit.category == 'RO' && unit.color != null)
                        _DetailRow(
                          label: context.tr('colour'),
                          value: context.tr(unit.color!),
                        ),
                      if (unit.category == 'SOLAR' &&
                          unit.capacityLitres != null)
                        _DetailRow(
                          label: context.tr('capacity'),
                          value: '${unit.capacityLitres} L',
                        ),
                      if (unit.category == 'GEYSER' && unit.geyserType != null)
                        _DetailRow(
                          label: context.tr('category'),
                          value: context.tr(unit.geyserType!.toLowerCase()),
                        ),
                      _DetailRow(
                        label: context.tr('ui_serial_number'),
                        value:
                            unit.serialNumber ??
                            context.tr('unspecified_value'),
                      ),
                      _DetailRow(
                        label: context.tr('ui_installation_date'),
                        value: context.displayDate(unit.installationDate),
                      ),
                      if (unit.siteAddress != null || unit.address != null)
                        _DetailRow(
                          label: context.tr('ui_installation_location'),
                          value: unit.siteAddress ?? unit.address!,
                        ),
                      if (unit.components.isNotEmpty)
                        _DetailRow(
                          label: gu ? 'ઘટકો' : 'Components',
                          value: unit.components.entries
                              .map((e) => '${context.tr(e.key)}: ${e.value}')
                              .join(', '),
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
                const SizedBox(height: 12),
                if (unit.photoIds.isNotEmpty) ...[
                  SizedBox(
                    height: 84,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: unit.photoIds.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) => _UnitThumb(
                        path:
                            '/products/$unitId/photos/${unit.photoIds[index]}/thumb',
                        onTap: openPhotos,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: openPhotos,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: Text(
                        gu
                            ? 'ઉત્પાદન ફોટા (${unit.photoIds.length})'
                            : 'Product photos (${unit.photoIds.length})',
                      ),
                    ),
                    if (unit.replacedByProductId != null)
                      OutlinedButton.icon(
                        onPressed: () => context.push(
                          '/ro-units/${unit.replacedByProductId}',
                        ),
                        icon: const Icon(Icons.swap_horiz_rounded),
                        label: Text(gu ? 'નવું મશીન જુઓ' : 'View replacement'),
                      ),
                    if (isOwner && unit.status == 'ACTIVE')
                      OutlinedButton.icon(
                        onPressed: () => context.push(
                          '/ro-units/create?customerId=${unit.customerId}&replacesId=${unit.id}',
                        ),
                        icon: const Icon(Icons.autorenew_rounded),
                        label: Text(gu ? 'મશીન બદલો' : 'Replace machine'),
                      ),
                  ],
                ),
                const SizedBox(height: 20),

                if (unit.history.isNotEmpty)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(gu ? 'છેલ્લી સેવાઓ' : 'Recent services'),
                    children: [
                      for (final visit in unit.history)
                        ListTile(
                          title: Text(visit.description),
                          subtitle: Text(
                            context.displayDateTime(visit.scheduledAt),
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
                // Fast Action: Schedule job for this unit (Owner only)
                if (isOwner)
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

class _UnitThumb extends ConsumerStatefulWidget {
  final String path;
  final VoidCallback onTap;
  const _UnitThumb({required this.path, required this.onTap});

  @override
  ConsumerState<_UnitThumb> createState() => _UnitThumbState();
}

class _UnitThumbState extends ConsumerState<_UnitThumb> {
  late Future<Response<Uint8List>> image = _load();

  Future<Response<Uint8List>> _load() => ref
      .read(apiClientProvider)
      .dio
      .get<Uint8List>(
        widget.path,
        options: Options(responseType: ResponseType.bytes),
      );

  @override
  void didUpdateWidget(_UnitThumb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.path != oldWidget.path) {
      image = _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: widget.onTap,
      borderRadius: BorderRadius.circular(10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 84,
          height: 84,
          child: FutureBuilder<Response<Uint8List>>(
            future: image,
            builder: (context, snapshot) => snapshot.hasData
                ? Image.memory(
                    snapshot.data!.data!,
                    fit: BoxFit.cover,
                    cacheWidth: 252,
                  )
                : const ColoredBox(
                    color: AppColors.surfaceDim,
                    child: Icon(Icons.image_outlined),
                  ),
          ),
        ),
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

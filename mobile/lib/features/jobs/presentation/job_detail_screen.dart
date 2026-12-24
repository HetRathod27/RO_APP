import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../app/localization/app_localization.dart';
import '../../customers/providers/customers_provider.dart';
import '../../reports/field_reports.dart';
import '../../ro_units/presentation/product_photos.dart';
import '../../ro_units/presentation/add_edit_ro_unit_screen.dart';
import '../../ro_units/providers/ro_units_provider.dart';
import '../../amc/providers/amc_provider.dart';
import 'package:go_router/go_router.dart';
import 'package:sterling_ro/features/dashboard/providers/dashboard_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/status_badge.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/jobs_provider.dart';
import 'widgets/transition_reason_dialog.dart';
import 'widgets/reschedule_dialog.dart';
import 'widgets/work_sheet.dart';
import '../../../core/utils/currency_formatter.dart';
import 'widgets/assign_technician_dialog.dart';

class JobDetailScreen extends ConsumerStatefulWidget {
  final String jobId;

  const JobDetailScreen({super.key, required this.jobId});

  @override
  ConsumerState<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends ConsumerState<JobDetailScreen> {
  bool _isActionLoading = false;

  Future<void> _income(String customerId) async {
    final gu = Localizations.localeOf(context).languageCode == 'gu';
    String method = 'UPI', type = 'SERVICE_INCOME', amount = '';
    bool saving = false;
    String? error;
    final recorded = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(gu ? 'ચુકવણી' : 'Payment'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: type,
                  items: [
                    DropdownMenuItem(
                      value: 'SERVICE_INCOME',
                      child: Text(gu ? 'સર્વિસ આવક' : 'Service income'),
                    ),
                    DropdownMenuItem(
                      value: 'ADVANCE',
                      child: Text(gu ? 'એડવાન્સ' : 'Advance'),
                    ),
                  ],
                  onChanged: (v) => type = v!,
                ),
                DropdownButtonFormField<String>(
                  initialValue: method,
                  items: [
                    for (final v in [
                      'UPI',
                      'CASH',
                      'CHEQUE',
                      'BANK_TRANSFER',
                      'CARD',
                      'OTHER',
                    ])
                      DropdownMenuItem(value: v, child: Text(context.tr(v))),
                  ],
                  onChanged: (v) => method = v!,
                ),
                TextField(
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: gu ? 'રકમ (₹)' : 'Amount (₹)',
                    errorText: error,
                  ),
                  onChanged: (v) => amount = v,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(context),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      final paise = CurrencyFormatter.rupeesToPaise(amount);
                      if (paise <= 0) {
                        update(() => error = gu ? 'રકમ તપાસો' : 'Check amount');
                        return;
                      }
                      update(() => saving = true);
                      try {
                        await ref
                            .read(apiClientProvider)
                            .post(
                              '/invoices/income',
                              data: {
                                'amountPaise': paise,
                                'type': type,
                                'method': method,
                                'customerId': customerId,
                                'jobId': widget.jobId,
                              },
                            );
                        if (context.mounted) Navigator.pop(context, true);
                      } catch (_) {
                        if (context.mounted) {
                          update(() {
                            saving = false;
                            error = gu
                                ? 'રસીદ તપાસો'
                                : 'Check existing receipt';
                          });
                        }
                      }
                    },
              child: Text(gu ? 'નોંધો' : 'Record'),
            ),
          ],
        ),
      ),
    );
    if (recorded == true && mounted) {
      ref.invalidate(jobDetailProvider(widget.jobId));
      ref.invalidate(customerDetailProvider(customerId));
      ref.invalidate(dashboardSummaryProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(gu ? 'ચુકવણી નોંધાઈ' : 'Payment recorded')),
      );
    }
  }

  Future<void> _captureSiteLocation(String customerId, String siteId) async {
    final gu = Localizations.localeOf(context).languageCode == 'gu';
    final saved = await captureAddressGps(
      context,
      ref,
      customerId: customerId,
      addressId: siteId,
    );
    if (!saved || !mounted) return;
    ref.invalidate(jobDetailProvider(widget.jobId));
    ref.invalidate(assignedVisitsProvider);
    ref.invalidate(customerDetailProvider(customerId));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(gu ? 'સ્થાન સાચવ્યું' : 'Location saved'),
        backgroundColor: AppColors.success,
      ),
    );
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

  Future<void> _updateStatus(
    String newStatus, {
    String? reason,
    Map<String, dynamic>? work,
  }) async {
    setState(() => _isActionLoading = true);
    try {
      await ref
          .read(jobsRepositoryProvider)
          .updateStatus(
            widget.jobId,
            status: newStatus,
            reason: reason,
            work: work,
          );
      if (!mounted) return;
      final previous = ref.read(jobDetailProvider(widget.jobId)).value;
      if (previous != null) {
        ref.invalidate(customerDetailProvider(previous.customerId));
        if (previous.roUnitId != null) {
          ref.invalidate(roUnitDetailProvider(previous.roUnitId!));
        }
        if (previous.amcContractId != null) {
          ref.invalidate(amcDetailProvider(previous.amcContractId!));
          ref.invalidate(amcListProvider);
        }
      }
      ref.invalidate(jobDetailProvider(widget.jobId));
      ref.invalidate(jobsListProvider);
      ref.invalidate(assignedVisitsProvider);
      ref.invalidate(dashboardSummaryProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('action_failed')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isActionLoading = false);
    }
  }

  Future<void> _handleStartJob() async {
    await _updateStatus('IN_PROGRESS');
  }

  Future<void> _handleCompleteJob() async {
    final job = ref.read(jobDetailProvider(widget.jobId)).value;
    if (job == null) return;
    final work = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => WorkSheet(job: job),
    );
    if (mounted && work != null) await _updateStatus('COMPLETED', work: work);
  }

  Future<void> _handleRequestReschedule() async {
    final reason = await TransitionReasonDialog.show(
      context: context,
      title: context.tr('reschedule_request'),
      actionLabel: context.tr('submit_request'),
    );
    if (reason != null && reason.isNotEmpty) {
      await _updateStatus('RESCHEDULE_REQUIRED', reason: reason);
    }
  }

  Future<void> _handleCancelJob() async {
    final reason = await TransitionReasonDialog.show(
      context: context,
      title: context.tr('cancel_visit'),
      actionLabel: context.tr('confirm_cancel'),
      isDestructive: true,
    );
    if (reason != null && reason.isNotEmpty) {
      await _updateStatus('CANCELLED', reason: reason);
    }
  }

  Future<void> _handleOwnerReschedule(DateTime currentScheduledAt) async {
    final result = await RescheduleDialog.show(
      context: context,
      currentScheduledAt: currentScheduledAt,
    );
    if (result != null) {
      setState(() => _isActionLoading = true);
      try {
        await ref
            .read(jobsRepositoryProvider)
            .reschedule(
              widget.jobId,
              newScheduledAt: result['newScheduledAt'] as DateTime,
              reason: result['reason'] as String,
            );
        ref.invalidate(jobDetailProvider(widget.jobId));
        ref.invalidate(jobsListProvider);
        ref.invalidate(assignedVisitsProvider);
        ref.invalidate(dashboardSummaryProvider);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.tr('save_failed')),
              backgroundColor: AppColors.error,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isActionLoading = false);
      }
    }
  }

  Future<void> _handleAssignTechnician() async {
    final techId = await AssignTechnicianDialog.show(context: context);
    if (techId != null) {
      setState(() => _isActionLoading = true);
      try {
        await ref
            .read(jobsRepositoryProvider)
            .assignTechnician(widget.jobId, technicianId: techId);
        ref.invalidate(jobDetailProvider(widget.jobId));
        ref.invalidate(jobsListProvider);
        ref.invalidate(assignedVisitsProvider);
        ref.invalidate(dashboardSummaryProvider);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.tr('save_failed')),
              backgroundColor: AppColors.error,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isActionLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final jobAsync = ref.watch(jobDetailProvider(widget.jobId));
    final isOwner = ref.watch(authProvider.select((s) => s.isOwner));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(context.tr('ui_job_details_workflow'))),
      body: jobAsync.when(
        loading: () => LoadingIndicator(message: context.tr('loading_job')),
        error: (err, _) => Center(child: Text(context.tr('load_failed'))),
        data: (job) {
          final gu = Localizations.localeOf(context).languageCode == 'gu';
          final installation = job.kind == 'INSTALLATION';
          final needsRegistration = installation && job.roUnitId == null;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Status & Header Card
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [StatusBadge.fromJobStatus(job.status)],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        job.description,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Divider(height: 24),
                      _DetailItem(
                        label: context.tr('ui_customer'),
                        value: job.customerName ?? context.tr('customer'),
                      ),
                      if (job.customerPhone != null) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '+91 ${job.customerPhone}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                minimumSize: Size.zero,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                elevation: 0,
                              ),
                              icon: const Icon(Icons.call, size: 15),
                              label: Text(context.tr('ui_call')),
                              onPressed: () => _makeCall(job.customerPhone!),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (job.customerAddress != null)
                        _DetailItem(
                          label: context.tr('ui_address'),
                          value: job.customerAddress!,
                        ),
                      if (job.destination != null || job.siteId != null) ...[
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (job.destination != null)
                              OutlinedButton.icon(
                                icon: const Icon(
                                  Icons.directions_outlined,
                                  size: 16,
                                ),
                                label: Text(
                                  Localizations.localeOf(
                                            context,
                                          ).languageCode ==
                                          'gu'
                                      ? 'દિશાઓ'
                                      : 'Directions',
                                ),
                                onPressed: () => external(
                                  context,
                                  'https://www.google.com/maps/dir/?api=1&destination=${Uri.encodeComponent(job.destination!)}',
                                ),
                              ),
                            if (job.siteId != null)
                              OutlinedButton.icon(
                                icon: const Icon(Icons.my_location, size: 16),
                                label: Text(
                                  Localizations.localeOf(
                                            context,
                                          ).languageCode ==
                                          'gu'
                                      ? 'GPS સાચવો'
                                      : 'Save GPS',
                                ),
                                onPressed: () => _captureSiteLocation(
                                  job.customerId,
                                  job.siteId!,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (job.unitBrand != null || job.unitSummary.isNotEmpty)
                        _DetailItem(
                          label: context.tr('ui_ro_purifier'),
                          value: job.unitSummary.isNotEmpty
                              ? job.unitSummary
                              : '${job.unitBrand ?? ''} ${job.unitModel ?? ''}'
                                    .trim(),
                        ),
                      if (job.unitSerialNumber != null)
                        _DetailItem(
                          label: context.tr('ui_serial_number'),
                          value: job.unitSerialNumber!,
                        ),
                      if (job.components.isNotEmpty)
                        _DetailItem(
                          label:
                              Localizations.localeOf(context).languageCode ==
                                  'gu'
                              ? 'ઘટકો'
                              : 'Components',
                          value: job.components.entries
                              .map((e) => '${context.tr(e.key)}: ${e.value}')
                              .join(', '),
                        ),
                      if (job.roUnitId != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            if (job.thumbnailId != null) ...[
                              _JobProductThumbnail(
                                path:
                                    '/products/${job.roUnitId}/photos/${job.thumbnailId}/thumb',
                              ),
                              const SizedBox(width: 10),
                            ],
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  OutlinedButton.icon(
                                    icon: const Icon(
                                      Icons.photo_camera_outlined,
                                      size: 16,
                                    ),
                                    label: Text(
                                      Localizations.localeOf(
                                                context,
                                              ).languageCode ==
                                              'gu'
                                          ? 'ફોટા'
                                          : 'Photos',
                                    ),
                                    onPressed: () async {
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute<void>(
                                          builder: (_) => ProductPhotos(
                                            product: job.roUnitId!,
                                          ),
                                        ),
                                      );
                                      if (mounted) {
                                        ref.invalidate(
                                          jobDetailProvider(widget.jobId),
                                        );
                                        ref.invalidate(assignedVisitsProvider);
                                      }
                                    },
                                  ),
                                  OutlinedButton.icon(
                                    icon: const Icon(
                                      Icons.info_outline,
                                      size: 16,
                                    ),
                                    label: Text(
                                      Localizations.localeOf(
                                                context,
                                              ).languageCode ==
                                              'gu'
                                          ? 'ઉત્પાદન'
                                          : 'Product details',
                                    ),
                                    onPressed: () => context.push(
                                      '/ro-units/${job.roUnitId}',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                      _DetailItem(
                        label: context.tr('ui_scheduled_time'),
                        value: job.hasSchedule
                            ? context.displayDateTime(job.scheduledAt)
                            : (Localizations.localeOf(context).languageCode ==
                                      'gu'
                                  ? 'સમય નક્કી નથી'
                                  : 'Unscheduled'),
                      ),
                      _DetailItem(
                        label: context.tr('ui_technician_assigned'),
                        value: job.technicianName ?? context.tr('unassigned'),
                      ),
                      _DetailItem(
                        label: context.tr('ui_amc_covered'),
                        value: job.amcCovered
                            ? context.tr('contract_visit')
                            : context.tr('no_label'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                if (job.activities.isNotEmpty ||
                    (job.completionNotes != null &&
                        job.completionNotes!.isNotEmpty)) ...[
                  Text(
                    Localizations.localeOf(context).languageCode == 'gu'
                        ? 'થયેલ કામ'
                        : 'Recorded work',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final a in job.activities)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '• ${(Localizations.localeOf(context).languageCode == 'gu' ? a['nameGuSnapshot'] ?? a['nameSnapshot'] : a['nameSnapshot']) ?? ''}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        if (job.completionNotes != null &&
                            job.completionNotes!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              job.completionNotes!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                if (job.previousVisits.isNotEmpty) ...[
                  Text(
                    Localizations.localeOf(context).languageCode == 'gu'
                        ? 'અગાઉની સેવાઓ'
                        : 'Previous service history',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  AppCard(
                    child: Column(
                      children: [
                        for (final prev in job.previousVisits)
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              (prev['completionNotes'] ??
                                      prev['issueDescription'] ??
                                      '')
                                  .toString(),
                            ),
                            subtitle: prev['updatedAt'] != null
                                ? Text(
                                    context.displayDateTime(
                                      DateTime.tryParse(
                                        prev['updatedAt'].toString(),
                                      )?.toLocal(),
                                    ),
                                  )
                                : null,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                if (isOwner && job.status != 'CANCELLED')
                  TextButton.icon(
                    icon: const Icon(Icons.payments_outlined),
                    label: Text(
                      Localizations.localeOf(context).languageCode == 'gu'
                          ? 'આવક અથવા એડવાન્સ નોંધો'
                          : 'Record income or advance',
                    ),
                    onPressed: () => _income(job.customerId),
                  ),
                if (isOwner && job.isCompleted) ...[
                  AppButton(
                    text: Localizations.localeOf(context).languageCode == 'gu'
                        ? 'રસીદ બનાવો'
                        : 'Create receipt',
                    onPressed: () => context.push(
                      '/invoices/create?customerId=${job.customerId}&serviceJobId=${job.id}',
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push(
                      '/reminders/new?customerId=${job.customerId}&serviceJobId=${job.id}',
                    ),
                    child: Text(
                      Localizations.localeOf(context).languageCode == 'gu'
                          ? 'આગલી સેવા યાદ કરાવો'
                          : 'Set next service reminder',
                    ),
                  ),
                ],
                if (!job.isTerminal) ...[
                  Text(
                    context.tr('ui_available_actions'),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),

                  if (isOwner &&
                      (job.status == 'SCHEDULED' || job.status == 'ASSIGNED'))
                    OutlinedButton.icon(
                      icon: const Icon(Icons.edit_calendar_outlined),
                      onPressed: _isActionLoading
                          ? null
                          : () => _handleOwnerReschedule(
                              job.hasSchedule
                                  ? job.scheduledAt
                                  : DateTime.now(),
                            ),
                      label: Text(
                        Localizations.localeOf(context).languageCode == 'gu'
                            ? 'મુલાકાતનો સમય નક્કી કરો'
                            : job.hasSchedule
                            ? context.tr('reschedule_visit')
                            : context.tr('schedule_visit'),
                      ),
                    ),
                  // If SCHEDULED
                  if (job.status == 'SCHEDULED') ...[
                    if (isOwner)
                      AppButton(
                        text: context.tr('ui_start_service_in_progress'),
                        onPressed: _handleStartJob,
                        isLoading: _isActionLoading,
                      ),
                    if (isOwner) ...[
                      AppButton(
                        text: context.tr('ui_assign_technician'),
                        icon: Icons.person_pin_rounded,
                        isLoading: _isActionLoading,
                        onPressed: _handleAssignTechnician,
                      ),
                      const SizedBox(height: 10),
                    ],

                    Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            text: context.tr('ui_request_reschedule'),
                            variant: AppButtonVariant.secondary,
                            isLoading: _isActionLoading,
                            onPressed: _handleRequestReschedule,
                          ),
                        ),
                        if (isOwner) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: AppButton(
                              text: context.tr('ui_cancel_job'),
                              variant: AppButtonVariant.destructive,
                              isLoading: _isActionLoading,
                              onPressed: _handleCancelJob,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],

                  // If ASSIGNED
                  if (job.status == 'ASSIGNED') ...[
                    AppButton(
                      text: context.tr('ui_start_service_in_progress'),
                      icon: Icons.play_arrow_rounded,
                      isLoading: _isActionLoading,
                      onPressed: _handleStartJob,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            text: context.tr('ui_request_reschedule'),
                            variant: AppButtonVariant.secondary,
                            isLoading: _isActionLoading,
                            onPressed: _handleRequestReschedule,
                          ),
                        ),
                        if (isOwner) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: AppButton(
                              text: context.tr('ui_cancel_job'),
                              variant: AppButtonVariant.destructive,
                              isLoading: _isActionLoading,
                              onPressed: _handleCancelJob,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],

                  if (needsRegistration &&
                      job.siteId != null &&
                      (job.status == 'ASSIGNED' || job.status == 'IN_PROGRESS'))
                    OutlinedButton.icon(
                      icon: const Icon(Icons.add),
                      label: Text(gu ? 'ઉત્પાદન ઉમેરો' : 'Register product'),
                      onPressed: () async {
                        final saved = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AddEditROUnitScreen(
                              customerId: job.customerId,
                              installation: job,
                            ),
                          ),
                        );
                        if (!mounted || saved != true) return;
                        ref.invalidate(jobDetailProvider(job.id));
                        ref.invalidate(assignedVisitsProvider);
                        ref.invalidate(jobsListProvider);
                      },
                    ),
                  // If IN_PROGRESS
                  if (job.status == 'IN_PROGRESS') ...[
                    if (installation &&
                        !needsRegistration &&
                        job.thumbnailId == null)
                      Text(
                        gu
                            ? 'કામ પૂરું કરવા માટે ફોટો ઉમેરો'
                            : 'Add a product photo to complete installation.',
                      )
                    else if (!needsRegistration)
                      AppButton(
                        text: context.tr('ui_complete_service'),
                        icon: Icons.check_circle_rounded,
                        isLoading: _isActionLoading,
                        onPressed: _handleCompleteJob,
                      ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            text: context.tr('ui_request_reschedule'),
                            variant: AppButtonVariant.secondary,
                            isLoading: _isActionLoading,
                            onPressed: _handleRequestReschedule,
                          ),
                        ),
                        if (isOwner) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: AppButton(
                              text: context.tr('ui_cancel_job'),
                              variant: AppButtonVariant.destructive,
                              isLoading: _isActionLoading,
                              onPressed: _handleCancelJob,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],

                  // If RESCHEDULE_REQUIRED (Owner only sets new date)
                  if (job.status == 'RESCHEDULE_REQUIRED') ...[
                    if (isOwner) ...[
                      AppButton(
                        text: context.tr('new_schedule'),
                        icon: Icons.calendar_month_rounded,
                        isLoading: _isActionLoading,
                        onPressed: () =>
                            _handleOwnerReschedule(job.scheduledAt),
                      ),
                      const SizedBox(height: 10),
                      AppButton(
                        text: context.tr('ui_cancel_job'),
                        variant: AppButtonVariant.destructive,
                        isLoading: _isActionLoading,
                        onPressed: _handleCancelJob,
                      ),
                    ] else ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.warningBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.warningBorder),
                        ),
                        child: Text(
                          context.tr('reschedule_sent'),
                          style: TextStyle(
                            color: Color(0xFF92400E),
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 24),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: job.status == 'COMPLETED'
                          ? AppColors.successBg
                          : AppColors.errorBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: job.status == 'COMPLETED'
                            ? AppColors.successBorder
                            : AppColors.errorBorder,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          job.status == 'COMPLETED'
                              ? Icons.check_circle_outline
                              : Icons.cancel_outlined,
                          color: job.status == 'COMPLETED'
                              ? AppColors.success
                              : AppColors.error,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            job.status == 'COMPLETED'
                                ? context.tr('completed_visit')
                                : context.tr('cancelled_visit'),
                            style: TextStyle(
                              color: job.status == 'COMPLETED'
                                  ? AppColors.success
                                  : AppColors.error,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                if (job.partsUsed.isNotEmpty) ...[
                  Text(
                    context.tr('ui_parts_consumed_on_job'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: job.partsUsed.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final part = job.partsUsed[index];
                      return AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                part.itemName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${context.tr('part_qty')}: ${part.quantityUsed}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                ],

                // Audit History Timeline
                if (job.statusHistory.isNotEmpty) ...[
                  Text(
                    context.tr('status_history'),
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  AppCard(
                    child: Column(
                      children: job.statusHistory.map((sh) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.circle,
                                size: 10,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${StatusBadge.fromJobStatus(sh.previousStatus).display(context)} – ${StatusBadge.fromJobStatus(sh.newStatus).display(context)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                    if (sh.actor != null) Text(sh.actor!),
                                    if (sh.reason != null &&
                                        sh.reason!.isNotEmpty)
                                      Text(
                                        '${context.tr('visit_reason')}: ${sh.reason}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    Text(
                                      context.displayDateTime(sh.changedAt),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // Schedule History Timeline
                if (job.scheduleHistory.isNotEmpty) ...[
                  Text(
                    context.tr('visit_history'),
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  AppCard(
                    child: Column(
                      children: job.scheduleHistory.map((sch) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (sch.actor != null) Text(sch.actor!),
                              Text(
                                '${sch.previousScheduledAt == null ? (Localizations.localeOf(context).languageCode == 'gu' ? 'સમય નક્કી નથી' : 'Unscheduled') : context.displayDateTime(sch.previousScheduledAt)} – ${context.displayDateTime(sch.newScheduledAt)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                '${context.tr('visit_reason')}: ${sch.reason}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                context.displayDateTime(sch.changedAt),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _JobProductThumbnail extends ConsumerStatefulWidget {
  final String path;
  const _JobProductThumbnail({required this.path});

  @override
  ConsumerState<_JobProductThumbnail> createState() =>
      _JobProductThumbnailState();
}

class _JobProductThumbnailState extends ConsumerState<_JobProductThumbnail> {
  late Future<Response<Uint8List>> image = _load();

  Future<Response<Uint8List>> _load() => ref
      .read(apiClientProvider)
      .dio
      .get<Uint8List>(
        widget.path,
        options: Options(responseType: ResponseType.bytes),
      );

  @override
  void didUpdateWidget(_JobProductThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.path != oldWidget.path) {
      image = _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 52,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: FutureBuilder<Response<Uint8List>>(
          future: image,
          builder: (context, snapshot) => snapshot.hasData
              ? Image.memory(
                  snapshot.data!.data!,
                  fit: BoxFit.cover,
                  cacheWidth: 156,
                )
              : const Icon(Icons.image_outlined),
        ),
      ),
    );
  }
}

class _DetailItem extends StatelessWidget {
  final String label;
  final String value;

  const _DetailItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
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

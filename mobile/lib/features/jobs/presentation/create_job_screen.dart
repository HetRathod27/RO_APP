import 'package:sterling_ro/features/customers/presentation/customer_picker.dart';
import '../../../app/localization/app_localization.dart';
import 'package:sterling_ro/features/dashboard/providers/dashboard_provider.dart';
import '../../amc/providers/amc_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../customers/providers/customers_provider.dart';
import '../../ro_units/providers/ro_units_provider.dart';
import '../models/job_model.dart';
import '../providers/jobs_provider.dart';

class CreateJobScreen extends ConsumerStatefulWidget {
  final String? customerId;
  final String? roUnitId, contractId;

  const CreateJobScreen({
    super.key,
    this.customerId,
    this.roUnitId,
    this.contractId,
  });

  @override
  ConsumerState<CreateJobScreen> createState() => _CreateJobScreenState();
}

class _CreateJobScreenState extends ConsumerState<CreateJobScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();

  String? _selectedCustomerId;
  String kind = 'SERVICE';
  String? _selectedUnitId, _installationAddressId;
  DateTime _scheduledDate = DateFormatter.indiaNow().add(
    const Duration(hours: 2),
  );
  late TimeOfDay _scheduledTime = TimeOfDay.fromDateTime(_scheduledDate);
  bool _scheduled = true;
  String? _contractId;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedCustomerId = widget.customerId;
    _selectedUnitId = widget.roUnitId;
    _contractId = widget.contractId;
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _scheduledDate,
      firstDate: DateFormatter.indiaNow(),
      lastDate: DateFormatter.indiaNow().add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() {
        _scheduledDate = picked;
        _contractId = null;
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _scheduledTime,
    );
    if (picked != null) {
      setState(() => _scheduledTime = picked);
    }
  }

  Future<void> _submit() async {
    if (_isLoading ||
        (_contractId != null &&
            !ref.read(coverageProvider(_selectedCustomerId ?? '')).hasValue)) {
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (kind == 'INSTALLATION' &&
        _selectedUnitId == null &&
        _installationAddressId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            Localizations.localeOf(context).languageCode == 'gu'
                ? 'ઇન્સ્ટોલેશનનું સરનામું પસંદ કરો'
                : 'Select the installation address',
          ),
        ),
      );
      return;
    }
    if (_selectedCustomerId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.tr('select_customer'))));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final scheduledDateTime = DateFormatter.fromIndia(
        _scheduledDate.year,
        _scheduledDate.month,
        _scheduledDate.day,
        _scheduledTime.hour,
        _scheduledTime.minute,
      );

      final job = JobModel(
        id: '',
        customerId: _selectedCustomerId!,
        roUnitId: _selectedUnitId,
        kind: kind,
        siteId: _installationAddressId,
        status: 'SCHEDULED',
        priority: 'MEDIUM',
        description: _descriptionController.text.trim(),
        scheduledAt: scheduledDateTime,
        hasSchedule: _scheduled,
        amcCovered: _contractId != null,
        amcContractId: _contractId,
      );

      await ref.read(jobsRepositoryProvider).createJob(job);
      if (!mounted) return;
      ref.invalidate(customerDetailProvider(_selectedCustomerId!));
      if (_selectedUnitId != null) {
        ref.invalidate(roUnitDetailProvider(_selectedUnitId!));
      }
      if (_contractId != null) {
        ref.invalidate(amcDetailProvider(_contractId!));
        ref.invalidate(amcListProvider);
      }
      ref.invalidate(jobsListProvider);
      ref.invalidate(assignedVisitsProvider);
      ref.invalidate(dashboardSummaryProvider);

      if (!mounted) return;
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/jobs');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('save_failed')),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gu = Localizations.localeOf(context).languageCode == 'gu';
    final onsite = gu
        ? 'મુલાકાત સમયે ઉત્પાદન ઉમેરો'
        : 'Register during installation';
    final unitsAsync = _selectedCustomerId != null
        ? ref.watch(roUnitsByCustomerProvider(_selectedCustomerId!))
        : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(context.tr('ui_schedule_service_job'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                isDense: false,
                itemHeight: null,
                initialValue: kind,
                items: [
                  for (final v in ['SERVICE', 'INSTALLATION', 'REPAIR'])
                    DropdownMenuItem(value: v, child: Text(context.tr(v))),
                ],
                onChanged: (v) => setState(() => kind = v!),
              ),
              const SizedBox(height: 16),
              // Customer selection
              Text(
                context.tr('ui_customer_required'),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              CustomerPicker(
                value: _selectedCustomerId,
                onChanged: (val) {
                  setState(() {
                    _selectedCustomerId = val;
                    _selectedUnitId = null;
                    _installationAddressId = null;
                    _contractId = null;
                  });
                },
              ),
              const SizedBox(height: 16),

              // RO Unit selection (if customer selected)
              if (_selectedCustomerId != null && unitsAsync != null) ...[
                Text(
                  Localizations.localeOf(context).languageCode == 'gu'
                      ? (kind == 'INSTALLATION'
                            ? 'ઉત્પાદન'
                            : 'ઉત્પાદન (વૈકલ્પિક)')
                      : (kind == 'INSTALLATION'
                            ? 'Product'
                            : context.tr('product_optional')),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                unitsAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text(context.tr('load_failed')),
                  data: (units) {
                    return DropdownButtonFormField<String>(
                      isDense: false,
                      itemHeight: null,
                      key: ValueKey((_selectedCustomerId, kind)),
                      isExpanded: true,
                      initialValue: _selectedUnitId,
                      decoration: const InputDecoration(
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                      hint: Text(
                        kind == 'INSTALLATION'
                            ? onsite
                            : context.tr('ui_select_purifier_unit_optional'),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text(
                            kind == 'INSTALLATION'
                                ? onsite
                                : context.tr('no_product'),
                          ),
                        ),
                        ...units.map((u) {
                          return DropdownMenuItem(
                            value: u.id,
                            child: Text(
                              [
                                    context.productName(u.displayName),
                                    u.siteAddress,
                                    u.serialNumber,
                                  ]
                                  .whereType<String>()
                                  .where((s) => s.isNotEmpty)
                                  .join(' · '),
                              softWrap: true,
                              style: const TextStyle(fontSize: 14),
                            ),
                          );
                        }),
                      ],
                      onChanged: (val) => setState(() {
                        _selectedUnitId = val;
                        _contractId = null;
                      }),
                    );
                  },
                ),
                const SizedBox(height: 16),
              ],

              if (kind == 'INSTALLATION' &&
                  _selectedUnitId == null &&
                  _selectedCustomerId != null) ...[
                ref
                    .watch(customerDetailProvider(_selectedCustomerId!))
                    .when(
                      loading: () => const LinearProgressIndicator(),
                      error: (_, _) => TextButton(
                        onPressed: () => ref.invalidate(
                          customerDetailProvider(_selectedCustomerId!),
                        ),
                        child: Text(context.tr('ui_retry')),
                      ),
                      data: (customer) => DropdownButtonFormField<String>(
                        isDense: false,
                        itemHeight: null,
                        key: ValueKey(_selectedCustomerId),
                        isExpanded: true,
                        initialValue: _installationAddressId,
                        decoration: InputDecoration(
                          labelText: gu
                              ? 'ઇન્સ્ટોલેશનનું સરનામું'
                              : 'Installation address',
                        ),
                        items: [
                          for (final site in customer.sites)
                            DropdownMenuItem(
                              value: site['id'].toString(),
                              child: Text(
                                [
                                  site['label'],
                                  site['lines'],
                                  site['area'],
                                  site['city'],
                                  site['pincode'],
                                ].whereType<String>().join(' · '),
                                softWrap: true,
                              ),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => _installationAddressId = value),
                      ),
                    ),
                const SizedBox(height: 16),
              ],
              // Problem / Service description
              AppTextField(
                controller: _descriptionController,
                label: context.tr('ui_service_description_reported_issue'),
                hint: context.tr('problem_example'),
                maxLines: 3,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return context.tr('description_needed');
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  Localizations.localeOf(context).languageCode == 'gu'
                      ? 'સમય નક્કી કરો'
                      : 'Schedule a time (IST)',
                ),
                value: _scheduled,
                onChanged: (v) => setState(() {
                  _scheduled = v;
                  _contractId = null;
                }),
              ),
              if (_scheduled) ...[
                Text(
                  context.tr('ui_appointment_date_time'),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: _pickDate,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                context.calendarDate(_scheduledDate),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 16,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InkWell(
                        onTap: _pickTime,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _scheduledTime.format(context),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Icon(
                                Icons.access_time_rounded,
                                size: 16,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
              if (_selectedCustomerId != null)
                ref
                    .watch(coverageProvider(_selectedCustomerId ?? ''))
                    .when(
                      loading: () => const LinearProgressIndicator(),
                      error: (_, __) => TextButton(
                        onPressed: () => ref.invalidate(
                          coverageProvider(_selectedCustomerId ?? ''),
                        ),
                        child: Text(context.tr('retry_amc')),
                      ),
                      data: (all) {
                        final gu =
                            Localizations.localeOf(context).languageCode ==
                            'gu';
                        final date = DateUtils.dateOnly(
                          _scheduled
                              ? _scheduledDate
                              : DateFormatter.indiaNow(),
                        );
                        final eligible = all
                            .where(
                              (a) =>
                                  a.customerId == _selectedCustomerId &&
                                  a.isActive &&
                                  a.remainingVisits > 0 &&
                                  (a.roUnitId == null ||
                                      a.roUnitId == _selectedUnitId) &&
                                  !date.isBefore(
                                    DateUtils.dateOnly(a.startDate),
                                  ) &&
                                  !date.isAfter(DateUtils.dateOnly(a.endDate)),
                            )
                            .toList();
                        if (eligible.isEmpty && _contractId == null) {
                          return const SizedBox.shrink();
                        }
                        return DropdownButtonFormField<String>(
                          isDense: false,
                          itemHeight: null,
                          key: ValueKey(
                            '$_selectedCustomerId:$_selectedUnitId:$date',
                          ),
                          initialValue: eligible.any((a) => a.id == _contractId)
                              ? _contractId
                              : '',
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: gu ? 'સેવા કરાર' : 'Service coverage',
                          ),
                          items: [
                            DropdownMenuItem(
                              value: '',
                              child: Text(gu ? 'કરાર વગર' : 'Without AMC'),
                            ),
                            for (final a in eligible)
                              DropdownMenuItem(
                                value: a.id,
                                child: Text(
                                  gu
                                      ? 'AMC · ${context.displayDate(a.endDate)} સુધી · ${a.remainingVisits} મુલાકાત બાકી'
                                      : 'AMC until ${context.displayDate(a.endDate)} · ${a.remainingVisits} visits left',
                                  softWrap: true,
                                ),
                              ),
                          ],
                          validator: (_) =>
                              _contractId != null &&
                                  !eligible.any((a) => a.id == _contractId)
                              ? context.tr('choose_amc')
                              : null,
                          onChanged: (v) =>
                              setState(() => _contractId = v == '' ? null : v),
                        );
                      },
                    ),
              const SizedBox(height: 28),

              AppButton(
                text: context.tr('ui_schedule_service_job'),
                isLoading: _isLoading,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

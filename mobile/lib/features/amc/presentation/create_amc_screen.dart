import '../../../app/localization/app_localization.dart';
import '../../ro_units/providers/ro_units_provider.dart';
import 'package:sterling_ro/features/dashboard/providers/dashboard_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../customers/providers/customers_provider.dart';
import '../models/amc_model.dart';
import '../providers/amc_provider.dart';

class CreateAMCScreen extends ConsumerStatefulWidget {
  final String? customerId;

  const CreateAMCScreen({super.key, this.customerId});

  @override
  ConsumerState<CreateAMCScreen> createState() => _CreateAMCScreenState();
}

class _CreateAMCScreenState extends ConsumerState<CreateAMCScreen> {
  final _formKey = GlobalKey<FormState>();
  final _visitsController = TextEditingController(text: '3');
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();

  String? _selectedCustomerId;
  String? _unit;
  DateTime _startDate = DateFormatter.indiaNow();
  DateTime _endDate = DateFormatter.indiaNow().add(const Duration(days: 365));
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedCustomerId = widget.customerId;
  }

  @override
  void dispose() {
    _visitsController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateFormatter.indiaNow().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked;
        _endDate = picked.add(const Duration(days: 365));
      });
    }
  }

  Future<void> _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate,
      firstDate: _startDate.add(const Duration(days: 1)),
      lastDate: _startDate.add(const Duration(days: 730)),
    );
    if (picked != null) {
      setState(() => _endDate = picked);
    }
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCustomerId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.tr('select_customer'))));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final visits = int.tryParse(_visitsController.text.trim()) ?? 3;
      final amountPaise = _amountController.text.trim().isNotEmpty
          ? CurrencyFormatter.rupeesToPaise(
              _amountController.text.trim(),
            ).toString()
          : null;

      final contract = AMCModel(
        id: '',
        customerId: _selectedCustomerId!,
        roUnitId: _unit,
        startDate: _startDate,
        endDate: _endDate,
        totalVisitsAllowed: visits,
        amountPaise: amountPaise,
        status: 'ACTIVE',
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );

      await ref.read(amcRepositoryProvider).createContract(contract);
      if (!mounted) return;
      ref.invalidate(amcListProvider);
      ref.invalidate(dashboardSummaryProvider);

      if (!mounted) return;
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/amc');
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
    final customersAsync = ref.watch(customerPickerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(context.tr('ui_create_amc_contract'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.tr('ui_customer_required'),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              customersAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text(context.tr('load_failed')),
                data: (customers) {
                  return DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: _selectedCustomerId,
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    hint: Text(context.tr('ui_select_customer')),
                    items: customers.map((c) {
                      return DropdownMenuItem(
                        value: c.id,
                        child: Text(
                          '${c.name} (+91 ${c.phone})',
                          style: const TextStyle(fontSize: 14),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() {
                      _selectedCustomerId = val;
                      _unit = null;
                    }),
                    validator: (val) =>
                        val == null ? context.tr('select_customer') : null,
                  );
                },
              ),
              const SizedBox(height: 16),

              if (_selectedCustomerId != null) ...[
                ref
                    .watch(roUnitsByCustomerProvider(_selectedCustomerId!))
                    .when(
                      loading: () => const LinearProgressIndicator(),
                      error: (_, __) => TextButton(
                        onPressed: () => ref.invalidate(
                          roUnitsByCustomerProvider(_selectedCustomerId!),
                        ),
                        child: Text(context.tr('ui_retry')),
                      ),
                      data: (units) => DropdownButtonFormField<String>(
                        key: ValueKey(_selectedCustomerId),
                        isExpanded: true,
                        initialValue: _unit ?? '',
                        items: [
                          DropdownMenuItem(
                            value: '',
                            child: Text(
                              Localizations.localeOf(context).languageCode ==
                                      'gu'
                                  ? 'ગ્રાહકનાં બધાં આરઓ'
                                  : 'All customer machines',
                            ),
                          ),
                          for (final u in units)
                            DropdownMenuItem(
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
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (id) =>
                            setState(() => _unit = id == '' ? null : id),
                      ),
                    ),
                const SizedBox(height: 16),
              ],
              // Date Range Picker Row
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('ui_start_date'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: _pickStartDate,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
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
                                  context.calendarDate(_startDate),
                                  style: const TextStyle(
                                    fontSize: 13,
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
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('ui_end_date'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: _pickEndDate,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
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
                                  context.calendarDate(_endDate),
                                  style: const TextStyle(
                                    fontSize: 13,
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
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              AppTextField(
                controller: _visitsController,
                label: context.tr('ui_total_free_covered_visits'),
                hint: context.tr('sample_visits'),
                keyboardType: TextInputType.number,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return context.tr('visits_required');
                  }
                  final num = int.tryParse(val.trim());
                  if (num == null || num <= 0) return context.tr('positive');
                  return null;
                },
              ),
              const SizedBox(height: 16),

              AppTextField(
                controller: _amountController,
                validator: (value) {
                  final amount = value?.trim() ?? '';
                  if (amount.isEmpty) return null;
                  if (!RegExp(r'^\d{1,13}(\.\d{1,2})?$').hasMatch(amount)) {
                    return Localizations.localeOf(context).languageCode == 'gu'
                        ? 'ઉદાહરણ 2500.50'
                        : 'Enter an amount such as 2500.50';
                  }
                  return null;
                },
                label: context.tr('ui_contract_fee_inr_optional'),
                hint: context.tr('amc_rate'),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                prefix: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                  child: const Text(
                    '₹ ',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              AppTextField(
                controller: _notesController,
                label: context.tr('ui_contract_terms_notes'),
                hint: context.tr('amc_notes'),
                maxLines: 3,
              ),
              const SizedBox(height: 28),

              AppButton(
                text: context.tr('ui_issue_amc_contract'),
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

import 'package:sterling_ro/features/dashboard/providers/dashboard_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_localization.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../auth/providers/auth_provider.dart';
import '../../customers/models/customer_model.dart';
import '../../customers/providers/customers_provider.dart';
import '../../jobs/models/job_model.dart';
import '../../jobs/providers/jobs_provider.dart';
import '../models/invoice_model.dart';
import '../providers/billing_provider.dart';

class CreateInvoiceScreen extends ConsumerStatefulWidget {
  final String? initialCustomerId;
  final String? initialServiceJobId;

  const CreateInvoiceScreen({
    super.key,
    this.initialCustomerId,
    this.initialServiceJobId,
  });

  @override
  ConsumerState<CreateInvoiceScreen> createState() =>
      _CreateInvoiceScreenState();
}

class _LineItemEntry {
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController quantityController = TextEditingController(
    text: '1',
  );
  final TextEditingController unitRateController = TextEditingController();

  void dispose() {
    descriptionController.dispose();
    quantityController.dispose();
    unitRateController.dispose();
  }

  int get quantity => int.tryParse(quantityController.text.trim()) ?? 1;

  int get unitRatePaise =>
      CurrencyFormatter.rupeesToPaise(unitRateController.text.trim());

  int get totalPaise => quantity * unitRatePaise;
}

class _CreateInvoiceScreenState extends ConsumerState<CreateInvoiceScreen> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedCustomerId;
  String? _selectedJobId;
  List<JobModel> _customerJobs = const [];
  List<Map<String, dynamic>> _unallocatedIncome = const [];
  bool _loadingCustomerContext = false;
  final _discount = TextEditingController(text: '0');
  int get discount => CurrencyFormatter.rupeesToPaise(_discount.text.trim());
  final _taxPercentController = TextEditingController(text: '0');
  final List<_LineItemEntry> _items = [];
  bool _isLoading = false;

  bool get _gu => Localizations.localeOf(context).languageCode == 'gu';

  @override
  void initState() {
    super.initState();
    _selectedCustomerId = widget.initialCustomerId;
    _selectedJobId = widget.initialServiceJobId;
    _addNewLineItem();
    _discount.addListener(() => setState(() {}));
    _taxPercentController.addListener(() => setState(() {}));
    if (_selectedCustomerId != null && _selectedCustomerId!.isNotEmpty) {
      Future.microtask(() => _loadCustomerBillingContext(_selectedCustomerId!));
    }
  }

  Future<void> _loadCustomerBillingContext(String customerId) async {
    setState(() => _loadingCustomerContext = true);
    try {
      final api = ref.read(apiClientProvider);
      final billingRepo = ref.read(billingRepositoryProvider);
      final jobsFuture = api.pages(
        '/jobs',
        queryParameters: {'customerId': customerId, 'limit': 50},
      );
      final incomeFuture = billingRepo.getUnallocatedIncome(
        customerId: customerId,
      );
      final rawJobs = await jobsFuture;
      final income = await incomeFuture;
      if (!mounted || _selectedCustomerId != customerId) return;
      final jobs = rawJobs
          .map((e) => JobModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .where((j) => j.status != 'CANCELLED')
          .toList();
      setState(() {
        _customerJobs = jobs;
        _unallocatedIncome = income;
        if (_selectedJobId != null &&
            !jobs.any((j) => j.id == _selectedJobId)) {
          _selectedJobId = null;
        }
        _loadingCustomerContext = false;
      });
    } catch (_) {
      if (mounted && _selectedCustomerId == customerId) {
        setState(() => _loadingCustomerContext = false);
      }
    }
  }

  int get _existingIncomeForSelectedJobPaise {
    final jobId = _selectedJobId;
    if (jobId == null || jobId.isEmpty) return 0;
    return _unallocatedIncome
        .where((p) => p['jobId']?.toString() == jobId)
        .fold(0, (sum, p) => sum + (int.tryParse('${p['amountPaise']}') ?? 0));
  }

  void _addNewLineItem() {
    final entry = _LineItemEntry();
    entry.quantityController.addListener(() => setState(() {}));
    entry.unitRateController.addListener(() => setState(() {}));
    _items.add(entry);
    setState(() {});
  }

  void _removeLineItem(int index) {
    if (_items.length > 1) {
      _items[index].dispose();
      _items.removeAt(index);
      setState(() {});
    }
  }

  @override
  void dispose() {
    for (final item in _items) {
      item.dispose();
    }
    _discount.dispose();
    _taxPercentController.dispose();
    super.dispose();
  }

  int get _subtotalPaise {
    return _items.fold(0, (acc, item) => acc + item.totalPaise);
  }

  int get _taxPercentBps {
    return CurrencyFormatter.rupeesToPaise(_taxPercentController.text.trim());
  }

  int get _taxPaise {
    final taxable = _subtotalPaise - discount;
    if (taxable <= 0 || _taxPercentBps <= 0) return 0;
    return (taxable * _taxPercentBps + 5000) ~/ 10000;
  }

  int get _totalPaise => _subtotalPaise - discount + _taxPaise;

  Future<void> _submitInvoice() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCustomerId == null || _selectedCustomerId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _gu
                ? 'કૃપા કરીને આ રસીદ માટે ગ્રાહક પસંદ કરો'
                : 'Please select a customer for this receipt',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _gu
                ? 'ઓછામાં ઓછી એક વિગત ઉમેરો'
                : 'Please add at least one line item',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (_totalPaise < _existingIncomeForSelectedJobPaise) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _gu
                ? 'કુલ રકમ પહેલેથી મળેલી આવક (${CurrencyFormatter.formatPaise(_existingIncomeForSelectedJobPaise)}) કરતાં ઓછી ન હોઈ શકે'
                : 'Grand total cannot be less than already recorded income (${CurrencyFormatter.formatPaise(_existingIncomeForSelectedJobPaise)})',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final invoiceItems = _items.map((item) {
      return InvoiceItemModel(
        description: item.descriptionController.text.trim(),
        quantity: item.quantity,
        unitRatePaise: item.unitRatePaise.toString(),
        totalPaise: item.totalPaise.toString(),
      );
    }).toList();

    setState(() => _isLoading = true);

    try {
      final billingRepo = ref.read(billingRepositoryProvider);
      final newInvoice = await billingRepo.createInvoice(
        customerId: _selectedCustomerId!,
        serviceJobId: _selectedJobId,
        items: invoiceItems,
        taxPaise: _taxPaise,
        taxPercentBps: _taxPercentBps,
        discountPaise: discount,
      );

      ref.invalidate(invoiceListProvider);
      ref.invalidate(dashboardSummaryProvider);
      ref.invalidate(customerDetailProvider(_selectedCustomerId!));
      if (_selectedJobId != null) {
        ref.invalidate(jobsListProvider);
        ref.invalidate(jobDetailProvider(_selectedJobId!));
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _gu
                  ? 'રસીદ ${newInvoice.invoiceNumber} સફળતાપૂર્વક બની ગઈ!'
                  : 'Receipt ${newInvoice.invoiceNumber} created successfully!',
            ),
            backgroundColor: AppColors.success,
          ),
        );
        context.pushReplacement('/invoices/${newInvoice.id}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _gu
                  ? 'રસીદ બની નથી. વિગતો તપાસો.'
                  : 'Could not create the receipt. Check the details.',
            ),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    final gu = _gu;
    final customersAsync = ref.watch(customerPickerProvider);
    final existingIncome = _existingIncomeForSelectedJobPaise;
    final estimatedBalance = _totalPaise - existingIncome;

    return Scaffold(
      appBar: AppBar(title: Text(loc.translate('create_invoice'))),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Customer & optional Service Visit Selection
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loc.translate('customer'),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  customersAsync.when(
                    data: (List<CustomerModel> customers) {
                      final matchedId =
                          customers.any((c) => c.id == _selectedCustomerId)
                          ? _selectedCustomerId
                          : null;
                      CustomerModel? selectedCustomer;
                      if (matchedId != null) {
                        selectedCustomer = customers.firstWhere(
                          (c) => c.id == matchedId,
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: matchedId,
                            decoration: InputDecoration(
                              hintText: loc.translate('select_customer'),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              prefixIcon: const Icon(Icons.person_outline),
                            ),
                            items: customers.map((c) {
                              return DropdownMenuItem(
                                value: c.id,
                                child: Text(
                                  '${c.name} (${c.phone})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setState(() {
                                _selectedCustomerId = val;
                                _selectedJobId = null;
                                _customerJobs = const [];
                                _unallocatedIncome = const [];
                              });
                              if (val != null) {
                                _loadCustomerBillingContext(val);
                              }
                            },
                            validator: (val) => val == null
                                ? (gu
                                      ? 'ગ્રાહક પસંદ કરો'
                                      : 'Please select customer')
                                : null,
                          ),
                          if (selectedCustomer?.referenceSource != null &&
                              selectedCustomer!.referenceSource!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                '${gu ? 'સંદર્ભ' : 'Ref.'}: ${context.tr(selectedCustomer.referenceSource!)}${selectedCustomer.referrerName != null ? ' · ${selectedCustomer.referrerName}' : ''}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (err, _) => Text(
                      context.tr('load_failed'),
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                  if (_loadingCustomerContext) ...[
                    const SizedBox(height: 12),
                    const LinearProgressIndicator(),
                  ] else if (_selectedCustomerId != null &&
                      _customerJobs.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue:
                          _customerJobs.any((j) => j.id == _selectedJobId)
                          ? _selectedJobId
                          : '',
                      decoration: InputDecoration(
                        labelText: gu
                            ? 'સર્વિસ / ઇન્સ્ટોલેશન કામ (વૈકલ્પિક)'
                            : 'Link service / installation visit (optional)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: '',
                          child: Text(
                            gu ? 'સીધી રસીદ (કામ વિના)' : 'Standalone receipt',
                          ),
                        ),
                        for (final j in _customerJobs)
                          DropdownMenuItem(
                            value: j.id,
                            child: Text(
                              '${j.description}${_unallocatedIncome.any((p) => p['jobId'] == j.id) ? (gu ? ' • અગાઉ આવક નોંધાયેલ' : ' • Has recorded income') : ''}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (val) => setState(
                        () => _selectedJobId = (val == null || val.isEmpty)
                            ? null
                            : val,
                      ),
                    ),
                  ],
                  if (existingIncome > 0) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.link_rounded,
                            color: AppColors.primary,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              gu
                                  ? 'આ કામ માટે નોંધાયેલ આવક / એડવાન્સ ${CurrencyFormatter.formatPaise(existingIncome)} આ રસીદ સાથે આપમેળે જોડાશે (બમણી આવક નહીં ગણાય).'
                                  : 'Recorded income / advance of ${CurrencyFormatter.formatPaise(existingIncome)} on this visit will link automatically without duplicating revenue.',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Line items header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  loc.translate('line_items'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton.icon(
                  onPressed: _addNewLineItem,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(loc.translate('add_item')),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Line items list
            ..._items.asMap().entries.map((entry) {
              final index = entry.key;
              final item = entry.value;

              return AppCard(
                margin: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${gu ? 'વિગત' : 'Item'} #${index + 1}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                        if (_items.length > 1)
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AppColors.error,
                              size: 20,
                            ),
                            onPressed: () => _removeLineItem(index),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    AppTextField(
                      controller: item.descriptionController,
                      label: loc.translate('item_description'),
                      hint: context.tr('example_charge'),
                      validator: (val) => (val == null || val.trim().isEmpty)
                          ? (gu ? 'જરૂરી છે' : 'Required')
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: AppTextField(
                            controller: item.quantityController,
                            label: loc.translate('quantity'),
                            keyboardType: TextInputType.number,
                            validator: (val) {
                              final num = int.tryParse(val ?? '');
                              if (num == null || num <= 0) {
                                return gu ? 'ઓછામાં ઓછું 1' : 'Min 1';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 3,
                          child: AppTextField(
                            controller: item.unitRateController,
                            label: '${loc.translate('unit_price')} (₹)',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return gu ? 'જરૂરી છે' : 'Required';
                              }
                              if (!RegExp(
                                r'^\d+(?:\.\d{1,2})?$',
                              ).hasMatch(val.trim())) {
                                return gu ? 'અમાન્ય' : 'Invalid';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        '${gu ? 'કુલ' : 'Total'}: ${CurrencyFormatter.formatPaise(item.totalPaise)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),

            const SizedBox(height: 12),

            // Summary Card
            AppCard(
              child: Column(
                children: [
                  AppTextField(
                    controller: _discount,
                    label: gu ? 'ડિસ્કાઉન્ટ (₹)' : 'Discount (₹)',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (_) => discount < 0 || discount > _subtotalPaise
                        ? '0 – ${CurrencyFormatter.formatPaise(_subtotalPaise)}'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: _taxPercentController,
                    label: gu ? 'વૈકલ્પિક કર (%)' : 'Optional tax (%)',
                    hint: '0',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (val) {
                      final trimmed = (val ?? '').trim();
                      if (trimmed.isEmpty) return null;
                      if (!RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(trimmed)) {
                        return gu ? 'અમાન્ય ટકાવારી' : 'Invalid %';
                      }
                      final bps = CurrencyFormatter.rupeesToPaise(trimmed);
                      if (bps < 0 || bps > 10000) return '0 – 100%';
                      return null;
                    },
                  ),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        loc.translate('subtotal'),
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                      Text(CurrencyFormatter.formatPaise(_subtotalPaise)),
                    ],
                  ),
                  if (discount > 0) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          gu ? 'ડિસ્કાઉન્ટ' : 'Discount',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text('-${CurrencyFormatter.formatPaise(discount)}'),
                      ],
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _taxPercentBps > 0
                            ? '${loc.translate('tax')} (${_taxPercentController.text.trim()}%)'
                            : loc.translate('tax'),
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                      Text(CurrencyFormatter.formatPaise(_taxPaise)),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        loc.translate('total_amount'),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        CurrencyFormatter.formatPaise(_totalPaise),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  if (existingIncome > 0) ...[
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          gu
                              ? 'અગાઉ મળેલ આવક / એડવાન્સ'
                              : 'Already recorded income',
                          style: const TextStyle(color: AppColors.success),
                        ),
                        Text(
                          '-${CurrencyFormatter.formatPaise(existingIncome)}',
                          style: const TextStyle(
                            color: AppColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          gu ? 'બાકી રહેતી રકમ' : 'Estimated balance due',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          CurrencyFormatter.formatPaise(estimatedBalance),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: estimatedBalance > 0
                                ? AppColors.warning
                                : AppColors.success,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            AppButton(
              text: loc.translate('generate_invoice'),
              isLoading: _isLoading,
              onPressed: _submitInvoice,
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

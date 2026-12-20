import 'package:sterling_ro/features/dashboard/providers/dashboard_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_localization.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../customers/providers/customers_provider.dart';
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
  final _discount = TextEditingController(text: '0');
  int get discount => CurrencyFormatter.rupeesToPaise(_discount.text.trim());
  final _taxController = TextEditingController(text: '0');
  final List<_LineItemEntry> _items = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedCustomerId = widget.initialCustomerId;
    _addNewLineItem();
    _discount.addListener(() => setState(() {}));
    _taxController.addListener(() => setState(() {}));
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
    _taxController.dispose();
    super.dispose();
  }

  int get _subtotalPaise {
    return _items.fold(0, (acc, item) => acc + item.totalPaise);
  }

  int get _taxPaise {
    return CurrencyFormatter.rupeesToPaise(_taxController.text.trim());
  }

  int get _totalPaise => _subtotalPaise - discount + _taxPaise;

  Future<void> _submitInvoice() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCustomerId == null || _selectedCustomerId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a customer for this invoice'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one line item'),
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
        serviceJobId: widget.initialServiceJobId,
        items: invoiceItems,
        taxPaise: _taxPaise,
        discountPaise: discount,
      );

      ref.invalidate(invoiceListProvider);
      ref.invalidate(dashboardSummaryProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Invoice ${newInvoice.invoiceNumber} created successfully!',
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
            content: Text('Failed to create invoice: $e'),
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
    final customersAsync = ref.watch(customerListProvider);

    return Scaffold(
      appBar: AppBar(title: Text(loc.translate('create_invoice'))),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Customer Selection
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
                    data: (customers) {
                      return DropdownButtonFormField<String>(
                        value: _selectedCustomerId,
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
                            child: Text('${c.name} (${c.phone})'),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setState(() => _selectedCustomerId = val);
                        },
                        validator: (val) =>
                            val == null ? 'Please select customer' : null,
                      );
                    },
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (err, _) => Text(
                      'Error loading customers: $err',
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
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
                          'Item #${index + 1}',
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
                      hint: 'e.g. Sediment Filter / Service Charge',
                      validator: (val) => (val == null || val.trim().isEmpty)
                          ? 'Required'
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
                              if (num == null || num <= 0) return 'Min 1';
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
                                return 'Required';
                              }
                              if (!RegExp(
                                r'^\d+(?:\.\d{1,2})?$',
                              ).hasMatch(val.trim())) {
                                return 'Invalid';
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
                        'Total: ${CurrencyFormatter.formatPaise(item.totalPaise)}',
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
                    label: Localizations.localeOf(context).languageCode == 'gu'
                        ? 'ડિસ્કાઉન્ટ (₹)'
                        : 'Discount (₹)',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (_) => discount < 0 || discount > _subtotalPaise
                        ? '0 – ${CurrencyFormatter.formatPaise(_subtotalPaise)}'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: _taxController,
                    label: '${loc.translate('tax_amount')} (₹)',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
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
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        loc.translate('tax'),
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

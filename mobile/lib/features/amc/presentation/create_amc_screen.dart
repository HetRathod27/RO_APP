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
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 365));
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
      lastDate: DateTime.now().add(const Duration(days: 365)),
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
      firstDate: _startDate,
      lastDate: _startDate.add(const Duration(days: 730)),
    );
    if (picked != null) {
      setState(() => _endDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCustomerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a customer for this AMC contract')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final visits = int.tryParse(_visitsController.text.trim()) ?? 3;
      final amountPaise = _amountController.text.trim().isNotEmpty
          ? CurrencyFormatter.rupeesToPaise(_amountController.text.trim()).toString()
          : null;

      final contract = AMCModel(
        id: '',
        customerId: _selectedCustomerId!,
        startDate: _startDate,
        endDate: _endDate,
        totalVisitsAllowed: visits,
        amountPaise: amountPaise,
        status: 'ACTIVE',
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      );

      await ref.read(amcRepositoryProvider).createContract(contract);
      ref.invalidate(amcListProvider);

      if (mounted) context.pop();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error creating AMC: $e'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final customersAsync = ref.watch(customersListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Create AMC Contract'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Customer *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              customersAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Error: $e'),
                data: (customers) {
                  return DropdownButtonFormField<String>(
                    value: _selectedCustomerId,
                    decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
                    hint: const Text('Select Customer'),
                    items: customers.map((c) {
                      return DropdownMenuItem(
                        value: c.id,
                        child: Text('${c.name} (+91 ${c.phone})', style: const TextStyle(fontSize: 14)),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedCustomerId = val),
                    validator: (val) => val == null ? 'Customer is required' : null,
                  );
                },
              ),
              const SizedBox(height: 16),

              // Date Range Picker Row
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Start Date *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: _pickStartDate,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(DateFormatter.formatDate(_startDate), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.primary),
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
                        const Text('End Date *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: _pickEndDate,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(DateFormatter.formatDate(_endDate), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.primary),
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
                label: 'Total Free/Covered Visits *',
                hint: 'e.g. 3',
                keyboardType: TextInputType.number,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Visits count required';
                  final num = int.tryParse(val.trim());
                  if (num == null || num <= 0) return 'Must be 1 or more';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              AppTextField(
                controller: _amountController,
                label: 'Contract Fee (₹ INR Optional)',
                hint: 'e.g. 2500',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                prefix: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  child: const Text('₹ ', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                ),
              ),
              const SizedBox(height: 16),

              AppTextField(
                controller: _notesController,
                label: 'Contract Terms / Notes',
                hint: 'e.g. Includes 3 filter cleanings and 1 membrane replacement',
                maxLines: 3,
              ),
              const SizedBox(height: 28),

              AppButton(
                text: 'Issue AMC Contract',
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


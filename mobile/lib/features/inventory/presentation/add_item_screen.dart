import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../models/inventory_item_model.dart';
import '../providers/inventory_provider.dart';

class AddItemScreen extends ConsumerStatefulWidget {
  const AddItemScreen({super.key});

  @override
  ConsumerState<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends ConsumerState<AddItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _partNumberController = TextEditingController();
  final _priceController = TextEditingController();
  final _initialStockController = TextEditingController(text: '0');
  final _reorderThresholdController = TextEditingController(text: '5');
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _partNumberController.dispose();
    _priceController.dispose();
    _initialStockController.dispose();
    _reorderThresholdController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final unitPricePaise = CurrencyFormatter.rupeesToPaise(_priceController.text);
      final stockQty = int.tryParse(_initialStockController.text.trim()) ?? 0;
      final threshold = int.tryParse(_reorderThresholdController.text.trim()) ?? 5;

      final item = InventoryItemModel(
        id: '',
        name: _nameController.text.trim(),
        partNumber: _partNumberController.text.trim().isEmpty ? null : _partNumberController.text.trim(),
        unitPricePaise: unitPricePaise.toString(),
        stockQuantity: stockQty,
        lowStockThreshold: threshold,
      );

      await ref.read(inventoryRepositoryProvider).createItem(item);
      ref.invalidate(inventoryListProvider);

      if (mounted) context.pop();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error creating item: $e'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Add Inventory Part'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: _nameController,
                label: 'Part / Component Name *',
                hint: 'e.g. Sediment Filter 10", RO Membrane 80 GPD',
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Part name is required';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              AppTextField(
                controller: _partNumberController,
                label: 'Part Number / SKU (Optional)',
                hint: 'e.g. SF-10-PP, MEM-80G',
              ),
              const SizedBox(height: 16),

              AppTextField(
                controller: _priceController,
                label: 'Unit Selling Rate (₹ INR) *',
                hint: 'e.g. 350.00',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                prefix: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  child: const Text('₹ ', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Unit price is required';
                  final paise = CurrencyFormatter.rupeesToPaise(val);
                  if (paise <= 0) return 'Price must be greater than 0';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      controller: _initialStockController,
                      label: 'Initial Stock Count',
                      hint: '0',
                      keyboardType: TextInputType.number,
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) return 'Required';
                        final num = int.tryParse(val.trim());
                        if (num == null || num < 0) return 'Invalid';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppTextField(
                      controller: _reorderThresholdController,
                      label: 'Low Stock Alert At',
                      hint: '5',
                      keyboardType: TextInputType.number,
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) return 'Required';
                        final num = int.tryParse(val.trim());
                        if (num == null || num < 0) return 'Invalid';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              AppButton(
                text: 'Add to Inventory',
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


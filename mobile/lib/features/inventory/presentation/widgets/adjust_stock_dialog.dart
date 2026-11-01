import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../models/inventory_item_model.dart';

class AdjustStockDialog extends StatefulWidget {
  final InventoryItemModel item;

  const AdjustStockDialog({super.key, required this.item});

  static Future<Map<String, dynamic>?> show({
    required BuildContext context,
    required InventoryItemModel item,
  }) async {
    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AdjustStockDialog(item: item),
    );
  }

  @override
  State<AdjustStockDialog> createState() => _AdjustStockDialogState();
}

class _AdjustStockDialogState extends State<AdjustStockDialog> {
  final _deltaController = TextEditingController();
  final _notesController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _isAddition = true;
  String _reasonCode = 'PURCHASE_RECEIPT';

  final List<Map<String, String>> _additionReasons = [
    {'code': 'PURCHASE_RECEIPT', 'label': 'Purchase / Vendor Replenishment'},
    {'code': 'CUSTOMER_RETURN', 'label': 'Customer Return'},
    {'code': 'PHYSICAL_AUDIT_CORRECTION', 'label': 'Physical Audit Surplus'},
  ];

  final List<Map<String, String>> _deductionReasons = [
    {'code': 'DAMAGED_SCRAP', 'label': 'Damaged / Broken Scrap Write-off'},
    {'code': 'PHYSICAL_AUDIT_CORRECTION', 'label': 'Physical Audit Deficit'},
  ];

  @override
  void dispose() {
    _deltaController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reasons = _isAddition ? _additionReasons : _deductionReasons;
    if (!reasons.any((r) => r['code'] == _reasonCode)) {
      _reasonCode = reasons.first['code']!;
    }

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text('Adjust Stock: ${widget.item.name}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Current Stock: ${widget.item.stockQuantity} units',
                style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary, fontSize: 14),
              ),
              const SizedBox(height: 14),

              // Segmented Toggle: Add or Deduct
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('+ Add Stock')),
                      selected: _isAddition,
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: _isAddition ? Colors.white : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (val) {
                        setState(() {
                          _isAddition = true;
                          _reasonCode = 'PURCHASE_RECEIPT';
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('- Deduct Stock')),
                      selected: !_isAddition,
                      selectedColor: AppColors.error,
                      labelStyle: TextStyle(
                        color: !_isAddition ? Colors.white : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (val) {
                        setState(() {
                          _isAddition = false;
                          _reasonCode = 'DAMAGED_SCRAP';
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Quantity input
              AppTextField(
                controller: _deltaController,
                label: 'Adjustment Quantity *',
                hint: 'e.g. 10',
                keyboardType: TextInputType.number,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Quantity is required';
                  final num = int.tryParse(val.trim());
                  if (num == null || num <= 0) return 'Must be a positive number';
                  if (!_isAddition && num > widget.item.stockQuantity) {
                    return 'Cannot deduct more than current stock (${widget.item.stockQuantity})';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // Reason code dropdown
              const Text('Mandatory Reason Code *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _reasonCode,
                decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
                items: reasons.map((r) {
                  return DropdownMenuItem(
                    value: r['code'],
                    child: Text(r['label']!, style: const TextStyle(fontSize: 13)),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _reasonCode = val);
                },
              ),
              const SizedBox(height: 14),

              AppTextField(
                controller: _notesController,
                label: 'Audit Notes (Optional)',
                hint: 'Vendor Invoice # / remarks',
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _isAddition ? AppColors.primary : AppColors.error,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              final rawQty = int.parse(_deltaController.text.trim());
              final delta = _isAddition ? rawQty : -rawQty;
              Navigator.of(context).pop({
                'quantityDelta': delta,
                'reasonCode': _reasonCode,
                'notes': _notesController.text.trim(),
              });
            }
          },
          child: const Text('Confirm Adjustment'),
        ),
      ],
    );
  }
}


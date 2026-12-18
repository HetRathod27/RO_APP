import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../inventory/providers/inventory_provider.dart';

class AddJobPartDialog extends ConsumerStatefulWidget {
  const AddJobPartDialog({super.key});

  static Future<Map<String, dynamic>?> show({required BuildContext context}) async {
    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => const AddJobPartDialog(),
    );
  }

  @override
  ConsumerState<AddJobPartDialog> createState() => _AddJobPartDialogState();
}

class _AddJobPartDialogState extends ConsumerState<AddJobPartDialog> {
  String? _selectedItemId;
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final inventoryAsync = ref.watch(inventoryListProvider);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Record Part Consumed', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
      content: inventoryAsync.when(
        loading: () => const SizedBox(height: 100, child: Center(child: CircularProgressIndicator())),
        error: (e, _) => Text('Error loading inventory: $e'),
        data: (items) {
          if (items.isEmpty) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'No parts registered in inventory. Please add items in Inventory first.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            );
          }

          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Select Part Item', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _selectedItemId,
                  decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10)),
                  hint: const Text('Choose spare part'),
                  items: items.map((item) {
                    final isOutOfStock = item.stockQuantity <= 0;
                    return DropdownMenuItem<String>(
                      value: item.id,
                      enabled: !isOutOfStock,
                      child: Text(
                        '${item.name} (${item.stockQuantity} in stock)',
                        style: TextStyle(
                          color: isOutOfStock ? AppColors.textMuted : AppColors.textPrimary,
                          fontSize: 13,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedItemId = val),
                ),
                const SizedBox(height: 16),
                const Text('Quantity Used', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline, color: AppColors.primary),
                      onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceDim,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text('$_quantity', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
                      onPressed: () => setState(() => _quantity++),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          onPressed: _selectedItemId == null
              ? null
              : () => Navigator.of(context).pop({
                    'inventoryItemId': _selectedItemId,
                    'quantityUsed': _quantity,
                  }),
          child: const Text('Record Usage'),
        ),
      ],
    );
  }
}


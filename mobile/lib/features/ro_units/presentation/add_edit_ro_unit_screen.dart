import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../models/ro_unit_model.dart';
import '../providers/ro_units_provider.dart';

class AddEditROUnitScreen extends ConsumerStatefulWidget {
  final String customerId;
  final String? unitId;

  const AddEditROUnitScreen({
    super.key,
    required this.customerId,
    this.unitId,
  });

  bool get isEdit => unitId != null;

  @override
  ConsumerState<AddEditROUnitScreen> createState() => _AddEditROUnitScreenState();
}

class _AddEditROUnitScreenState extends ConsumerState<AddEditROUnitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _serialNumberController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime? _installationDate = DateTime.now();
  bool _isLoading = false;

  @override
  void dispose() {
    _brandController.dispose();
    _modelController.dispose();
    _serialNumberController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _installationDate ?? DateTime.now(),
      firstDate: DateTime(2010),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() => _installationDate = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final unit = ROUnitModel(
        id: widget.unitId ?? '',
        customerId: widget.customerId,
        brand: _brandController.text.trim(),
        model: _modelController.text.trim().isEmpty ? null : _modelController.text.trim(),
        serialNumber: _serialNumberController.text.trim().isEmpty ? null : _serialNumberController.text.trim(),
        installationDate: _installationDate,
        address: _addressController.text.trim().isEmpty ? null : _addressController.text.trim(),
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      );

      final repo = ref.read(roUnitsRepositoryProvider);
      if (widget.isEdit) {
        await repo.updateROUnit(widget.unitId!, unit);
      } else {
        await repo.createROUnit(unit);
      }

      ref.invalidate(roUnitsByCustomerProvider(widget.customerId));
      if (mounted) context.pop();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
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
        title: Text(widget.isEdit ? 'Edit RO Purifier' : 'Register RO Purifier'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: _brandController,
                label: 'Purifier Brand *',
                hint: 'e.g. Kent, Aquaguard, Pureit, Assembled',
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Brand name is required';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              AppTextField(
                controller: _modelController,
                label: 'Model Name / Specifications',
                hint: 'e.g. Grand Plus 8L, Under Sink RO+UV',
              ),
              const SizedBox(height: 16),

              AppTextField(
                controller: _serialNumberController,
                label: 'Serial Number (Optional)',
                hint: 'Unique purifier serial number',
              ),
              const SizedBox(height: 16),

              // Installation Date Picker
              const Text(
                'Installation Date',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: _selectDate,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        DateFormatter.formatDate(_installationDate),
                        style: const TextStyle(fontSize: 15, color: AppColors.textPrimary, fontWeight: FontWeight.w500),
                      ),
                      const Icon(Icons.calendar_today_outlined, size: 18, color: AppColors.primary),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              AppTextField(
                controller: _addressController,
                label: 'Location within Premises',
                hint: 'e.g. Kitchen Cabinet, 1st floor pantry',
              ),
              const SizedBox(height: 16),

              AppTextField(
                controller: _notesController,
                label: 'Technical Remarks',
                hint: 'e.g. Membrane type 80 GPD, Raw TDS 650',
                maxLines: 2,
              ),
              const SizedBox(height: 28),

              AppButton(
                text: widget.isEdit ? 'Update RO Unit' : 'Save RO Unit',
                isLoading: _isLoading,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}


import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/phone_validator.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../models/customer_model.dart';
import '../providers/customers_provider.dart';

class AddEditCustomerScreen extends ConsumerStatefulWidget {
  final String? customerId;

  const AddEditCustomerScreen({super.key, this.customerId});

  bool get isEdit => customerId != null;

  @override
  ConsumerState<AddEditCustomerScreen> createState() => _AddEditCustomerScreenState();
}

class _AddEditCustomerScreenState extends ConsumerState<AddEditCustomerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _pincodeController = TextEditingController();
  final _notesController = TextEditingController();

  bool _isLoading = false;
  String? _duplicateWarning;

  @override
  void initState() {
    super.initState();
    if (widget.isEdit) {
      _loadCustomer();
    }
  }

  Future<void> _loadCustomer() async {
    final customer = await ref.read(customersRepositoryProvider).getCustomerById(widget.customerId!);
    _nameController.text = customer.name;
    _phoneController.text = customer.phone;
    _emailController.text = customer.email ?? '';
    _addressController.text = customer.address ?? '';
    _cityController.text = customer.city ?? '';
    _pincodeController.text = customer.pincode ?? '';
    _notesController.text = customer.notes ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _pincodeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _duplicateWarning = null;
    });

    try {
      final customer = CustomerModel(
        id: widget.customerId ?? '',
        name: _nameController.text.trim(),
        phone: PhoneValidator.clean(_phoneController.text),
        email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
        address: _addressController.text.trim().isEmpty ? null : _addressController.text.trim(),
        city: _cityController.text.trim().isEmpty ? null : _cityController.text.trim(),
        pincode: _pincodeController.text.trim().isEmpty ? null : _pincodeController.text.trim(),
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      );

      final repo = ref.read(customersRepositoryProvider);
      if (widget.isEdit) {
        await repo.updateCustomer(widget.customerId!, customer);
      } else {
        final created = await repo.createCustomer(customer);
        if (created.duplicatePhoneWarning) {
          setState(() {
            _duplicateWarning = 'Note: Another customer with this phone number already exists in your business.';
          });
        }
      }

      ref.invalidate(customersListProvider);
      if (widget.isEdit) {
        ref.invalidate(customerDetailProvider(widget.customerId!));
      }

      if (_duplicateWarning == null && mounted) {
        context.pop();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving customer: $e'), backgroundColor: AppColors.error),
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
        title: Text(widget.isEdit ? 'Edit Customer' : 'Add New Customer'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_duplicateWarning != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warningBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.warningBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: AppColors.warning, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _duplicateWarning!,
                          style: const TextStyle(color: Color(0xFF92400E), fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              AppTextField(
                controller: _nameController,
                label: 'Customer Full Name *',
                hint: 'e.g. Ramesh Shah',
                prefix: const Icon(Icons.person_outline, size: 20, color: AppColors.textSecondary),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Customer name is required';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              AppTextField(
                controller: _phoneController,
                label: '10-Digit Mobile Number *',
                hint: '9876543210',
                keyboardType: TextInputType.phone,
                prefix: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                  child: const Text(
                    '+91 ',
                    style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                ),
                validator: PhoneValidator.validate,
              ),
              const SizedBox(height: 16),

              AppTextField(
                controller: _emailController,
                label: 'Email Address (Optional)',
                hint: 'customer@example.com',
                keyboardType: TextInputType.emailAddress,
                prefix: const Icon(Icons.email_outlined, size: 20, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),

              AppTextField(
                controller: _addressController,
                label: 'Service Address',
                hint: 'House/Flat No., Society, Road',
                maxLines: 2,
                prefix: const Icon(Icons.home_outlined, size: 20, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: AppTextField(
                      controller: _cityController,
                      label: 'City',
                      hint: 'Ahmedabad',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 1,
                    child: AppTextField(
                      controller: _pincodeController,
                      label: 'Pincode',
                      hint: '380001',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              AppTextField(
                controller: _notesController,
                label: 'Service / Location Notes',
                hint: 'e.g. Call before arrival, 2nd floor',
                maxLines: 2,
              ),
              const SizedBox(height: 28),

              AppButton(
                text: widget.isEdit ? 'Update Customer' : 'Save Customer',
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


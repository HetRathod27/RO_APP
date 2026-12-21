import '../../../app/localization/app_localization.dart';
import 'package:sterling_ro/features/dashboard/providers/dashboard_provider.dart';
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
  ConsumerState<AddEditCustomerScreen> createState() =>
      _AddEditCustomerScreenState();
}

class _AddEditCustomerScreenState extends ConsumerState<AddEditCustomerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _pincodeController = TextEditingController();
  String? source;
  final referrer = TextEditingController(), refNotes = TextEditingController();
  final _notesController = TextEditingController();

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.isEdit) {
      _loadCustomer();
    }
  }

  Future<void> _loadCustomer() async {
    _isLoading = true;
    try {
      final customer = await ref
          .read(customersRepositoryProvider)
          .getCustomerById(widget.customerId!);
      if (!mounted) return;
      _nameController.text = customer.name;
      _phoneController.text = customer.phone;
      _emailController.text = customer.email ?? '';
      _addressController.text = customer.address ?? '';
      _cityController.text = customer.city ?? '';
      _pincodeController.text = customer.pincode ?? '';
      source = customer.referenceSource;
      referrer.text = customer.referrerName ?? "";
      refNotes.text = customer.referenceNotes ?? "";
      _notesController.text = customer.notes ?? '';
      setState(() => _isLoading = false);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('load_failed'))));
        context.pop();
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _pincodeController.dispose();
    referrer.dispose();
    refNotes.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final customer = CustomerModel(
        id: widget.customerId ?? '',
        name: _nameController.text.trim(),
        phone: PhoneValidator.clean(_phoneController.text),
        email: _emailController.text.trim().isEmpty
            ? null
            : _emailController.text.trim(),
        address: _addressController.text.trim().isEmpty
            ? null
            : _addressController.text.trim(),
        city: _cityController.text.trim().isEmpty
            ? null
            : _cityController.text.trim(),
        pincode: _pincodeController.text.trim().isEmpty
            ? null
            : _pincodeController.text.trim(),
        referenceSource: source,
        referrerName: referrer.text.trim(),
        referenceNotes: refNotes.text.trim(),
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );

      final repo = ref.read(customersRepositoryProvider);
      if (widget.isEdit) {
        await repo.updateCustomer(widget.customerId!, customer);
      } else {
        final created = await repo.createCustomer(customer);
        if (!mounted) return;
        if (created.duplicatePhoneWarning) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 5),
              content: Text(
                created.duplicateWarningText ??
                    (Localizations.localeOf(context).languageCode == 'gu'
                        ? 'ગ્રાહક સાચવ્યો. આ નંબર બીજા ગ્રાહકનો પણ છે.'
                        : 'Saved. Another customer also uses this number.'),
              ),
            ),
          );
        }
      }
      if (!mounted) return;
      ref.invalidate(customersListProvider);
      ref.invalidate(dashboardSummaryProvider);
      if (widget.isEdit) {
        ref.invalidate(customerDetailProvider(widget.customerId!));
        ref.invalidate(dashboardSummaryProvider);
      }

      if (mounted) {
        context.pop();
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          widget.isEdit
              ? context.tr('ui_edit_customer')
              : context.tr('ui_add_new_customer'),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppTextField(
                      controller: _nameController,
                      label: context.tr('ui_customer_full_name'),
                      hint: context.tr('example_customer'),
                      prefix: const Icon(
                        Icons.person_outline,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return Localizations.localeOf(context).languageCode ==
                                  'gu'
                              ? 'ગ્રાહકનું નામ જરૂરી છે'
                              : 'Customer name is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    AppTextField(
                      controller: _phoneController,
                      label: context.tr('ui_10_digit_mobile_number'),
                      hint: '9876543210',
                      keyboardType: TextInputType.phone,
                      prefix: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 14,
                        ),
                        child: const Text(
                          '+91 ',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      validator: (v) => PhoneValidator.validate(v) == null
                          ? null
                          : context.tr(
                              v == null || v.trim().isEmpty
                                  ? 'phone_required'
                                  : 'phone_invalid',
                            ),
                    ),
                    const SizedBox(height: 16),

                    AppTextField(
                      controller: _emailController,
                      label: context.tr('ui_email_address_optional'),
                      hint: 'customer@example.com',
                      keyboardType: TextInputType.emailAddress,
                      prefix: const Icon(
                        Icons.email_outlined,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),

                    AppTextField(
                      controller: _addressController,
                      label: context.tr('ui_service_address'),
                      hint: 'House/Flat No., Society, Road',
                      maxLines: 2,
                      prefix: const Icon(
                        Icons.home_outlined,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: AppTextField(
                            controller: _cityController,
                            label: context.tr('ui_city'),
                            hint: context.tr('example_city'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 1,
                          child: AppTextField(
                            controller: _pincodeController,
                            label: context.tr('ui_pincode'),
                            hint: '380001',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    AppTextField(
                      controller: _notesController,
                      label: context.tr('ui_service_location_notes'),
                      hint: context.tr('example_note'),
                      maxLines: 2,
                    ),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: source,
                      decoration: InputDecoration(
                        labelText: context.tr('source'),
                      ),
                      items: [
                        for (final value in [
                          'Instagram',
                          'Facebook',
                          'YouTube',
                          'Google',
                          'Existing customer referral',
                          'Friend or relative',
                          'Walk-in',
                          'Advertisement',
                          'Other',
                        ])
                          DropdownMenuItem(
                            value: value,
                            child: Text(context.tr(value)),
                          ),
                      ],
                      onChanged: (v) => source = v,
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: referrer,
                      label: context.tr('referrer'),
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: refNotes,
                      label: context.tr('reference_notes'),
                    ),
                    const SizedBox(height: 28),

                    AppButton(
                      text: widget.isEdit
                          ? context.tr('ui_update_customer')
                          : context.tr('ui_save_customer'),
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

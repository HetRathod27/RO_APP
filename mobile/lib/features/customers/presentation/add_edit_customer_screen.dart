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
import 'address_form.dart';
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
  final fields = CustomerFields();
  String? source;
  CustomerModel? original;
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
      original = customer;
      fields.original = customer.toJson();
      for (final entry in customer.toJson().entries) {
        if (entry.key != 'referenceSource') {
          fields[entry.key].text = entry.value?.toString() ?? '';
        }
      }
      source = customer.referenceSource;
      setState(() => _isLoading = false);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('load_failed'))));
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/customers');
        }
      }
    }
  }

  @override
  void dispose() {
    fields.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isLoading || !fields.validate()) return;
    String? optional(String key) =>
        fields.value(key).isEmpty ? null : fields.value(key);

    setState(() {
      _isLoading = true;
    });

    try {
      final customer = CustomerModel(
        id: widget.customerId ?? '',
        name: fields.value('name'),
        phone: PhoneValidator.clean(fields.value('phone')),
        email: optional('email'),
        address: optional('address'),
        city: optional('city'),
        pincode: optional('pincode') == null
            ? null
            : PhoneValidator.asciiDigits(fields.value('pincode')),
        referenceSource: source,
        referrerName: optional('referrerName'),
        referenceNotes: optional('referenceNotes'),
        notes: optional('notes'),
      );

      final repo = ref.read(customersRepositoryProvider);
      if (widget.isEdit) {
        await repo.updateCustomer(
          widget.customerId!,
          customer,
          original: original,
        );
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
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/customers');
        }
      }
    } catch (e) {
      if (!mounted || fields.serverErrors(e)) return;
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
      body: _isLoading && widget.isEdit && original == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: AbsorbPointer(
                absorbing: _isLoading,
                child: Form(
                  key: fields.key,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FieldGroup(
                        context.inGujarati ? 'સંપર્ક વિગતો' : 'Contact details',
                      ),
                      AppTextField(
                        controller: fields['name'],
                        label: context.tr('ui_customer_full_name'),
                        hint: context.tr('example_customer'),
                        prefix: const Icon(
                          Icons.person_outline,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                        validator: (_) => fields.check(context, 'name'),
                      ),
                      const SizedBox(height: 16),

                      AppTextField(
                        controller: fields['phone'],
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
                        validator: (_) => fields.check(context, 'phone'),
                      ),
                      const SizedBox(height: 16),

                      AppTextField(
                        controller: fields['email'],
                        validator: (_) => fields.check(context, 'email'),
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

                      AddressFields(fields),
                      AppTextField(
                        controller: fields['notes'],
                        validator: (_) => fields.check(context, 'notes'),
                        label: context.tr('ui_service_location_notes'),
                        hint: context.tr('example_note'),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),
                      FieldGroup(
                        context.inGujarati
                            ? 'સંદર્ભ (વૈકલ્પિક)'
                            : 'Referral (optional)',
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
                        controller: fields['referrerName'],
                        validator: (_) => fields.check(context, 'referrerName'),
                        label: context.tr('referrer'),
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        controller: fields['referenceNotes'],
                        validator: (_) =>
                            fields.check(context, 'referenceNotes'),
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
            ),
    );
  }
}

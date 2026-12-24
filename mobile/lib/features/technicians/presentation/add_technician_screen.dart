import '../../../app/localization/app_localization.dart';
import 'package:sterling_ro/features/dashboard/providers/dashboard_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/phone_validator.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../providers/technicians_provider.dart';

class AddTechnicianScreen extends ConsumerStatefulWidget {
  const AddTechnicianScreen({super.key});

  @override
  ConsumerState<AddTechnicianScreen> createState() =>
      _AddTechnicianScreenState();
}

class _AddTechnicianScreenState extends ConsumerState<AddTechnicianScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await ref
          .read(techniciansRepositoryProvider)
          .createTechnician(
            name: _nameController.text.trim(),
            email: _emailController.text.trim(),
            password: _passwordController.text,
            phone: PhoneValidator.clean(_phoneController.text),
          );

      ref.invalidate(techniciansListProvider);
      ref.invalidate(dashboardSummaryProvider);
      if (mounted) context.pop();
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
      appBar: AppBar(title: Text(context.tr('ui_onboard_technician'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: _nameController,
                label: context.tr('ui_technician_full_name'),
                hint: context.tr('example_tech'),
                prefix: const Icon(
                  Icons.person_outline,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return context.tr('name_needed');
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              AppTextField(
                controller: _phoneController,
                label: context.tr('ui_mobile_number'),
                hint: '9876543210',
                keyboardType: TextInputType.phone,
                prefix: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 14,
                  ),
                  child: const Text(
                    '+91 ',
                    style: TextStyle(fontWeight: FontWeight.w700),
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
                label: context.tr('ui_login_email_address'),
                hint: 'tech@example.com',
                keyboardType: TextInputType.emailAddress,
                prefix: const Icon(
                  Icons.email_outlined,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return context.tr('email_needed');
                  }
                  if (!val.contains('@') || !val.contains('.')) {
                    return context.tr('valid_email');
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              AppTextField(
                controller: _passwordController,
                label: context.tr('ui_temporary_login_password'),
                hint: context.tr('temporary_password_hint'),
                keyboardType: TextInputType.visiblePassword,
                obscureText: _obscurePassword,
                suffix: IconButton(
                  tooltip: context.tr(
                    _obscurePassword ? 'show_password' : 'hide_password',
                  ),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
                prefix: const Icon(
                  Icons.lock_outline,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                validator: (val) {
                  if (val == null || val.isEmpty) {
                    return context.tr('password_needed');
                  }
                  if (val.length < 8) {
                    return context.tr('password_length');
                  }
                  return null;
                },
              ),
              const SizedBox(height: 28),

              AppButton(
                text: context.tr('ui_create_technician_account'),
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

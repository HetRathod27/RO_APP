import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../app/localization/app_localization.dart';
import '../providers/auth_provider.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _businessNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _businessNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await ref
        .read(authProvider.notifier)
        .register(
          name: _nameController.text,
          businessName: _businessNameController.text,
          email: _emailController.text,
          password: _passwordController.text,
        );

    if (success && mounted) {
      context.go('/dashboard');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(context.tr('register'))),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: AppLayout.page,
              child: Card(
                child: Padding(
                  padding: AppLayout.page,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          context.tr('register_subtitle'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          context.tr('registration_hint'),
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 24),

                        if (authState.errorMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.errorBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.errorBorder),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  color: AppColors.error,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    authState.errorMessage!.startsWith(
                                          'Session expired',
                                        )
                                        ? context.tr('session_ended')
                                        : context.tr('sign_up_problem'),
                                    style: const TextStyle(
                                      color: AppColors.error,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // Business Name
                        AppTextField(
                          controller: _businessNameController,
                          label: context.tr('business_name'),
                          hint: context.tr('example_business'),
                          prefix: const Icon(
                            Icons.business_outlined,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return context.tr('business_required');
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Owner Full Name
                        AppTextField(
                          controller: _nameController,
                          label: context.tr('owner_name'),
                          hint: context.tr('example_owner'),
                          prefix: const Icon(
                            Icons.person_outline,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return context.tr('owner_required');
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Email
                        AppTextField(
                          controller: _emailController,
                          label: context.tr('email'),
                          hint: 'rajesh@example.com',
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

                        // Password
                        AppTextField(
                          controller: _passwordController,
                          label: context.tr('password'),
                          hint: context.tr('password_hint'),
                          obscureText: _obscurePassword,
                          prefix: const Icon(
                            Icons.lock_outline,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                          suffix: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 20,
                              color: AppColors.textSecondary,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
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
                          text: context.tr('register'),
                          isLoading: authState.isLoading,
                          onPressed: _submit,
                        ),
                        const SizedBox(height: 20),

                        TextButton(
                          onPressed: () => context.pop(),
                          child: Text(
                            context.tr('already_have_account'),
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_localization.dart';
import '../../../app/localization/locale_provider.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../auth/providers/auth_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _urlController = TextEditingController();
  Map<String, String?> _userProfile = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final profile = await StorageService.getUserProfile();
    final customUrl = await StorageService.getCustomBaseUrl();
    setState(() {
      _userProfile = profile;
      _urlController.text = customUrl ?? ApiEndpoints.defaultBaseUrl;
      _isLoading = false;
    });
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _saveBaseUrl() async {
    final url = _urlController.text.trim();
    if (url.isNotEmpty) {
      ref.read(apiClientProvider).updateBaseUrl(url);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Server URL updated!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }

  Future<void> _confirmLogout() async {
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: context.tr('logout'),
      message: context.tr('logout_confirm'),
      confirmText: context.tr('logout'),
      isDestructive: true,
    );

    if (confirmed == true && mounted) {
      await ref.read(authNotifierProvider.notifier).logout();
      if (mounted) {
        context.go('/login');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    final currentLocale = ref.watch(localeProvider);

    return Scaffold(
      appBar: AppBar(title: Text(loc.translate('settings_title'))),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (ref.watch(authProvider).isOwner)
                  ListTile(
                    leading: const Icon(Icons.receipt_long_outlined),
                    title: Text(
                      currentLocale.languageCode == 'gu'
                          ? 'રસીદ અને ચુકવણી'
                          : 'Receipt and payment settings',
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const ReceiptSettings(),
                      ),
                    ),
                  ),
                // User & Business Info Card
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: AppColors.primaryLight.withOpacity(
                              0.2,
                            ),
                            child: const Icon(
                              Icons.person,
                              color: AppColors.primary,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _userProfile['name'] ?? 'User',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  _userProfile['email'] ?? '',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    _userProfile['role'] ?? 'TECHNICIAN',
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Text(
                        loc.translate('business_details'),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _userProfile['businessName'] ?? 'Business Workspace',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Language Selection Card
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        loc.translate('language'),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 12),
                      RadioListTile<String>(
                        value: 'en',
                        groupValue: currentLocale.languageCode,
                        title: Text(loc.translate('english')),
                        dense: true,
                        activeColor: AppColors.primary,
                        contentPadding: EdgeInsets.zero,
                        onChanged: (val) {
                          if (val != null) {
                            ref.read(localeProvider.notifier).setLocale(val);
                          }
                        },
                      ),
                      RadioListTile<String>(
                        value: 'gu',
                        groupValue: currentLocale.languageCode,
                        title: Text(loc.translate('gujarati')),
                        dense: true,
                        activeColor: AppColors.primary,
                        contentPadding: EdgeInsets.zero,
                        onChanged: (val) {
                          if (val != null) {
                            ref.read(localeProvider.notifier).setLocale(val);
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                if (kDebugMode)
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loc.translate('api_url'),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Emulator: http://10.0.2.2:3000/api/v1\nPhysical Phone: http://<YOUR_PC_IP>:3000/api/v1',
                          style: TextStyle(
                            color: AppColors.textTertiary,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 12),
                        AppTextField(
                          controller: _urlController,
                          label: 'Base URL',
                        ),
                        const SizedBox(height: 12),
                        AppButton(
                          text: 'Update Server URL',
                          variant: AppButtonVariant.secondary,
                          onPressed: _saveBaseUrl,
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),

                // App Version info
                Center(
                  child: Column(
                    children: [
                      Text(
                        '${loc.translate('app_title')} v1.0.0',
                        style: const TextStyle(
                          color: AppColors.textTertiary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Logout Button
                AppButton(
                  text: loc.translate('logout'),
                  variant: AppButtonVariant.destructive,
                  onPressed: _confirmLogout,
                ),
                const SizedBox(height: 32),
              ],
            ),
    );
  }
}

class ReceiptSettings extends ConsumerStatefulWidget {
  const ReceiptSettings({super.key});
  @override
  ConsumerState<ReceiptSettings> createState() => _ReceiptSettingsState();
}

class _ReceiptSettingsState extends ConsumerState<ReceiptSettings> {
  final fields = {
    for (final key in [
      'name',
      'address',
      'phones',
      'upiId',
      'payee',
      'reviewUrl',
      'signature',
      'terms',
    ])
      key: TextEditingController(),
  };
  bool saving = false;
  late Future<void> request = load();
  bool get gu => Localizations.localeOf(context).languageCode == 'gu';
  Future<void> load() async {
    final data = await ref
        .read(apiClientProvider)
        .get(ApiEndpoints.currentBusiness);
    if (!mounted) return;
    for (final e in fields.entries) {
      e.value.text =
          (e.key == 'name' ? data['name'] : data['receiptSettings']?[e.key])
              ?.toString() ??
          '';
    }
  }

  @override
  void dispose() {
    for (final field in fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    setState(() => saving = true);
    try {
      await ref
          .read(apiClientProvider)
          .patch(
            ApiEndpoints.currentBusiness,
            data: {
              for (final e in fields.entries)
                e.key: e.value.text.trim().isEmpty ? null : e.value.text.trim(),
            },
          );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              gu
                  ? 'વિગતો તપાસો અને ફરી પ્રયાસ કરો'
                  : 'Check your details and try again',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = gu
        ? [
            'વ્યવસાય',
            'સરનામું',
            'ફોન',
            'UPI ID',
            'ચુકવણી મેળવનાર',
            'Google સમીક્ષા લિંક',
            'અધિકૃત સહી',
            'શરતો',
          ]
        : [
            'Business name',
            'Address',
            'Phone numbers',
            'UPI ID',
            'UPI payee',
            'Google review link',
            'Authorized signatory',
            'Terms',
          ];
    return Scaffold(
      appBar: AppBar(title: Text(gu ? 'રસીદ' : 'Receipt settings')),
      body: FutureBuilder<void>(
        future: request,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => setState(() {
                  request = load();
                }),
                child: Text(context.tr('ui_retry')),
              ),
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                gu
                    ? 'QR માટે UPI ID અને નામ અથવા સમીક્ષા લિંક ઉમેરો.'
                    : 'Add a UPI ID and payee or a review link to print the corresponding QR.',
              ),
              for (final e in fields.entries.indexed)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: TextField(
                    controller: e.$2.value,
                    maxLines: ['terms', 'address'].contains(e.$2.key) ? 3 : 1,
                    decoration: InputDecoration(labelText: labels[e.$1]),
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: saving ? null : save,
                child: Text(gu ? 'સાચવો' : 'Save'),
              ),
            ],
          );
        },
      ),
    );
  }
}

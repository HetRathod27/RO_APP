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
    if (!mounted) return;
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
          SnackBar(
            content: Text(context.tr('address_updated')),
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
    final owner = ref.watch(authProvider.select((s) => s.isOwner));
    final business = ref.watch(
      authProvider.select((s) => s.user?.businessName),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          loc.translate(owner ? 'business_settings' : 'settings_title'),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (owner) ...[
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: ListTile(
                      leading: const Icon(Icons.receipt_long_outlined),
                      trailing: const Icon(Icons.chevron_right),
                      title: Text(context.tr('receipt_settings')),
                      subtitle: Text(
                        context.inGujarati
                            ? 'સરનામું, ફોન, UPI, સમીક્ષા અને શરતો'
                            : 'Address, phones, UPI, review link and terms',
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const ReceiptSettings(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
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
                                  _userProfile['name'] ??
                                      context.tr('user_label'),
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
                                    context.tr(
                                      _userProfile['role'] == 'OWNER'
                                          ? 'role_owner'
                                          : 'role_tech',
                                    ),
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
                        business ??
                            _userProfile['businessName'] ??
                            context.tr('workspace'),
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
                        AppTextField(
                          controller: _urlController,
                          label: context.tr('server_address'),
                        ),
                        const SizedBox(height: 12),
                        AppButton(
                          text: context.tr('server_update'),
                          variant: AppButtonVariant.secondary,
                          onPressed: _saveBaseUrl,
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),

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
  final form = GlobalKey<FormState>();
  final original = <String, String>{};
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
      original[e.key] = e.value.text.trim();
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
    if (saving) return;
    final invalid = form.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      Scrollable.ensureVisible(invalid.first.context, alignment: .35);
      return;
    }
    final changes = <String, String?>{};
    for (final entry in fields.entries) {
      final value = entry.value.text.trim();
      if (value != original[entry.key]) {
        changes[entry.key] = value.isEmpty ? null : value;
      }
    }
    if (changes.isEmpty) {
      Navigator.pop(context);
      return;
    }
    setState(() => saving = true);
    try {
      final result = await ref
          .read(apiClientProvider)
          .patch(ApiEndpoints.currentBusiness, data: changes);
      if (!mounted) return;
      await ref
          .read(authProvider.notifier)
          .updateBusinessName(result['id'], result['name']);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(gu ? 'રસીદની વિગતો સાચવી' : 'Receipt settings saved'),
        ),
      );
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.tr('save_failed'))));
    }
  }

  String? validate(String key, String value) {
    if (key == 'name' && value.isEmpty) {
      return gu ? 'વ્યવસાયનું નામ લખો' : 'Enter a business name';
    }
    if (value.isEmpty || value == original[key]) return null;
    final max = switch (key) {
      'address' => 350,
      'terms' => 900,
      'reviewUrl' => 500,
      'payee' || 'phones' || 'signature' => 90,
      _ => null,
    };
    if (max != null && value.runes.length > max) {
      return gu ? 'વધુમાં વધુ $max અક્ષર' : 'Use at most $max characters';
    }
    if (key == 'upiId' &&
        !RegExp(
          r'^[a-zA-Z0-9._-]{2,128}@[a-zA-Z0-9.-]{2,64}$',
        ).hasMatch(value)) {
      return gu ? 'માન્ય UPI ID લખો' : 'Enter a valid UPI ID';
    }
    if (key == 'reviewUrl' &&
        !RegExp(
          r'^https://(?:www\.)?(?:google\.com|g\.page|maps\.app\.goo\.gl|search\.google\.com|maps\.google\.com)/[^\s]+$',
          caseSensitive: false,
        ).hasMatch(value)) {
      return gu
          ? 'Google સમીક્ષાની માન્ય લિંક લખો'
          : 'Enter a valid Google review link';
    }
    return null;
  }

  Widget field(
    String key,
    String label, {
    int lines = 1,
    TextInputType? keyboard,
  }) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: TextFormField(
      controller: fields[key],
      minLines: lines,
      maxLines: lines == 1 ? 1 : null,
      keyboardType:
          keyboard ??
          (lines > 1 ? TextInputType.multiline : TextInputType.text),
      textInputAction: lines > 1
          ? TextInputAction.newline
          : TextInputAction.next,
      autocorrect: key != 'upiId' && key != 'reviewUrl',
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        alignLabelWithHint: true,
        errorMaxLines: 3,
      ),
      validator: (v) => validate(key, v?.trim() ?? ''),
    ),
  );

  Widget section(String title, [String? hint]) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleMedium),
      if (hint != null)
        Text(hint, style: Theme.of(context).textTheme.bodyMedium),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(gu ? 'રસીદ અને ચુકવણી' : 'Receipt & Payment')),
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
          return SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: AbsorbPointer(
                          absorbing: saving,
                          child: Form(
                            key: form,
                            autovalidateMode:
                                AutovalidateMode.onUserInteraction,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                section(
                                  gu ? 'રસીદ પરની વિગતો' : 'Receipt header',
                                ),
                                field(
                                  'name',
                                  gu ? 'વ્યવસાયનું નામ *' : 'Business name *',
                                ),
                                field(
                                  'address',
                                  gu
                                      ? 'વ્યવસાયનું સરનામું'
                                      : 'Business address',
                                  lines: 2,
                                ),
                                field(
                                  'phones',
                                  gu ? 'ફોન નંબર' : 'Phone numbers',
                                  keyboard: TextInputType.phone,
                                ),
                                const SizedBox(height: 24),
                                section(
                                  gu
                                      ? 'ચુકવણી અને સમીક્ષા'
                                      : 'Payment and reviews',
                                  gu
                                      ? 'ચુકવણીના QR માટે UPI ID અને નામ લખો. સમીક્ષાના QR માટે લિંક ઉમેરો.'
                                      : 'Enter both UPI fields for the payment QR. Add a review link for the review QR.',
                                ),
                                field(
                                  'upiId',
                                  'UPI ID',
                                  keyboard: TextInputType.emailAddress,
                                ),
                                field(
                                  'payee',
                                  gu
                                      ? 'ચુકવણી મેળવનારનું નામ'
                                      : 'UPI payee name',
                                ),
                                field(
                                  'reviewUrl',
                                  gu
                                      ? 'Google સમીક્ષા લિંક'
                                      : 'Google review link',
                                  keyboard: TextInputType.url,
                                ),
                                const SizedBox(height: 24),
                                section(gu ? 'રસીદના અંતે' : 'Receipt footer'),
                                field(
                                  'signature',
                                  gu ? 'અધિકૃત સહી' : 'Authorized signatory',
                                ),
                                field(
                                  'terms',
                                  gu
                                      ? 'નિયમો અને શરતો'
                                      : 'Terms and conditions',
                                  lines: 3,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: AppButton(
                        text: context.tr('save'),
                        icon: Icons.save_outlined,
                        isLoading: saving,
                        onPressed: save,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

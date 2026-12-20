import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../reports/field_reports.dart';
import '../../auth/providers/auth_provider.dart';
import '../../amc/providers/amc_provider.dart';
import '../../billing/providers/billing_provider.dart';
import '../../ro_units/models/ro_unit_model.dart';
import '../../ro_units/presentation/product_photos.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../app/localization/app_localization.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/phone_validator.dart';
import 'package:sterling_ro/features/dashboard/providers/dashboard_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../providers/customers_provider.dart';
import '../../ro_units/providers/ro_units_provider.dart';

class CustomerDetailScreen extends ConsumerWidget {
  final String customerId;

  const CustomerDetailScreen({super.key, required this.customerId});

  Future<void> _makeCall(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^\d+]'), '');
    final uri = Uri(scheme: 'tel', path: cleanPhone);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    }
  }

  Future<void> _changeArchive(
    BuildContext context,
    WidgetRef ref,
    bool restore,
  ) async {
    final gu = Localizations.localeOf(context).languageCode == 'gu';
    if (!restore) {
      final confirmed = await ConfirmationDialog.show(
        context: context,
        title: gu ? 'ગ્રાહક આર્કાઇવ કરો' : 'Archive customer',
        message: gu
            ? 'ગ્રાહકને યાદીમાંથી દૂર કરશો? તમામ રેકોર્ડ સચવાશે.'
            : 'Remove this customer from the active list? All records and service history will be kept.',
        confirmText: gu ? 'આર્કાઇવ કરો' : 'Archive',
        isDestructive: true,
      );
      if (!confirmed || !context.mounted) return;
    }
    try {
      final repository = ref.read(customersRepositoryProvider);
      if (restore) {
        await repository.restoreCustomer(customerId);
      } else {
        await repository.archiveCustomer(customerId);
      }
      if (!context.mounted) return;
      ref.invalidate(customersListProvider);
      ref.invalidate(dashboardSummaryProvider);
      ref.invalidate(customerDetailProvider(customerId));
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/customers');
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              gu ? 'ફેરફાર સાચવી શકાયો નથી' : 'Could not update the customer',
            ),
          ),
        );
      }
    }
  }

  Future<void> _addSite(BuildContext context, WidgetRef ref) async {
    final gu = Localizations.localeOf(context).languageCode == 'gu';
    final values = <String, String>{};
    final form = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(gu ? 'સરનામું ઉમેરો' : 'Add address'),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final e in {
                  'label': gu
                      ? 'ઘર, દુકાન, ઓફિસ'
                      : 'Label (home, shop, office)',
                  'lines': gu ? 'સરનામું' : 'Street address',
                  'area': gu ? 'વિસ્તાર' : 'Area',
                  'city': gu ? 'શહેર' : 'City',
                  'pincode': gu ? 'પિન કોડ' : 'PIN code',
                }.entries)
                  TextFormField(
                    decoration: InputDecoration(labelText: e.value),
                    onChanged: (v) => values[e.key] = v.trim(),
                    validator: (v) {
                      if (e.key == 'lines' && (v ?? '').trim().isEmpty) {
                        return e.value;
                      }
                      if (e.key == 'pincode' &&
                          (v ?? '').isNotEmpty &&
                          !RegExp(r'^\d{6}$').hasMatch(v!)) {
                        return e.value;
                      }
                      return null;
                    },
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: Text(gu ? 'સાચવો' : 'Save'),
          ),
        ],
      ),
    );
    if (!context.mounted || ok != true) return;
    try {
      values.removeWhere((k, v) => v.isEmpty);
      await ref
          .read(apiClientProvider)
          .post('/customers/$customerId/addresses', data: values);
      if (context.mounted) ref.invalidate(customerDetailProvider(customerId));
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('ui_retry'))));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gu = Localizations.localeOf(context).languageCode == 'gu';
    final isOwner = ref.watch(authProvider).isOwner;
    final customerAsync = ref.watch(customerDetailProvider(customerId));
    final archived = customerAsync.value?.isArchived;
    final unitsAsync = ref.watch(roUnitsByCustomerProvider(customerId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(context.tr('ui_customer_details')),
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/customers');
            }
          },
        ),
        actions: [
          if (isOwner)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push('/customers/$customerId/edit'),
            ),
          if (isOwner && archived != null)
            IconButton(
              tooltip: archived
                  ? (gu ? 'ગ્રાહક પુનઃસ્થાપિત કરો' : 'Restore customer')
                  : (gu ? 'ગ્રાહક આર્કાઇવ કરો' : 'Archive customer'),
              icon: Icon(
                archived ? Icons.unarchive_outlined : Icons.archive_outlined,
                color: archived ? AppColors.primary : AppColors.error,
              ),
              onPressed: () => _changeArchive(context, ref, archived),
            ),
        ],
      ),
      body: customerAsync.when(
        loading: () =>
            const LoadingIndicator(message: 'Loading customer profile...'),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 48,
                  color: AppColors.error,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Failed to load customer profile',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  err.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    ref.invalidate(customerDetailProvider(customerId));
                    ref.invalidate(roUnitsByCustomerProvider(customerId));
                    ref.invalidate(dashboardSummaryProvider);
                  },
                  child: Text(context.tr('ui_retry')),
                ),
              ],
            ),
          ),
        ),
        data: (customer) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile Header Card
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                customer.name.isNotEmpty
                                    ? customer.name[0].toUpperCase()
                                    : 'C',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  customer.name,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.phone_rounded,
                                      size: 15,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '+91 ${customer.phone}',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Call',
                            icon: const Icon(
                              Icons.call,
                              color: AppColors.primary,
                            ),
                            onPressed: () => _makeCall(customer.phone),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Builder(
                        builder: (context) {
                          Map? locatedSite;
                          for (final s in customer.sites) {
                            if (s['latitude'] != null &&
                                s['longitude'] != null) {
                              locatedSite = s;
                              break;
                            }
                          }
                          final cleanPhone = PhoneValidator.clean(
                            customer.phone,
                          );
                          final daysSince = customer.lastServiceDate != null
                              ? DateTime.now()
                                    .difference(customer.lastServiceDate!)
                                    .inDays
                              : null;
                          final lastLabel = daysSince == null
                              ? (gu
                                    ? 'હજુ કોઈ સેવા નથી'
                                    : 'No service recorded')
                              : daysSince == 0
                              ? (gu
                                    ? 'છેલ્લી સેવા: આજે'
                                    : 'Last service: Today')
                              : (gu
                                    ? 'છેલ્લી સેવા: $daysSince દિવસ પહેલાં'
                                    : 'Last service: $daysSince days ago');
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lastLabel,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              if (isOwner) ...[
                                const SizedBox(height: 4),
                                Text(
                                  '${gu ? "બાકી" : "Outstanding"}: ${CurrencyFormatter.formatPaise(customer.outstandingPaise)}  ·  ${gu ? "સક્રિય AMC" : "Active AMC"}: ${customer.activeAmcCount}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: customer.outstandingPaise > 0
                                        ? AppColors.warning
                                        : AppColors.success,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  ActionChip(
                                    avatar: const Icon(
                                      Icons.call_outlined,
                                      size: 16,
                                    ),
                                    label: Text(context.tr('ui_call')),
                                    onPressed: () => _makeCall(customer.phone),
                                  ),
                                  ActionChip(
                                    avatar: const Icon(
                                      Icons.chat_outlined,
                                      size: 16,
                                    ),
                                    label: const Text('WhatsApp'),
                                    onPressed: () => external(
                                      context,
                                      'https://wa.me/91$cleanPhone',
                                    ),
                                  ),
                                  ActionChip(
                                    avatar: const Icon(
                                      Icons.map_outlined,
                                      size: 16,
                                    ),
                                    label: Text(
                                      gu ? 'સ્થાન જુઓ' : 'Show location',
                                    ),
                                    onPressed: locatedSite != null
                                        ? () => external(
                                            context,
                                            'https://www.google.com/maps/search/?api=1&query=${locatedSite!['latitude']},${locatedSite['longitude']}',
                                          )
                                        : () => ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    gu
                                                        ? 'પહેલાં સરનામા પર GPS સાચવો'
                                                        : 'Save GPS on an address first.',
                                                  ),
                                                ),
                                              ),
                                  ),
                                  if (isOwner)
                                    ActionChip(
                                      avatar: const Icon(
                                        Icons.receipt_long_outlined,
                                        size: 16,
                                      ),
                                      label: Text(
                                        gu ? 'બિલ બનાવો' : 'Create bill',
                                      ),
                                      onPressed: () => context.push(
                                        '/invoices/create?customerId=$customerId',
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                      if (customer.address != null ||
                          customer.city != null ||
                          customer.pincode != null) ...[
                        const Divider(height: 24),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                [
                                  customer.address,
                                  customer.city,
                                  customer.pincode,
                                ].whereType<String>().join(', '),
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                if (isOwner &&
                    ((customer.address ?? '').trim().isEmpty ||
                        !customer.sites.any((s) => s['latitude'] != null)))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.edit_note_outlined,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              gu
                                  ? 'બાકી વિગતો (સરનામું અથવા GPS) પૂર્ણ કરો'
                                  : 'Complete missing details (address or GPS)',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                          TextButton(
                            onPressed: () =>
                                context.push('/customers/$customerId/edit'),
                            child: Text(gu ? 'પૂર્ણ કરો' : 'Complete'),
                          ),
                        ],
                      ),
                    ),
                  ),

                if (isOwner && customer.referenceSource != null)
                  ListTile(
                    title: Text(context.tr(customer.referenceSource!)),
                    subtitle: Text(
                      [
                        customer.referrerName,
                        customer.referenceNotes,
                      ].whereType<String>().join(' · '),
                    ),
                  ),
                if (isOwner)
                  ListTile(
                    leading: const Icon(Icons.add_location_alt_outlined),
                    title: Text(
                      Localizations.localeOf(context).languageCode == 'gu'
                          ? 'સરનામું ઉમેરો'
                          : 'Add address',
                    ),
                    onTap: () => _addSite(context, ref),
                  ),
                for (final a in customer.sites)
                  ListTile(
                    title: Text(
                      (a['label'] ??
                              a['lines'] ??
                              a['city'] ??
                              context.tr('customers_title'))
                          .toString(),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if ([a['lines'], a['area'], a['city'], a['pincode']]
                            .whereType<String>()
                            .where((x) => x.isNotEmpty)
                            .isNotEmpty)
                          Text(
                            [a['lines'], a['area'], a['city'], a['pincode']]
                                .whereType<String>()
                                .where((x) => x.isNotEmpty)
                                .join(', '),
                          ),
                        Text(
                          a['latitude'] != null && a['longitude'] != null
                              ? 'GPS: ${(a['latitude'] as num).toStringAsFixed(4)}, ${(a['longitude'] as num).toStringAsFixed(4)}${a['accuracyMeters'] != null ? ' (± ${(a['accuracyMeters'] as num).round()} m)' : ''}'
                              : (gu ? 'GPS સાચવેલ નથી' : 'No GPS saved'),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Wrap(
                          children: [
                            IconButton(
                              tooltip: gu ? 'GPS સાચવો' : 'Save GPS location',
                              icon: const Icon(Icons.my_location),
                              onPressed: () async {
                                final saved = await captureAddressGps(
                                  context,
                                  ref,
                                  customerId: customerId,
                                  addressId: a['id'].toString(),
                                );
                                if (saved && context.mounted) {
                                  ref.invalidate(
                                    customerDetailProvider(customerId),
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        gu
                                            ? 'સ્થાન સાચવ્યું'
                                            : 'Location saved',
                                      ),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                }
                              },
                            ),
                            if (a['latitude'] != null) ...[
                              IconButton(
                                tooltip: gu ? 'સ્થાન જુઓ' : 'Show location',
                                icon: const Icon(Icons.map_outlined),
                                onPressed: () => external(
                                  context,
                                  "https://www.google.com/maps/search/?api=1&query=${a['latitude']},${a['longitude']}",
                                ),
                              ),
                              IconButton(
                                tooltip: gu ? 'દિશાઓ' : 'Directions',
                                icon: const Icon(Icons.directions_outlined),
                                onPressed: () => external(
                                  context,
                                  "https://www.google.com/maps/dir/?api=1&destination=${a['latitude']},${a['longitude']}",
                                ),
                              ),
                              if (isOwner)
                                IconButton(
                                  tooltip: gu
                                      ? 'નજીકના ગ્રાહકો'
                                      : 'Nearby customers',
                                  icon: const Icon(Icons.near_me_outlined),
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          FieldReport(nearby: true, site: a),
                                    ),
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                if (customer.notes != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(customer.notes!),
                  ),
                if (customer.email != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(customer.email!),
                  ),
                if (isOwner) ...[
                  // Fast Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          text: gu ? 'સેવા ગોઠવો' : 'Schedule job',
                          icon: Icons.calendar_today_rounded,
                          onPressed: () => context.push(
                            '/jobs/create?customerId=$customerId',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AppButton(
                          text: gu ? 'યાદી' : 'Reminder',
                          icon: Icons.notifications_outlined,
                          variant: AppButtonVariant.secondary,
                          onPressed: () => context.push(
                            '/reminders/new?customerId=$customerId',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.receipt_long_outlined),
                    title: Text(
                      gu
                          ? 'સેવા કરાર અને બાકી રકમ'
                          : 'AMC and outstanding payments',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      final records = (
                        ref
                            .read(amcRepositoryProvider)
                            .getContracts(customerId: customerId),
                        ref
                            .read(billingRepositoryProvider)
                            .getInvoices(customerId: customerId),
                      ).wait;
                      showModalBottomSheet<void>(
                        context: context,
                        showDragHandle: true,
                        builder: (sheet) => SafeArea(
                          child: FutureBuilder(
                            future: records,
                            builder: (ctx, snapshot) {
                              if (snapshot.hasError) {
                                return ListTile(
                                  title: Text(
                                    gu
                                        ? 'ફરી પ્રયાસ કરો'
                                        : 'Could not load records. Try again.',
                                  ),
                                );
                              }
                              if (!snapshot.hasData) {
                                return const Center(
                                  child: CircularProgressIndicator(),
                                );
                              }
                              final (contracts, invoices) = snapshot.data!;
                              final due = invoices.where(
                                (invoice) => invoice.balancePaise > 0,
                              );
                              return ListView(
                                shrinkWrap: true,
                                children: [
                                  ListTile(
                                    title: Text(
                                      gu ? 'બાકી રકમ' : 'Outstanding',
                                    ),
                                    trailing: Text(
                                      CurrencyFormatter.formatPaise(
                                        due.fold<int>(
                                          0,
                                          (total, i) => total + i.balancePaise,
                                        ),
                                      ),
                                    ),
                                  ),
                                  for (final invoice in due)
                                    ListTile(
                                      title: Text(invoice.invoiceNumber),
                                      trailing: Text(
                                        CurrencyFormatter.formatPaise(
                                          invoice.balancePaise,
                                        ),
                                      ),
                                      onTap: () {
                                        Navigator.pop(sheet);
                                        context.push('/invoices/${invoice.id}');
                                      },
                                    ),
                                  const Divider(),
                                  if (contracts.isEmpty)
                                    ListTile(
                                      title: Text(
                                        gu ? 'કોઈ કરાર નથી' : 'No contracts',
                                      ),
                                    ),
                                  for (final a in contracts)
                                    ListTile(
                                      title: Text(
                                        'AMC · ${DateFormatter.formatDate(a.endDate)}',
                                      ),
                                      subtitle: Text(
                                        '${a.remainingVisits} ${gu ? "મુલાકાત બાકી" : "visits remaining"}',
                                      ),
                                      onTap: () {
                                        Navigator.pop(sheet);
                                        context.push('/amc/${a.id}');
                                      },
                                    ),
                                ],
                              );
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ],
                if (customer.history.isNotEmpty)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(
                      Localizations.localeOf(context).languageCode == 'gu'
                          ? 'છેલ્લી સેવાઓ'
                          : 'Recent services',
                    ),
                    children: [
                      for (final visit in customer.history)
                        ListTile(
                          title: Text(visit.description),
                          subtitle: Text(
                            DateFormatter.formatDateTime(visit.scheduledAt),
                          ),
                          trailing: Icon(
                            visit.isCompleted
                                ? Icons.check_circle_outline
                                : Icons.chevron_right,
                          ),
                          onTap: () => context.push('/jobs/${visit.id}'),
                        ),
                    ],
                  ),
                // Installed RO Units section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      context.tr('ui_ro_units'),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (isOwner)
                      TextButton(
                        onPressed: () => context.push(
                          '/ro-units/create?customerId=$customerId',
                        ),
                        child: Text(context.tr('ui_add_unit')),
                      ),
                  ],
                ),
                const SizedBox(height: 8),

                unitsAsync.when(
                  loading: () => const LoadingIndicator(),
                  error: (e, _) => Text('Could not load units: $e'),
                  data: (units) {
                    if (units.isEmpty) {
                      return AppCard(
                        padding: const EdgeInsets.all(20),
                        child: Center(
                          child: Column(
                            children: const [
                              Icon(
                                Icons.water_drop_outlined,
                                size: 36,
                                color: AppColors.textMuted,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'No RO Units registered for this customer yet.',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final activeUnits = units
                        .where((u) => u.status == 'ACTIVE')
                        .toList();
                    final previousUnits = units
                        .where((u) => u.status != 'ACTIVE')
                        .toList();

                    Future<void> openProductPhotos(String unitId) async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => ProductPhotos(product: unitId),
                        ),
                      );
                      if (context.mounted) {
                        ref.invalidate(roUnitsByCustomerProvider(customerId));
                        ref.invalidate(customerDetailProvider(customerId));
                      }
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (activeUnits.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              gu
                                  ? 'હાલમાં કોઈ સક્રિય મશીન નથી.'
                                  : 'No active products registered.',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: activeUnits.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) => _ProductTile(
                            unit: activeUnits[index],
                            gu: gu,
                            onTap: () => context.push(
                              '/ro-units/${activeUnits[index].id}',
                            ),
                            onPhotos: () =>
                                openProductPhotos(activeUnits[index].id),
                          ),
                        ),
                        if (previousUnits.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            title: Text(
                              gu
                                  ? 'જૂનાં મશીનો (${previousUnits.length})'
                                  : 'Previous machines (${previousUnits.length})',
                            ),
                            children: [
                              for (final prev in previousUnits)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: _ProductTile(
                                    unit: prev,
                                    gu: gu,
                                    onTap: () =>
                                        context.push('/ro-units/${prev.id}'),
                                    onPhotos: () => openProductPhotos(prev.id),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ProductTile extends ConsumerStatefulWidget {
  final ROUnitModel unit;
  final bool gu;
  final VoidCallback onTap;
  final VoidCallback onPhotos;

  const _ProductTile({
    required this.unit,
    required this.gu,
    required this.onTap,
    required this.onPhotos,
  });

  @override
  ConsumerState<_ProductTile> createState() => _ProductTileState();
}

class _ProductTileState extends ConsumerState<_ProductTile> {
  Future<Response<Uint8List>>? _thumb;

  @override
  void initState() {
    super.initState();
    _initThumb();
  }

  @override
  void didUpdateWidget(_ProductTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.unit.id != widget.unit.id ||
        oldWidget.unit.primaryPhotoId != widget.unit.primaryPhotoId) {
      _initThumb();
    }
  }

  void _initThumb() {
    final photoId = widget.unit.primaryPhotoId;
    if (photoId == null) {
      _thumb = null;
      return;
    }
    _thumb = ref
        .read(apiClientProvider)
        .dio
        .get<Uint8List>(
          '/products/${widget.unit.id}/photos/$photoId/thumb',
          options: Options(responseType: ResponseType.bytes),
        );
  }

  @override
  Widget build(BuildContext context) {
    final unit = widget.unit;
    return AppCard(
      onTap: widget.onTap,
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 44,
              height: 44,
              child: _thumb != null
                  ? FutureBuilder<Response<Uint8List>>(
                      future: _thumb,
                      builder: (context, snapshot) => snapshot.hasData
                          ? Image.memory(
                              snapshot.data!.data!,
                              fit: BoxFit.cover,
                              cacheWidth: 132,
                            )
                          : ColoredBox(
                              color: AppColors.secondary.withOpacity(0.1),
                              child: const Icon(
                                Icons.water_drop_rounded,
                                color: AppColors.secondary,
                                size: 20,
                              ),
                            ),
                    )
                  : ColoredBox(
                      color: AppColors.secondary.withOpacity(0.1),
                      child: const Icon(
                        Icons.water_drop_rounded,
                        color: AppColors.secondary,
                        size: 20,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  unit.displayName.trim(),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                if (unit.siteAddress != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    unit.siteAddress!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 2),
                Text(
                  [
                    if (unit.serialNumber != null) 'S/N: ${unit.serialNumber}',
                    if (unit.installationDate != null)
                      DateFormatter.formatDate(unit.installationDate),
                    if (unit.status != 'ACTIVE')
                      unit.status == 'REPLACED'
                          ? (widget.gu ? 'બદલાયેલ' : 'Replaced')
                          : (widget.gu ? 'નિષ્ક્રિય' : 'Inactive'),
                  ].join(' · '),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: widget.gu ? 'ફોટા' : 'Photos',
            icon: const Icon(Icons.photo_camera_outlined, size: 20),
            onPressed: widget.onPhotos,
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        ],
      ),
    );
  }
}

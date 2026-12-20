import '../../reports/field_reports.dart';
import '../../auth/providers/auth_provider.dart';
import '../../amc/providers/amc_provider.dart';
import '../../billing/providers/billing_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../app/localization/app_localization.dart';
import '../../../core/utils/date_formatter.dart';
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
                    subtitle: Wrap(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.my_location),
                          onPressed: () async {
                            try {
                              final api = ref.read(apiClientProvider);
                              final pos = await locate();
                              if (!context.mounted) return;
                              final gu =
                                  Localizations.localeOf(
                                    context,
                                  ).languageCode ==
                                  'gu';
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: Text(
                                    gu
                                        ? 'સ્થાન સાચવવું?'
                                        : 'Save this location?',
                                  ),
                                  content: Text('± ${pos.accuracy.round()} m'),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(ctx, false),
                                      child: Text(
                                        MaterialLocalizations.of(
                                          ctx,
                                        ).cancelButtonLabel,
                                      ),
                                    ),
                                    FilledButton(
                                      onPressed: () => Navigator.pop(ctx, true),
                                      child: Text(gu ? 'સાચવો' : 'Save'),
                                    ),
                                  ],
                                ),
                              );
                              if (ok != true || !context.mounted) return;
                              await api.patch(
                                "/customers/$customerId/addresses/${a['id']}/location",
                                data: {
                                  'latitude': pos.latitude,
                                  'longitude': pos.longitude,
                                  'accuracyMeters': pos.accuracy,
                                },
                              );
                              if (context.mounted) {
                                ref.invalidate(
                                  customerDetailProvider(customerId),
                                );
                              }
                            } catch (_) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(context.tr('ui_retry')),
                                  ),
                                );
                              }
                            }
                          },
                        ),
                        if (a['latitude'] != null) ...[
                          IconButton(
                            icon: const Icon(Icons.map_outlined),
                            onPressed: () => external(
                              context,
                              "https://www.google.com/maps/search/?api=1&query=${a['latitude']},${a['longitude']}",
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.directions_outlined),
                            onPressed: () => external(
                              context,
                              "https://www.google.com/maps/dir/?api=1&destination=${a['latitude']},${a['longitude']}",
                            ),
                          ),
                          if (isOwner)
                            IconButton(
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

                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: units.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final unit = units[index];
                        return AppCard(
                          onTap: () => context.push('/ro-units/${unit.id}'),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.secondary.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.water_drop_rounded,
                                  color: AppColors.secondary,
                                  size: 20,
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
                                    const SizedBox(height: 2),
                                    Text(
                                      unit.serialNumber != null
                                          ? 'S/N: ${unit.serialNumber}'
                                          : 'No serial number recorded',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        );
                      },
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

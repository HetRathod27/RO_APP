import '../../amc/providers/amc_provider.dart';
import '../../billing/providers/billing_provider.dart';
import '../../reminders/providers/reminders_provider.dart';
import '../../reports/field_reports.dart';
import 'backup_screen.dart';
import 'catalogue_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_localization.dart';
import '../../../core/constants/app_colors.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../core/widgets/app_card.dart';

class MoreMenuScreen extends ConsumerStatefulWidget {
  const MoreMenuScreen({super.key});

  @override
  ConsumerState<MoreMenuScreen> createState() => _MoreMenuScreenState();
}

class _MoreMenuScreenState extends ConsumerState<MoreMenuScreen> {
  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    final isOwner = ref.watch(authProvider.select((s) => s.isOwner));
    final gu = Localizations.localeOf(context).languageCode == 'gu';

    return Scaffold(
      appBar: AppBar(title: Text(loc.translate('nav_more'))),
      body: ListView(
        key: const PageStorageKey('more-menu-scroll'),
        padding: const EdgeInsets.all(16),
        children: [
          if (isOwner) ...[
            for (final models in [true, false])
              ListTile(
                leading: Icon(
                  models ? Icons.water_drop_outlined : Icons.checklist,
                ),
                title: Text(
                  models
                      ? (gu ? 'આરઓ મોડલ' : 'RO models')
                      : (gu ? 'સર્વિસ કાર્યો' : 'Service activities'),
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => CatalogueScreen(models: models),
                  ),
                ),
              ),
            ListTile(
              leading: const Icon(Icons.backup_outlined),
              title: Text(
                gu ? 'બેકઅપ અને પુનઃપ્રાપ્તિ' : 'Backup and recovery',
              ),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const BackupScreen()),
              ),
            ),
            for (final nearby in [true, false])
              ListTile(
                leading: Icon(
                  nearby ? Icons.near_me_outlined : Icons.bar_chart,
                ),
                title: Text(
                  nearby
                      ? (gu ? 'નજીકના ગ્રાહકો' : 'Nearby customers')
                      : (gu ? 'અહેવાલ' : 'Reports'),
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => FieldReport(nearby: nearby),
                  ),
                ),
              ),
            // AMC Contracts
            _MenuTile(
              icon: Icons.assignment_outlined,
              iconColor: AppColors.primary,
              title: loc.translate('amc_title'),
              subtitle: 'Annual maintenance contracts & visit counts',
              onTap: () {
                ref.read(amcFilterProvider.notifier).setFilter(null);
                context.push('/amc');
              },
            ),
            const SizedBox(height: 12),

            // Invoices & Billing
            _MenuTile(
              icon: Icons.receipt_long_outlined,
              iconColor: AppColors.secondary,
              title: loc.translate('billing_title'),
              subtitle: 'Service receipts, payments & PDF downloads',
              onTap: () {
                ref.read(invoiceFilterProvider.notifier).setFilter(null);
                context.go('/invoices');
              },
            ),
            const SizedBox(height: 12),

            // Reminders
            _MenuTile(
              icon: Icons.notifications_active_outlined,
              iconColor: AppColors.warning,
              title: loc.translate('reminders_title'),
              subtitle: 'Follow-ups, filter alerts & due dates',
              onTap: () {
                ref.read(reminderFilterStatusProvider.notifier).setStatus(null);
                context.push('/reminders');
              },
            ),
            const SizedBox(height: 12),

            // Technicians (Owner/Admin only)
            if (isOwner) ...[
              _MenuTile(
                icon: Icons.engineering_outlined,
                iconColor: AppColors.textPrimary,
                title: 'Technicians Team',
                subtitle: 'Manage field engineers, contact & access',
                onTap: () => context.push('/technicians'),
              ),
              const SizedBox(height: 12),
            ],

            // Calendar View for Jobs
            _MenuTile(
              icon: Icons.calendar_month_outlined,
              iconColor: AppColors.primaryLight,
              title: 'Schedule Calendar',
              subtitle: 'Day and week dispatch schedule',
              onTap: () => context.push('/jobs/calendar'),
            ),
            const SizedBox(height: 12),
          ], // Settings
          _MenuTile(
            icon: Icons.settings_outlined,
            iconColor: AppColors.textSecondary,
            title: loc.translate('settings_title'),
            subtitle: 'Language (English/Gujarati), Server URL, Profile',
            onTap: () => context.push('/settings'),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textTertiary),
        ],
      ),
    );
  }
}

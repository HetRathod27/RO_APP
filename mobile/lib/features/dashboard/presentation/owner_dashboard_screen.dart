import '../../shell/presentation/backup_screen.dart';
import '../../reports/field_reports.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../app/localization/app_localization.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';

class OwnerDashboardScreen extends ConsumerWidget {
  const OwnerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final gu = Localizations.localeOf(context).languageCode == 'gu';
    final user = authState.user;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              user?.businessName ?? 'Sterling Water Solutions',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              user?.name ?? '',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.near_me_outlined),
            tooltip: Localizations.localeOf(context).languageCode == 'gu'
                ? 'નજીકના ગ્રાહકો'
                : 'Nearby customers',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const FieldReport(nearby: true),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            onPressed: () => ref.refresh(dashboardSummaryProvider),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.refresh(dashboardSummaryProvider),
        child: summaryAsync.when(
          loading: () =>
              const LoadingIndicator(message: 'Loading operations overview...'),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    size: 48,
                    color: AppColors.error,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Failed to load dashboard metrics',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    gu ? 'ઇન્ટરનેટ તપાસો' : 'Check your connection',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => ref.refresh(dashboardSummaryProvider),
                    child: Text(context.tr('ui_try_again')),
                  ),
                ],
              ),
            ),
          ),
          data: (summary) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (summary.backupDue)
                    ListTile(
                      leading: const Icon(
                        Icons.backup_outlined,
                        color: AppColors.primary,
                      ),
                      title: Text(
                        gu
                            ? 'છેલ્લા ૩૬ કલાકમાં બૅકઅપ ચકાસાયું નથી'
                            : 'No verified backup in the last 36 hours',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const BackupScreen(),
                          ),
                        );
                        if (context.mounted) {
                          ref.invalidate(dashboardSummaryProvider);
                        }
                      },
                    ),
                  // Quick Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: _QuickActionButton(
                          icon: Icons.add_task_rounded,
                          label: context.tr('new_job'),
                          color: AppColors.primary,
                          onTap: () => context.push('/jobs/create'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _QuickActionButton(
                          icon: Icons.person_add_alt_1_rounded,
                          label: context.tr('add_customer'),
                          color: AppColors.secondary,
                          onTap: () => context.push('/customers/create'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _QuickActionButton(
                          icon: Icons.receipt_long_rounded,
                          label: context.tr('record_receipt'),
                          color: const Color(0xFF0284C7),
                          onTap: () => context.push('/invoices/create'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Expanded(
                        child: _MetricCard(
                          title: gu
                              ? 'આજનાં ઇન્સ્ટોલેશન'
                              : 'Installations today',
                          value: '${summary.installations}',
                          icon: Icons.today,
                          color: AppColors.primary,
                          onTap: () => context.push(
                            '/jobs/calendar?filter=installations',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MetricCard(
                          title: gu ? 'આજની સેવા' : 'Service visits today',
                          value: '${summary.todayServices}',
                          icon: Icons.build_outlined,
                          color: AppColors.primary,
                          onTap: () =>
                              context.push('/jobs/calendar?filter=services'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppCard(
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(gu ? 'બાકી રકમ' : 'Outstanding'),
                          subtitle: Text(
                            CurrencyFormatter.formatPaise(
                              summary.totalOutstandingPaise,
                            ),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                          trailing: TextButton(
                            onPressed: () => context.push('/invoices'),
                            child: Text(gu ? 'ચુકવણી નોંધો' : 'Record payment'),
                          ),
                        ),
                        for (final row in [
                          (
                            Icons.schedule,
                            gu ? 'બાકી મુલાકાતો' : 'Overdue visits',
                            summary.overdueVisits,
                            '/jobs/calendar?filter=overdue',
                          ),
                          (
                            Icons.notifications_outlined,
                            gu ? 'આજ સુધીનાં રિમાઇન્ડર' : 'Reminders due',
                            summary.followUps,
                            '/reminders',
                          ),
                          (
                            Icons.build_outlined,
                            gu ? 'ચાલુ કામ' : 'Open jobs',
                            summary.totalJobs -
                                (summary.jobsByStatus['COMPLETED'] ?? 0) -
                                (summary.jobsByStatus['CANCELLED'] ?? 0),
                            '/jobs',
                          ),
                          (
                            Icons.verified_outlined,
                            gu
                                ? '૩૦ દિવસમાં પૂરા થતા કરાર'
                                : 'AMC ending in 30 days',
                            summary.expiring,
                            '/amc',
                          ),
                        ])
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(row.$1, color: AppColors.primary),
                            title: Text(row.$2),
                            trailing: Text(
                              '${row.$3}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            onTap: () => context.push(row.$4),
                          ),
                      ],
                    ),
                  ),
                  if (summary.recentVisits.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      gu ? 'તાજેતરની પ્રવૃત્તિ' : 'Recent visit activity',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    for (final visit in summary.recentVisits)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          (visit['customer']?['name'] ?? '').toString(),
                        ),
                        subtitle: Text(
                          (visit['issueDescription'] ?? '').toString(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/jobs/${visit['id']}'),
                      ),
                  ],
                  const SizedBox(height: 24),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(icon, size: 20, color: color),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

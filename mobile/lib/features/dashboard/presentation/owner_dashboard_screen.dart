import '../../../core/widgets/responsive_panels.dart';
import '../../../core/widgets/sterling_mark.dart';
import '../../../core/widgets/status_badge.dart';
import '../../shell/presentation/backup_screen.dart';
import '../../reports/field_reports.dart';
import '../../billing/presentation/widgets/record_income_dialog.dart';
import '../../billing/providers/billing_provider.dart';
import '../../jobs/providers/jobs_provider.dart';
import '../../reminders/providers/reminders_provider.dart';
import '../../amc/providers/amc_provider.dart';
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
    final user = ref.watch(authProvider.select((s) => s.user));
    final wideShell =
        MediaQuery.sizeOf(context).width >= AppLayout.railBreakpoint;
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final gu = Localizations.localeOf(context).languageCode == 'gu';

    Future<void> openRecordIncome() async {
      final recorded = await RecordIncomeDialog.show(context);
      if (recorded == true && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(gu ? 'ચુકવણી નોંધાઈ' : 'Payment recorded')),
        );
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        toolbarHeight: 68,
        automaticallyImplyLeading: false,
        leading: wideShell
            ? null
            : const Padding(
                padding: EdgeInsets.only(left: 16),
                child: CircleAvatar(
                  backgroundColor: AppColors.surface,
                  child: SterlingMark(size: 30),
                ),
              ),
        titleSpacing: AppLayout.gap,
        title: Text(
          wideShell &&
                  (user?.businessName == null ||
                      user?.businessName == 'Sterling Water Solutions')
              ? context.tr('nav_dashboard')
              : user?.businessName ?? context.tr('app_title'),
          maxLines: 2,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(color: AppColors.surface),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.refresh(dashboardSummaryProvider),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.refresh(dashboardSummaryProvider),
        child: Builder(
          builder: (context) {
            final summary = summaryAsync.value;
            if (summary == null) {
              if (summaryAsync.hasError) {
                return Center(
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
                          gu
                              ? 'ડેશબોર્ડ માહિતી લોડ થઈ શકી નથી'
                              : 'Failed to load dashboard metrics',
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
                          onPressed: () =>
                              ref.refresh(dashboardSummaryProvider),
                          child: Text(context.tr('ui_try_again')),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return LoadingIndicator(message: context.tr('loading_day'));
            }

            return SingleChildScrollView(
              key: const PageStorageKey('owner-dashboard-scroll'),
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (summaryAsync.isLoading)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: LinearProgressIndicator(),
                    ),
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
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      color: AppColors.ocean,
                      borderRadius: AppLayout.corners,
                    ),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _MetricCard(
                              title: gu
                                  ? 'આજનાં ઇન્સ્ટોલેશન'
                                  : 'Installations today',
                              value: '${summary.installations}',
                              icon: Icons.today,
                              color: AppColors.aqua,
                              onTap: () => context.push(
                                '/jobs/calendar?filter=installations',
                              ),
                            ),
                          ),
                          const VerticalDivider(
                            width: 1,
                            indent: 14,
                            endIndent: 14,
                            color: AppColors.secondaryContainer,
                          ),
                          Expanded(
                            child: _MetricCard(
                              title: gu ? 'આજની સેવા' : 'Service visits today',
                              value: '${summary.todayServices}',
                              icon: Icons.build_outlined,
                              color: AppColors.aqua,
                              onTap: () => context.push(
                                '/jobs/calendar?filter=services',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, box) {
                      final actions = <Widget>[
                        _QuickActionButton(
                          icon: Icons.person_add_alt_1_rounded,
                          label: context.tr('add_customer'),
                          color: AppColors.secondary,
                          onTap: () => context.push('/customers/create'),
                        ),
                        _QuickActionButton(
                          icon: Icons.add_task_rounded,
                          label: context.tr('schedule_job'),
                          color: AppColors.primary,
                          onTap: () => context.push('/jobs/create'),
                        ),
                        _QuickActionButton(
                          icon: Icons.near_me_outlined,
                          label: gu ? 'નજીકના ગ્રાહકો' : 'Nearby Customers',
                          color: AppColors.primaryContainer,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => const FieldReport(nearby: true),
                            ),
                          ),
                        ),
                        _QuickActionButton(
                          icon: Icons.receipt_long_rounded,
                          label: context.tr('create_invoice'),
                          color: AppColors.info,
                          onTap: () => context.push('/invoices/create'),
                        ),
                        _QuickActionButton(
                          icon: Icons.payments_outlined,
                          label: gu ? 'આવક નોંધો' : 'Record Income',
                          color: AppColors.success,
                          onTap: openRecordIncome,
                        ),
                      ];
                      final wide = box.maxWidth >= 660;
                      Widget row(List<Widget> buttons) => IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final b in buttons) ...[
                              if (b != buttons.first)
                                const SizedBox(width: AppLayout.small),
                              Expanded(child: b),
                            ],
                          ],
                        ),
                      );
                      return wide
                          ? row(actions)
                          : Column(
                              children: [
                                row(actions.take(3).toList()),
                                const SizedBox(height: AppLayout.small),
                                row(actions.skip(3).toList()),
                              ],
                            );
                    },
                  ),
                  const SizedBox(height: AppLayout.inset),
                  ResponsivePanels(
                    first: AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            onTap: () {
                              ref
                                  .read(invoiceFilterProvider.notifier)
                                  .setFilter('OUTSTANDING');
                              context.go('/invoices');
                            },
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
                              onPressed: () {
                                ref
                                    .read(invoiceFilterProvider.notifier)
                                    .setFilter('OUTSTANDING');
                                context.go('/invoices');
                              },
                              child: Text(
                                gu ? 'ચુકવણી નોંધો' : 'Record payment',
                              ),
                            ),
                          ),
                          for (final row in [
                            (
                              Icons.schedule,
                              gu ? 'બાકી મુલાકાતો' : 'Overdue visits',
                              summary.overdueVisits,
                              () =>
                                  context.push('/jobs/calendar?filter=overdue'),
                            ),
                            (
                              Icons.notifications_outlined,
                              gu ? 'આજ સુધીનાં રિમાઇન્ડર' : 'Reminders due',
                              summary.followUps,
                              () {
                                ref
                                    .read(reminderFilterStatusProvider.notifier)
                                    .setStatus('DUE');
                                context.push('/reminders');
                              },
                            ),
                            (
                              Icons.build_outlined,
                              gu ? 'ચાલુ કામ' : 'Pending services',
                              summary.totalJobs -
                                  (summary.jobsByStatus['COMPLETED'] ?? 0) -
                                  (summary.jobsByStatus['CANCELLED'] ?? 0),
                              () {
                                ref
                                    .read(jobStatusFilterProvider.notifier)
                                    .setFilter('OPEN');
                                context.go('/jobs');
                              },
                            ),
                            (
                              Icons.verified_outlined,
                              gu
                                  ? '૩૦ દિવસમાં પૂરા થતા કરાર'
                                  : 'AMC ending in 30 days',
                              summary.expiring,
                              () {
                                ref
                                    .read(amcFilterProvider.notifier)
                                    .setFilter('EXPIRING');
                                context.push('/amc');
                              },
                            ),
                          ])
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                row.$1,
                                color: row.$1 == Icons.schedule && row.$3 > 0
                                    ? AppColors.error
                                    : AppColors.primary,
                              ),
                              title: Text(
                                row.$2,
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppLayout.gap,
                                  vertical: 4,
                                ),
                                decoration: AppLayout.iconTile,
                                child: Text(
                                  '${row.$3}',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                              ),
                              onTap: row.$4,
                            ),
                        ],
                      ),
                    ),
                    second: summary.recentVisits.isEmpty
                        ? null
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                gu
                                    ? 'તાજેતરની પ્રવૃત્તિ'
                                    : 'Recent visit activity',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: AppLayout.small),
                              Card(
                                child: Column(
                                  children: [
                                    for (final visit in summary.recentVisits)
                                      ListTile(
                                        title: Text(
                                          (visit['customer']?['name'] ?? '')
                                              .toString(),
                                        ),
                                        subtitle: Text(
                                          (visit['issueDescription'] ?? '')
                                              .toString(),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        trailing: visit['status'] is String
                                            ? StatusBadge.fromJobStatus(
                                                visit['status'],
                                              )
                                            : const Icon(Icons.chevron_right),
                                        onTap: () => context.push(
                                          '/jobs/${visit['id']}',
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                  ),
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
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: AppLayout.corners,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      value,
                      style: Theme.of(
                        context,
                      ).textTheme.headlineLarge?.copyWith(color: Colors.white),
                    ),
                  ),
                  Icon(icon, color: color, size: 22),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(color: Colors.white),
              ),
            ],
          ),
        ),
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
    return Material(
      color: AppColors.surface,
      shape: const RoundedRectangleBorder(
        side: BorderSide(color: AppColors.border),
        borderRadius: AppLayout.corners,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppLayout.corners,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              DecoratedBox(
                decoration: AppLayout.iconTile,
                child: Padding(
                  padding: const EdgeInsets.all(AppLayout.small),
                  child: Icon(icon, color: color, size: 22),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

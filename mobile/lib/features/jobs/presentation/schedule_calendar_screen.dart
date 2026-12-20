import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/status_badge.dart';
import '../providers/jobs_provider.dart';

class ScheduleCalendarScreen extends ConsumerWidget {
  final String? filter;
  const ScheduleCalendarScreen({super.key, this.filter});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gu = Localizations.localeOf(context).languageCode == 'gu';
    final jobsAsync = ref.watch(assignedVisitsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          filter == 'installations'
              ? (gu ? 'આજનાં ઇન્સ્ટોલેશન' : 'Installations today')
              : filter == 'services'
              ? (gu ? 'આજની સેવા' : 'Service visits today')
              : filter == 'today'
              ? (gu ? 'આજની મુલાકાતો' : 'Today’s visits')
              : filter == 'overdue'
              ? (gu ? 'બાકી મુલાકાતો' : 'Overdue visits')
              : (gu ? 'સેવા સમયપત્રક' : 'Service schedule'),
        ),
      ),
      body: jobsAsync.when(
        loading: () => const LoadingIndicator(),
        error: (_, __) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(assignedVisitsProvider),
            child: Text(gu ? 'ફરી પ્રયાસ કરો' : 'Retry'),
          ),
        ),
        data: (all) {
          DateTime indiaDay(DateTime value) {
            final d = value.toUtc().add(const Duration(minutes: 330));
            return DateTime.utc(d.year, d.month, d.day);
          }

          final today = indiaDay(DateTime.now());
          final jobs = all
              .where(
                (j) =>
                    j.hasSchedule &&
                    !j.isTerminal &&
                    !j.isRescheduleRequired &&
                    (filter == null ||
                        (filter == 'overdue'
                            ? indiaDay(j.scheduledAt).isBefore(today)
                            : indiaDay(j.scheduledAt) == today &&
                                  (filter == 'today' ||
                                      (filter == 'installations') ==
                                          (j.kind == 'INSTALLATION')))),
              )
              .toList();
          if (jobs.isEmpty) {
            return EmptyStateView(
              icon: Icons.calendar_month_outlined,
              title: gu ? 'મુલાકાતો નથી' : 'No scheduled visits',
              subtitle: gu
                  ? 'આ યાદીમાં કોઈ મુલાકાત નથી'
                  : 'No visits match this schedule.',
            );
          }

          // Sort jobs by scheduledAt
          final sortedJobs = [...jobs]
            ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: sortedJobs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final job = sortedJobs[index];
              return AppCard(
                onTap: () => context.push('/jobs/${job.id}'),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Time Container
                    Container(
                      width: 68,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        children: [
                          Text(
                            DateFormatter.formatTime(job.scheduledAt),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            DateFormatter.formatShortDate(job.scheduledAt),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  job.customerName ?? 'Customer',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              StatusBadge.fromJobStatus(job.status),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            job.description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (job.customerAddress != null) ...[
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 12,
                                  color: AppColors.textMuted,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    job.customerAddress!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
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
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

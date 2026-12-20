import '../../../app/localization/app_localization.dart';
import '../../auth/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/status_badge.dart';
import '../providers/jobs_provider.dart';

class JobListScreen extends ConsumerWidget {
  const JobListScreen({super.key});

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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(authProvider).isOwner;
    final jobsAsync = ref.watch(jobsListProvider);
    final selectedFilter = ref.watch(jobStatusFilterProvider);

    final filterOptions = [
      {'label': 'All', 'value': null},
      {'label': 'Pending', 'value': 'OPEN'},
      {'label': 'Scheduled', 'value': 'SCHEDULED'},
      {'label': 'Assigned', 'value': 'ASSIGNED'},
      {'label': 'In Progress', 'value': 'IN_PROGRESS'},
      {'label': 'Completed', 'value': 'COMPLETED'},
      {'label': 'Reschedule Req', 'value': 'RESCHEDULE_REQUIRED'},
      {'label': 'Cancelled', 'value': 'CANCELLED'},
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(context.tr('ui_service_jobs')),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            onPressed: () => ref.refresh(jobsListProvider),
          ),
        ],
      ),
      floatingActionButton: !owner
          ? null
          : FloatingActionButton.extended(
              heroTag: null,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_task_rounded),
              label: Text(context.tr('ui_new_job')),
              onPressed: () => context.push('/jobs/create'),
            ),
      body: Column(
        children: [
          // Filter Chips Horizontal Scroll
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: filterOptions.map((opt) {
                final isSelected = selectedFilter == opt['value'];
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    selected: isSelected,
                    label: Text(
                      opt['value'] == null
                          ? (Localizations.localeOf(context).languageCode ==
                                    'gu'
                                ? 'બધાં'
                                : 'All')
                          : opt['value'] == 'OPEN'
                          ? (Localizations.localeOf(context).languageCode ==
                                    'gu'
                                ? 'બાકી કામ'
                                : 'Pending')
                          : StatusBadge.fromJobStatus(
                              opt['value']!,
                            ).display(context),
                    ),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : AppColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9999),
                      side: BorderSide(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                    ),
                    onSelected: (_) {
                      ref.read(jobStatusFilterProvider.notifier).state =
                          opt['value'];
                    },
                  ),
                );
              }).toList(),
            ),
          ),

          // Jobs list
          if (jobsAsync.isLoading && jobsAsync.hasValue)
            const LinearProgressIndicator(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => ref.refresh(jobsListProvider),
              child: Builder(
                builder: (context) {
                  final jobs = jobsAsync.value;
                  if (jobs == null) {
                    if (jobsAsync.hasError) {
                      return Center(
                        child: Text('Error loading jobs: ${jobsAsync.error}'),
                      );
                    }
                    return const LoadingIndicator(message: 'Loading jobs...');
                  }
                  if (jobs.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.task_alt_rounded,
                      title: 'No Service Jobs Found',
                      subtitle: selectedFilter != null
                          ? 'No jobs match this status filter.'
                          : owner
                          ? 'Schedule your first service job.'
                          : 'No visits assigned.',
                      actionText: owner ? 'Schedule Job' : null,
                      onAction: !owner
                          ? null
                          : () => context.push('/jobs/create'),
                    );
                  }

                  return ListView.separated(
                    key: const PageStorageKey('jobs-list-scroll'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount: jobs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final job = jobs[index];
                      return AppCard(
                        onTap: () => context.push('/jobs/${job.id}'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header Row: Customer Name & Status Badge
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    job.customerName ?? 'Customer',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                StatusBadge.fromJobStatus(job.status),
                              ],
                            ),
                            const SizedBox(height: 6),

                            // Job description
                            Text(
                              job.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Scheduled time and tags
                            Row(
                              children: [
                                const Icon(
                                  Icons.access_time_rounded,
                                  size: 14,
                                  color: AppColors.textSecondary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  job.hasSchedule
                                      ? DateFormatter.formatDateTime(
                                          job.scheduledAt,
                                        )
                                      : (Localizations.localeOf(
                                                  context,
                                                ).languageCode ==
                                                'gu'
                                            ? 'સમય નક્કી નથી'
                                            : 'Unscheduled'),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                if (job.amcCovered) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.successBg,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'AMC',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.success,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),

                            if (job.technicianName != null) ...[
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.person_pin_rounded,
                                    size: 14,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Tech: ${job.technicianName}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ],

                            const Divider(height: 18),

                            // Footer actions: Call customer & Arrow
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                if (job.customerPhone != null)
                                  InkWell(
                                    onTap: () => _makeCall(job.customerPhone!),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.phone_outlined,
                                          size: 15,
                                          color: AppColors.primary,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          job.customerPhone!,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                else
                                  const SizedBox.shrink(),
                                Text(
                                  Localizations.localeOf(
                                            context,
                                          ).languageCode ==
                                          'gu'
                                      ? 'વિગતો જુઓ'
                                      : 'View details',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

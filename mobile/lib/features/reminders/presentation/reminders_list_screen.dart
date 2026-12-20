import 'package:sterling_ro/features/dashboard/providers/dashboard_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_localization.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/status_badge.dart';
import '../models/reminder_model.dart';
import '../providers/reminders_provider.dart';

class RemindersListScreen extends ConsumerWidget {
  const RemindersListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalization.of(context);
    final selectedStatus = ref.watch(reminderFilterStatusProvider);
    final remindersAsync = ref.watch(reminderListProvider);
    final gu = Localizations.localeOf(context).languageCode == 'gu';

    return Scaffold(
      appBar: AppBar(title: Text(loc.translate('reminders_title'))),
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        onPressed: () => context.push('/reminders/new'),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _buildFilterChip(
                  context,
                  ref,
                  null,
                  loc.translate('all'),
                  selectedStatus == null,
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  context,
                  ref,
                  'DUE',
                  gu ? 'આજ સુધીનાં' : 'Due',
                  selectedStatus == 'DUE',
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  context,
                  ref,
                  'PENDING',
                  loc.translate('pending'),
                  selectedStatus == 'PENDING',
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  context,
                  ref,
                  'COMPLETED',
                  loc.translate('completed'),
                  selectedStatus == 'COMPLETED',
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  context,
                  ref,
                  'DISMISSED',
                  loc.translate('dismissed'),
                  selectedStatus == 'DISMISSED',
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (remindersAsync.isLoading && remindersAsync.hasValue)
            const LinearProgressIndicator(),

          Expanded(
            child: Builder(
              builder: (context) {
                final reminders = remindersAsync.value;
                if (reminders == null) {
                  if (remindersAsync.hasError) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Error: ${remindersAsync.error}',
                            style: const TextStyle(color: AppColors.error),
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: () => ref.refresh(reminderListProvider),
                            child: Text(loc.translate('retry')),
                          ),
                        ],
                      ),
                    );
                  }
                  return const Center(child: CircularProgressIndicator());
                }
                if (reminders.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.notifications_off_outlined,
                    title: 'No reminders',
                    subtitle:
                        'Create follow-ups, membrane checks, or service alerts.',
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async => ref.refresh(reminderListProvider),
                  child: ListView.separated(
                    key: const PageStorageKey('reminders-list-scroll'),
                    padding: const EdgeInsets.all(16),
                    itemCount: reminders.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = reminders[index];
                      return _ReminderCard(reminder: item);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(
    BuildContext context,
    WidgetRef ref,
    String? status,
    String label,
    bool isSelected,
  ) {
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {
        ref.read(reminderFilterStatusProvider.notifier).setStatus(status);
      },
      selectedColor: AppColors.primaryLight.withValues(alpha: 0.3),
      labelStyle: TextStyle(
        color: isSelected ? AppColors.primary : AppColors.textSecondary,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }
}

class _ReminderCard extends ConsumerWidget {
  final ReminderModel reminder;

  const _ReminderCard({required this.reminder});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> save({String? status, DateTime? due}) async {
      try {
        await ref
            .read(remindersRepositoryProvider)
            .updateReminder(reminder.id, status: status, dueDate: due);
        if (!context.mounted) return;
        ref.invalidate(reminderListProvider);
        ref.invalidate(dashboardSummaryProvider);
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                Localizations.localeOf(context).languageCode == 'gu'
                    ? 'ફરી પ્રયાસ કરો'
                    : 'Update failed. Try again.',
              ),
            ),
          );
        }
      }
    }

    final loc = AppLocalization.of(context);
    final isOverdue = reminder.isOverdue;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  reminder.title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    decoration: reminder.isCompleted
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                  ),
                ),
              ),
              StatusBadge.simple(
                label: isOverdue
                    ? (Localizations.localeOf(context).languageCode == 'gu'
                          ? 'મુદત વીતી'
                          : 'Overdue')
                    : loc.translate(reminder.status.toLowerCase()),
                color: isOverdue
                    ? AppColors.error
                    : (reminder.isCompleted
                          ? AppColors.success
                          : (reminder.isDismissed
                                ? AppColors.textTertiary
                                : AppColors.warning)),
              ),
            ],
          ),
          if (reminder.description != null &&
              reminder.description!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              reminder.description!,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.event_outlined,
                size: 16,
                color: isOverdue ? AppColors.error : AppColors.textTertiary,
              ),
              const SizedBox(width: 4),
              Text(
                DateFormatter.formatDateTime(reminder.dueDate),
                style: TextStyle(
                  fontSize: 13,
                  color: isOverdue ? AppColors.error : AppColors.textSecondary,
                  fontWeight: isOverdue ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
          if (reminder.isPending) ...[
            const Divider(height: 20),
            Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                IconButton(
                  tooltip: Localizations.localeOf(context).languageCode == 'gu'
                      ? 'તારીખ બદલો'
                      : 'Reschedule',
                  icon: const Icon(Icons.edit_calendar_outlined),
                  onPressed: () async {
                    final now = DateTime.now();
                    final day = await showDatePicker(
                      context: context,
                      initialDate: reminder.dueDate.isBefore(now)
                          ? now
                          : reminder.dueDate,
                      firstDate: DateUtils.dateOnly(now),
                      lastDate: DateTime(2100),
                    );
                    if (day == null || !context.mounted) return;
                    final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(reminder.dueDate),
                    );
                    if (time == null || !context.mounted) return;
                    await save(
                      due: DateTime(
                        day.year,
                        day.month,
                        day.day,
                        time.hour,
                        time.minute,
                      ),
                    );
                  },
                ),
                TextButton(
                  onPressed: () => save(status: 'DISMISSED'),
                  child: Text(
                    loc.translate('dismiss'),
                    style: const TextStyle(color: AppColors.textTertiary),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () => save(status: 'COMPLETED'),
                  icon: const Icon(Icons.check, size: 16),
                  label: Text(loc.translate('mark_completed')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

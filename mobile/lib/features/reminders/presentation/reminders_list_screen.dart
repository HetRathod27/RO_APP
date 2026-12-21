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
                  'TODAY',
                  gu ? 'આજે' : 'Today',
                  selectedStatus == 'TODAY',
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  context,
                  ref,
                  'UPCOMING',
                  gu ? 'આગામી' : 'Upcoming',
                  selectedStatus == 'UPCOMING',
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  context,
                  ref,
                  'OVERDUE',
                  gu ? 'મુદત વીતી' : 'Overdue',
                  selectedStatus == 'OVERDUE',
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
    final gu = Localizations.localeOf(context).languageCode == 'gu';
    Future<void> save({
      String? status,
      DateTime? due,
      String? title,
      String? notes,
      String? category,
    }) async {
      try {
        await ref
            .read(remindersRepositoryProvider)
            .updateReminder(
              reminder.id,
              status: status,
              dueDate: due,
              title: title,
              description: notes,
              category: category,
            );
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
    Future<void> edit() async {
      var title = reminder.title,
          notes = reminder.description ?? '',
          category = reminder.category;
      final form = GlobalKey<FormState>();
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(gu ? 'યાદ અપાવવાની વિગત બદલો' : 'Edit reminder'),
          content: SingleChildScrollView(
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    isExpanded: true,
                    items: [
                      for (final key in ReminderModel.categories.keys)
                        DropdownMenuItem(
                          value: key,
                          child: Text(ReminderModel.label(key, gu)),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) category = v;
                    },
                  ),
                  TextFormField(
                    initialValue: title,
                    decoration: InputDecoration(
                      labelText: loc.translate('reminder_title'),
                    ),
                    onChanged: (v) => title = v,
                    validator: (v) => (v ?? '').trim().isEmpty
                        ? (gu ? 'શીર્ષક લખો' : 'Enter a title')
                        : null,
                  ),
                  TextFormField(
                    initialValue: notes,
                    decoration: InputDecoration(
                      labelText: gu ? 'નોંધ' : 'Notes',
                    ),
                    onChanged: (v) => notes = v,
                    maxLines: 3,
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
              child: Text(loc.translate('save')),
            ),
          ],
        ),
      );
      if (ok == true && context.mounted) {
        await save(
          title: title.trim(),
          notes: notes.trim(),
          category: category,
        );
      }
    }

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
          Text(
            ReminderModel.label(reminder.category, gu),
            style: Theme.of(context).textTheme.labelMedium,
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
                  tooltip: gu ? 'ફેરફાર' : 'Edit reminder',
                  onPressed: edit,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: Localizations.localeOf(context).languageCode == 'gu'
                      ? 'તારીખ બદલો'
                      : 'Reschedule',
                  icon: const Icon(Icons.edit_calendar_outlined),
                  onPressed: () async {
                    final now = DateFormatter.indiaNow();
                    final localDue = DateFormatter.indiaTime(reminder.dueDate);
                    final day = await showDatePicker(
                      context: context,
                      initialDate: localDue.isBefore(now) ? now : localDue,
                      firstDate: DateUtils.dateOnly(now),
                      lastDate: DateTime(2100),
                    );
                    if (day == null || !context.mounted) return;
                    final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(localDue),
                    );
                    if (time == null || !context.mounted) return;
                    await save(
                      due: DateFormatter.fromIndia(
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

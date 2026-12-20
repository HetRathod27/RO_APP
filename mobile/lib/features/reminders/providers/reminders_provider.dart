import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/reminders_repository.dart';
import '../models/reminder_model.dart';

final remindersRepositoryProvider = Provider<RemindersRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return RemindersRepository(apiClient: apiClient);
});

class ReminderFilterStatusNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void setStatus(String? status) => state = status;
}

final reminderFilterStatusProvider =
    NotifierProvider<ReminderFilterStatusNotifier, String?>(
      () => ReminderFilterStatusNotifier(),
    );

final reminderListProvider = FutureProvider.autoDispose<List<ReminderModel>>((
  ref,
) async {
  ref.watch(
    authProvider.select((s) => (s.isAuthenticated, s.user?.businessId)),
  );
  final repository = ref.watch(remindersRepositoryProvider);
  final status = ref.watch(reminderFilterStatusProvider);
  if (status == 'DUE') {
    final pending = await repository.getReminders(status: 'PENDING');
    DateTime indiaDay(DateTime value) {
      final d = value.toUtc().add(const Duration(minutes: 330));
      return DateTime.utc(d.year, d.month, d.day);
    }

    final today = indiaDay(DateTime.now());
    return pending.where((r) => !indiaDay(r.dueDate).isAfter(today)).toList();
  }
  return repository.getReminders(status: status);
});

final reminderDetailProvider = FutureProvider.autoDispose
    .family<ReminderModel, String>((ref, id) async {
      ref.watch(
        authProvider.select((s) => (s.isAuthenticated, s.user?.businessId)),
      );
      final repository = ref.watch(remindersRepositoryProvider);
      return repository.getReminderById(id);
    });

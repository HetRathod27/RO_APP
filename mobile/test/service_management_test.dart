import 'package:flutter_test/flutter_test.dart';
import 'package:sterling_ro/core/utils/date_formatter.dart';
import 'package:sterling_ro/features/jobs/models/job_model.dart';
import 'package:sterling_ro/features/reminders/models/reminder_model.dart';
import 'package:sterling_ro/features/amc/models/amc_model.dart';

void main() {
  test(
    'India midnight converts both ways independently of device timezone',
    () {
      final instant = DateTime.utc(2026, 12, 20, 18, 30);
      expect(DateFormatter.fromIndia(2026, 12, 21, 0, 0), instant);
      expect(DateFormatter.formatDateTime(instant), '21 Dec 2026, 12:00 AM');
      expect(
        DateFormatter.indiaDay(instant.subtract(const Duration(seconds: 1))),
        DateTime.utc(2026, 12, 20),
      );
    },
  );
  test('Undated jobs and first appointments keep a missing date', () {
    final job = JobModel.fromJson({
      'id': 'job',
      'customerId': 'customer',
      'status': 'SCHEDULED',
    });
    expect(job.toJson().containsKey('scheduledAt'), isFalse);
    expect(
      JobScheduleHistoryModel.fromJson({
        'previousScheduledAt': null,
      }).previousScheduledAt,
      isNull,
    );
  });
  test('Manual date groups use India days and ignore closed reminders', () {
    final now = DateTime.utc(2026, 12, 20, 18, 30);
    for (final entry in {-1: 'OVERDUE', 0: 'TODAY', 1: 'UPCOMING'}.entries) {
      final data = {
        'category': 'AMC',
        'status': 'PENDING',
        'dueDate': now.add(Duration(days: entry.key)).toIso8601String(),
      };
      final item = ReminderModel.fromJson(data);
      expect(item.matchesDay(entry.value, now), true);
      expect(item.matchesDay('DUE', now), entry.key <= 0);
      for (final status in ['COMPLETED', 'DISMISSED']) {
        expect(
          ReminderModel.fromJson({
            ...data,
            'status': status,
          }).matchesDay(entry.value, now),
          false,
        );
      }
    }
  });
  test(
    'Contract amount, visit balance and covered history survive API parsing',
    () {
      final contract = AMCModel.fromJson({
        'status': 'ACTIVE',
        'startDate': '2020-01-01',
        'endDate': '2021-12-31',
        'totalVisitsAllowed': 4,
        'visitsUsed': 3,
        'amountPaise': '12345',
        'serviceJobs': [
          {'id': 'v'},
        ],
      });
      expect(contract.isActive, false);
      expect(contract.remainingVisits, 1);
      expect(contract.visits.single['id'], 'v');
      expect(contract.toJson()['amountPaise'], 12345);
    },
  );
}

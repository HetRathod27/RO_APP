import 'package:flutter_test/flutter_test.dart';
import 'package:sterling_ro/core/utils/currency_formatter.dart';
import 'package:sterling_ro/core/utils/phone_validator.dart';
import 'package:sterling_ro/core/utils/date_formatter.dart';
import 'package:sterling_ro/features/auth/models/user_model.dart';
import 'package:sterling_ro/features/customers/models/customer_model.dart';
import 'package:sterling_ro/features/jobs/models/job_model.dart';
import 'package:sterling_ro/features/billing/models/invoice_model.dart';
import 'package:sterling_ro/features/reminders/models/reminder_model.dart';

void main() {
  group('CurrencyFormatter Tests (Strict integer paise)', () {
    test('formats zero paise correctly', () {
      expect(CurrencyFormatter.formatPaise(0), '₹0.00');
      expect(CurrencyFormatter.formatPaise('0'), '₹0.00');
    });

    test('formats standard positive amounts correctly', () {
      expect(CurrencyFormatter.formatPaise(100), '₹1.00');
      expect(CurrencyFormatter.formatPaise(150000), '₹1,500.00');
      expect(CurrencyFormatter.formatPaise(999999), '₹9,999.99');
      expect(CurrencyFormatter.formatPaise('45050'), '₹450.50');
    });

    test('formats negative amounts correctly (credit/refund)', () {
      expect(CurrencyFormatter.formatPaise(-50000), '-₹500.00');
    });

    test('converts rupees string to integer paise accurately', () {
      expect(CurrencyFormatter.rupeesToPaise('1500'), 150000);
      expect(CurrencyFormatter.rupeesToPaise('1500.50'), 150050);
      expect(CurrencyFormatter.rupeesToPaise('0.99'), 99);
      expect(CurrencyFormatter.rupeesToPaise(''), 0);
      expect(CurrencyFormatter.rupeesToPaise('invalid'), 0);
    });
  });

  group('PhoneValidator Tests (Indian 10-digit mobile)', () {
    test('validates valid Indian mobile numbers starting 6-9', () {
      expect(PhoneValidator.isValid('9876543210'), isTrue);
      expect(PhoneValidator.isValid('8123456789'), isTrue);
      expect(PhoneValidator.isValid('7000000000'), isTrue);
      expect(PhoneValidator.isValid('6350123456'), isTrue);
    });

    test('rejects numbers starting with 0-5 or invalid length', () {
      expect(PhoneValidator.isValid('5123456789'), isFalse);
      expect(PhoneValidator.isValid('1234567890'), isFalse);
      expect(PhoneValidator.isValid('987654321'), isFalse); // 9 digits
      expect(PhoneValidator.isValid('98765432100'), isFalse); // 11 digits
      expect(PhoneValidator.isValid('abcdefghij'), isFalse);
    });

    test('formats 10-digit mobile numbers with readable spacing', () {
      expect(PhoneValidator.format('9876543210'), '+91 98765 43210');
      expect(PhoneValidator.format('+919876543210'), '+91 98765 43210');
    });
  });

  group('DateFormatter Tests', () {
    test('formats date correctly', () {
      final date = DateTime(2026, 11, 1, 14, 30);
      expect(DateFormatter.formatDate(date), '01 Nov 2026');
    });

    test('formats date with time correctly', () {
      final date = DateTime(2026, 11, 1, 14, 30);
      final formatted = DateFormatter.formatDateTime(date);
      expect(formatted, contains('01 Nov 2026'));
      expect(formatted, contains('02:30'));
    });
  });

  group('Model Serialization Tests', () {
    test('UserModel deserialization', () {
      final json = {
        'id': 'usr-1',
        'email': 'owner@sterlingro.com',
        'name': 'Sterling Admin',
        'role': 'OWNER',
        'phone': '9876543210',
        'businessId': 'biz-1',
        'businessName': 'Sterling Pure Water Services',
      };
      final user = UserModel.fromJson(json);
      expect(user.id, 'usr-1');
      expect(user.isOwner, isTrue);
      expect(user.isTechnician, isFalse);
      expect(user.businessName, 'Sterling Pure Water Services');
    });

    test('CustomerModel deserialization', () {
      final json = {
        'id': 'cust-1',
        'businessId': 'biz-1',
        'name': 'Rajesh Patel',
        'phone': '9825012345',
        'email': 'rajesh@patel.com',
        'address': 'Flat 402, Shivalik Residency, Drive-in Road',
        'city': 'Ahmedabad',
        'pincode': '380054',
        'createdAt': '2026-10-25T10:00:00.000Z',
        'updatedAt': '2026-10-25T10:00:00.000Z',
      };
      final customer = CustomerModel.fromJson(json);
      expect(customer.id, 'cust-1');
      expect(customer.name, 'Rajesh Patel');
      expect(customer.city, 'Ahmedabad');
    });

    test('JobModel status transitions and methods', () {
      final json = {
        'id': 'job-1',
        'businessId': 'biz-1',
        'customerId': 'cust-1',
        'title': 'Filter Replacement & Membrane Flush',
        'status': 'SCHEDULED',
        'priority': 'HIGH',
        'scheduledDate': '2026-11-02T10:00:00.000Z',
        'createdAt': '2026-11-01T10:00:00.000Z',
        'updatedAt': '2026-11-01T10:00:00.000Z',
      };
      final job = JobModel.fromJson(json);
      expect(job.id, 'job-1');
      expect(job.status, 'SCHEDULED');
      expect(job.isScheduled, isTrue);
      expect(job.isInProgress, isFalse);
    });

    test('InvoiceModel balance and items calculation', () {
      final json = {
        'id': 'inv-1',
        'customerId': 'cust-1',
        'invoiceNumber': 'REC-2026-0001',
        'totalPaise': '250000', // ₹2500.00
        'taxPaise': '0',
        'paidAmountPaise': '150000', // ₹1500.00 paid
        'status': 'PARTIALLY_PAID',
        'createdAt': '2026-11-01T12:00:00.000Z',
        'items': [
          {
            'description': 'Sediment Filter',
            'quantity': 1,
            'unitRatePaise': 50000,
            'totalPaise': 50000,
          },
          {
            'description': 'Carbon Filter',
            'quantity': 2,
            'unitRatePaise': 100000,
            'totalPaise': 200000,
          },
        ],
      };
      final invoice = InvoiceModel.fromJson(json);
      expect(invoice.id, 'inv-1');
      expect(invoice.balancePaise, 100000); // ₹1000.00 balance
      expect(invoice.items.length, 2);
    });

    test('ReminderModel status check', () {
      final reminder = ReminderModel(
        id: 'rem-1',
        businessId: 'biz-1',
        title: 'Call customer for TDS check',
        dueDate: DateTime.now().add(const Duration(days: 2)),
        status: 'PENDING',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      expect(reminder.isPending, isTrue);
      expect(reminder.isCompleted, isFalse);
      expect(reminder.isOverdue, isFalse);
    });
  });
}


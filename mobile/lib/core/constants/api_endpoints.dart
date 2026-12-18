import 'package:flutter/foundation.dart';

class ApiEndpoints {
  static const configured = String.fromEnvironment('API_BASE_URL');
  static String get defaultBaseUrl {
    if (configured.isNotEmpty) {
      final uri = Uri.parse(configured);
      if (uri.host.isEmpty || (!kDebugMode && uri.scheme != 'https')) {
        throw StateError('HTTPS API_BASE_URL required');
      }
      return configured;
    }
    if (!kDebugMode) {
      throw StateError(
        'Build with --dart-define=API_BASE_URL=https://your-host/api/v1',
      );
    }
    return kIsWeb
        ? 'http://localhost:3000/api/v1'
        : 'http://10.0.2.2:3000/api/v1';
  }

  // Auth
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';

  // Business
  static const String currentBusiness = '/businesses/current';

  // Technicians (Owner only)
  static const String technicians = '/technicians';

  // Customers
  static const String customers = '/customers';

  // RO Units
  static const String roUnits = '/ro-units';

  // Jobs
  static const String jobs = '/jobs';
  static String jobStatus(String jobId) => '/jobs/$jobId/status';
  static String jobReschedule(String jobId) => '/jobs/$jobId/reschedule';
  static String jobAssign(String jobId) => '/jobs/$jobId/assign';

  // Inventory
  static const String inventory = '/inventory';
  static String inventoryAdjust(String itemId) => '/inventory/$itemId/adjust';
  static String jobPartUse(String jobId) => '/inventory/jobs/$jobId/use';

  // AMC
  static const String amc = '/amc';

  // Invoices & Payments
  static const String invoices = '/invoices';
  static String invoicePayments(String invoiceId) =>
      '/invoices/$invoiceId/payments';

  // Reports
  static const String reportSummary = '/reports/summary';

  // Reminders
  static const String reminders = '/reminders';

  // Health
  static const String health = '/health';
}

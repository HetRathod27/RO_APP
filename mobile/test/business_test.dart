import 'package:sterling_ro/core/storage/secure_storage_service.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sterling_ro/app/app.dart';
import 'package:sterling_ro/app/localization/en_strings.dart';
import 'package:sterling_ro/app/localization/gu_strings.dart';
import 'package:sterling_ro/app/router/app_router.dart';
import 'package:sterling_ro/app/localization/locale_provider.dart';
import 'package:sterling_ro/core/network/api_client.dart';
import 'package:sterling_ro/features/auth/providers/auth_provider.dart';
import 'package:sterling_ro/features/auth/models/user_model.dart';
import 'package:sterling_ro/features/billing/models/invoice_model.dart';
import 'package:sterling_ro/features/billing/presentation/widgets/pdf_receipt_generator.dart';
import 'package:sterling_ro/features/inventory/models/inventory_item_model.dart';
import 'package:sterling_ro/features/jobs/models/job_model.dart';

const customer = {
  'id': 'customer',
  'name': 'Ravi Patel',
  'phone': '9876543210',
  'address': 'Surat',
};
const unit = {
  'id': 'unit',
  'customerId': 'customer',
  'brand': 'Water',
  'customer': customer,
};
const job = {
  'id': 'job12345',
  'customerId': 'customer',
  'customer': customer,
  'issueDescription': 'Change filter',
  'scheduledAt': '2026-12-18T05:30:00.000Z',
  'status': 'ASSIGNED',
};
const bill = {
  'id': 'invoice',
  'customer': customer,
  'customerId': 'customer',
  'receiptNumber': 'REC-00001',
  'totalPaise': '20500',
  'taxAmountPaise': '500',
  'paidAmountPaise': '15000',
  'lineItems': [
    {
      'description': 'Filter',
      'quantity': 2,
      'unitRatePaise': '10000',
      'lineTotalPaise': '20000',
    },
  ],
  'payments': [
    {'id': 'payment', 'method': 'UPI', 'amountPaise': '15000'},
  ],
};

class FixtureClient extends ApiClient {
  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    const amc = {
      'id': 'contract',
      'customer': customer,
      'customerId': 'customer',
      'status': 'ACTIVE',
      'totalVisitsAllowed': 3,
      'startDate': '2026-01-01',
      'endDate': '2028-01-01',
    };
    final data = <String, dynamic>{
      '/reports/summary': {
        'overview': {'todayVisits': 3, 'overdueVisits': 1, 'followUps': 2},
        'jobs': {'total': 4},
        'financial': {'totalOutstandingPaise': '5500'},
      },
      '/jobs': [job],
      '/jobs/job12345': job,
      '/customers': [customer],
      '/customers/customer': customer,
      '/ro-units': [unit],
      '/ro-units/unit': unit,
      '/technicians': [],
      '/amc': [amc],
      '/amc/contract': amc,
      '/invoices': [bill],
      '/invoices/invoice': bill,
      '/reminders': [
        {
          'id': 'reminder',
          'title': 'Call Ravi',
          'dueDate': '2026-12-18T05:30:00Z',
          'status': 'PENDING',
        },
      ],
      '/pages': {
        'items': [queryParameters?['page']],
        'meta': {'pages': 3},
      },
    };
    if (!data.containsKey(path)) throw StateError(path);
    return data[path];
  }
}

class SignedIn extends AuthNotifier {
  final String role;
  SignedIn(this.role);
  @override
  AuthState build() => AuthState(
    isAuthenticated: true,
    user: UserModel(
      id: 'user',
      name: 'Test User',
      email: 'user@example.org',
      role: role,
      businessId: 'test',
      businessName: 'Sterling RO',
    ),
  );
}

void main() {
  test(
    'Assigned work uses the installation site and previous visit, and distinguishes unscheduled jobs',
    () {
      final job = JobModel.fromJson({
        'id': 'j',
        'customerId': 'c',
        'customer': {'address': 'Office'},
        'roUnit': {
          'category': 'RO',
          'brand': 'Sterling',
          'model': 'Prime',
          'color': 'White',
          'serialNumber': 'SN-1',
          'site': {
            'id': 'site-1',
            'lines': 'Workshop',
            'city': 'Rajkot',
            'latitude': 22.3,
            'longitude': 70.8,
          },
          'photos': [
            {'id': 'primary'},
          ],
          'serviceJobs': [
            {'issueDescription': 'Filter'},
          ],
        },
        'activities': [
          {
            'nameSnapshot': 'General cleaning',
            'nameGuSnapshot': 'સામાન્ય સફાઈ',
          },
        ],
      });
      expect(job.siteId, 'site-1');
      expect(job.unitSummary, 'Sterling · RO · Prime · White');
      expect(job.unitSerialNumber, 'SN-1');
      expect(job.previousVisits.length, 1);
      expect(job.activities.length, 1);
      expect(job.customerAddress, 'Workshop, Rajkot');
      expect(job.destination, '22.3,70.8');
      expect(job.thumbnailId, 'primary');
      expect(job.previousVisit, 'Filter');
      expect(job.hasSchedule, isFalse);
    },
  );
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues({});
  test('wire values, all pages, UTC, receipt', () async {
    expect(await FixtureClient().pages('/pages', queryParameters: {}), [
      1,
      2,
      3,
    ]);
    expect(JobModel.fromJson(job).description, 'Change filter');
    expect(JobModel.fromJson(job).toJson()['scheduledAt'], job['scheduledAt']);
    final stock = InventoryItemModel.fromJson({
      'sku': 'A',
      'unitPricePaise': '123',
      'adjustments': [
        {'delta': -2, 'adjustedAt': '2026-01-01'},
      ],
    });
    expect(stock.partNumber, 'A');
    expect(stock.adjustments.single.quantityDelta, -2);
    expect(stock.toJson()['unitPricePaise'], 123);
    final invoice = InvoiceModel.fromJson(bill);
    expect(invoice.items.single.totalPaise, '20000');
    expect(invoice.payments.single.paymentMethod, 'UPI');
    expect(invoice.subtotalPaise, 20000);
    expect(invoice.balancePaise, 5500);
    final memo = InvoiceModel.fromJson({
      ...bill,
      'totalPaise': '1000000',
      'lineItems': [
        {
          'description': 'Water purifier',
          'quantity': 1,
          'unitRatePaise': '1050000',
          'lineTotalPaise': '1050000',
        },
      ],
      'payments': [
        {'type': 'ADVANCE', 'amountPaise': '100000', 'method': 'UPI'},
      ],
      'paidAmountPaise': '100000',
      'discountPaise': '50000',
      'taxAmountPaise': '0',
      'receiptSnapshot': {
        'customerName': 'ગ્રાહક શ્રી કૃષ્ણ ક્ષત્રિય',
        'settings': {'upiId': 'fixture@demo', 'payee': 'Test Store'},
      },
    });
    expect(memo.subtotalPaise, 1050000);
    expect(memo.advance, 100000);
    expect(memo.balancePaise, 900000);
    expect(memo.paymentUri, contains('am=9000.00'));
    expect(memo.paymentUri, contains('pn=Test%20Store'));
    expect(
      InvoiceModel.fromJson({
        ...bill,
        'totalPaise': '0',
        'paidAmountPaise': '0',
        'receiptSnapshot': memo.snapshot,
      }).paymentUri,
      isNull,
    );
    final local = await PdfReceiptGenerator.generate(
      invoice: memo,
      businessName: 'Sterling Water Solutions',
      gu: true,
    );
    expect(String.fromCharCodes(local.take(4)), '%PDF');
    final waEn = PdfReceiptGenerator.whatsappMessage(
      invoice: memo,
      businessName: 'Sterling Water Solutions',
      gu: false,
    );
    expect(waEn, contains('REC-00001'));
    expect(waEn, contains('fixture@demo'));
    expect(waEn, contains('9,000'));
    final waGu = PdfReceiptGenerator.whatsappMessage(
      invoice: memo,
      businessName: 'Sterling Water Solutions',
      gu: true,
    );
    expect(waGu, contains('રસીદ'));
    expect(waGu, contains('fixture@demo'));
    expect(enStrings.keys.toSet(), equals(guStrings.keys.toSet()));
    if (const bool.fromEnvironment('CAPTURE')) {
      File('build/gujarati.pdf').writeAsBytesSync(local);
    }
    final bytes = await PdfReceiptGenerator.generate(
      invoice: invoice,
      businessName: 'Sterling RO',
    );
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    if (const bool.fromEnvironment('CAPTURE')) {
      File('build/sample.pdf').writeAsBytesSync(bytes);
    }
  });
  test(
    'cached profile and Gujarati survive a new provider container',
    () async {
      await StorageService.saveUserProfile(
        id: 'u',
        name: 'Ravi',
        email: 'r@example.org',
        role: 'TECHNICIAN',
        businessId: 'one',
        businessName: 'Water',
      );
      await StorageService.saveTokens(
        accessToken: 'test',
        refreshToken: 'test',
      );
      await StorageService.setLanguage('gu');
      final c = ProviderContainer();
      addTearDown(c.dispose);
      c.read(localeProvider);
      await c.read(authProvider.notifier).restored;
      expect(c.read(authProvider).isTechnician, isTrue);
      expect(c.read(localeProvider).languageCode, 'gu');
      await StorageService.clearSession();
    },
  );
  testWidgets('session expiry redirects from dashboard to login', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(FixtureClient()),
        authProvider.overrideWith(() => SignedIn('OWNER')),
      ],
    );
    addTearDown(container.dispose);
    final router = container.read(routerProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SterlingROApp(),
      ),
    );
    router.go('/dashboard');
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/dashboard');
    container.read(authProvider.notifier).handleSessionExpired();
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/login');
    expect(find.text('Session expired. Please log in again.'), findsOneWidget);
  });
  const capture = bool.fromEnvironment('CAPTURE');
  if (Platform.isWindows && File('C:/Windows/Fonts/Nirmala.ttc').existsSync()) {
    setUpAll(() async {
      for (final font in ['Ahem', 'Roboto']) {
        final loader = FontLoader(font)
          ..addFont(
            Future.value(
              ByteData.sublistView(
                File('C:/Windows/Fonts/Nirmala.ttc').readAsBytesSync(),
              ),
            ),
          );
        await loader.load();
      }
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
    });
  }
  for (final lang in ['en', 'gu']) {
    for (final role in ['OWNER', 'TECHNICIAN']) {
      testWidgets('compact routes $lang $role', (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final container = ProviderContainer(
          overrides: [
            apiClientProvider.overrideWithValue(FixtureClient()),
            authProvider.overrideWith(() => SignedIn(role)),
          ],
        );
        addTearDown(container.dispose);
        final router = container.read(routerProvider);
        final key = GlobalKey();
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: RepaintBoundary(key: key, child: const SterlingROApp()),
          ),
        );
        await tester.pumpAndSettle();
        await container.read(localeProvider.notifier).setLocale(lang);
        for (final path in [
          '/dashboard',
          '/jobs',
          '/jobs/job12345',
          '/customers',
          '/customers/customer',
          '/ro-units/unit',
          '/settings',
          if (role == 'OWNER') ...[
            '/login',
            '/register',
            '/jobs/create?customerId=customer',
            '/jobs/calendar',
            '/customers/create',
            '/customers/customer/edit',
            '/ro-units/create?customerId=customer',
            '/ro-units/unit/edit?customerId=customer',
            '/technicians',
            '/technicians/create',
            '/amc',
            '/amc/contract',
            '/amc/create?customerId=customer',
            '/invoices',
            '/invoices/create',
            '/invoices/invoice',
            '/reminders',
            '/reminders/create',
            '/more',
          ],
        ]) {
          router.go(path);
          await tester.pumpAndSettle();
          expect(find.byType(ErrorWidget), findsNothing, reason: path);
          if (capture) {
            await tester.runAsync(() async {
              final image =
                  await (key.currentContext!.findRenderObject()!
                          as RenderRepaintBoundary)
                      .toImage();
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              File(
                'build/$role-$lang${path.split('?').first.replaceAll('/', '-')}.png',
              ).writeAsBytesSync(bytes!.buffer.asUint8List());
              image.dispose();
            });
          }
        }
      });
    }
  }
  testWidgets('technician UI hides owner controls and blocks owner routes', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(FixtureClient()),
        authProvider.overrideWith(() => SignedIn('TECHNICIAN')),
      ],
    );
    addTearDown(container.dispose);
    final router = container.read(routerProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SterlingROApp(),
      ),
    );
    await container.read(localeProvider.notifier).setLocale('en');
    await tester.pumpAndSettle();
    expect(find.text('Billing'), findsNothing);
    expect(find.text('More'), findsNothing);
    expect(find.text('Customers'), findsOneWidget);
    for (final blocked in [
      '/invoices',
      '/invoices/create',
      '/invoices/invoice',
      '/more',
      '/technicians',
      '/technicians/create',
      '/amc',
      '/amc/contract',
      '/reminders',
      '/reminders/new',
      '/jobs/create',
      '/jobs/calendar',
      '/customers/create',
      '/customers/customer/edit',
      '/ro-units/create?customerId=customer',
      '/ro-units/unit/edit?customerId=customer',
    ]) {
      router.go(blocked);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        '/dashboard',
        reason: 'Expected $blocked to redirect technician to /dashboard',
      );
    }
    router.go('/customers');
    await tester.pumpAndSettle();
    expect(find.text('Ravi Patel'), findsOneWidget);
    expect(find.text('Add Customer'), findsNothing);
    expect(find.byIcon(Icons.archive_outlined), findsNothing);
    router.go('/customers/customer');
    await tester.pumpAndSettle();
    expect(find.text('AMC and outstanding payments'), findsNothing);
    expect(find.text('Schedule job'), findsNothing);
    expect(find.text('Add address'), findsNothing);
    expect(find.byIcon(Icons.near_me_outlined), findsNothing);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    router.go('/ro-units/unit');
    await tester.pumpAndSettle();
    expect(find.text('Schedule Service for this Unit'), findsNothing);
    expect(find.byIcon(Icons.archive_outlined), findsNothing);
  });
}

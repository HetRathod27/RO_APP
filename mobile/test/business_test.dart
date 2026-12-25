import 'package:sterling_ro/features/ro_units/presentation/model_thumbnail.dart';
import 'package:sterling_ro/features/reports/field_reports.dart';
import 'package:sterling_ro/core/storage/secure_storage_service.dart';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:dio/dio.dart';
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
import 'package:sterling_ro/features/amc/providers/amc_provider.dart';
import 'package:sterling_ro/features/auth/providers/auth_provider.dart';
import 'package:sterling_ro/features/auth/models/user_model.dart';
import 'package:sterling_ro/features/billing/models/invoice_model.dart';
import 'package:sterling_ro/features/billing/presentation/widgets/pdf_receipt_generator.dart';
import 'package:sterling_ro/features/billing/providers/billing_provider.dart';
import 'package:sterling_ro/features/customers/presentation/customer_picker.dart';
import 'package:sterling_ro/features/customers/providers/customers_provider.dart';
import 'package:sterling_ro/features/inventory/models/inventory_item_model.dart';
import 'package:sterling_ro/features/jobs/models/job_model.dart';
import 'package:sterling_ro/features/jobs/providers/jobs_provider.dart';
import 'package:sterling_ro/features/reminders/providers/reminders_provider.dart';
import 'package:sterling_ro/features/ro_units/models/ro_unit_model.dart';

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
    CancelToken? cancelToken,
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
      '/jobs': queryParameters?['technicianId'] == 'member'
          ? {
              'items': [
                if (queryParameters?['schedule'] == 'open') job,
                if (queryParameters?['status'] == 'COMPLETED')
                  {
                    ...job,
                    'id': 'done',
                    'status': 'COMPLETED',
                    'issueDescription': 'Clean tank',
                  },
              ],
              'meta': {'pages': 1},
            }
          : [job],
      '/jobs/job12345': job,
      '/customers': [customer],
      '/customers/customer': customer,
      '/ro-units': [unit],
      '/ro-units/unit': unit,
      '/technicians': [],
      '/technicians/member': {
        'id': 'member',
        'user': {'name': 'Field technician', 'email': 'field@example.org'},
      },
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

class _InstallationClient extends FixtureClient {
  Map? saved;
  String? endpoint;
  static const shop = {'id': 'shop', 'label': 'Shop', 'lines': 'Market Road'};
  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    if (path == '/customers/customer') {
      return {
        ...customer,
        'addresses': [
          {'id': 'home', 'label': 'Home'},
          shop,
        ],
      };
    }
    if (path == '/ro-units/unit') return {...unit, 'addressId': 'shop'};
    if (path == '/ro-units') {
      return [
        {...unit, 'addressId': 'shop'},
      ];
    }
    if (path == '/catalogue/models') return [];
    if (path == '/jobs/job12345') {
      return {
        ...job,
        'status': 'IN_PROGRESS',
        'kind': 'INSTALLATION',
        'installationSite': shop,
        'installationModels': [
          {
            'id': 'prime',
            'name': 'Prime',
            'active': true,
            'referenceThumbnail':
                'iVBORw0KGgoAAAANSUhEUgAAAAoAAAAKCAYAAACNMs+9AAAAFUlEQVR42mNk+M9Qz0AEYBxVSF+FAAhKDveksOjmAAAAAElFTkSuQmCC',
          },
        ],
        if (saved != null) ...{
          'roUnitId': 'new',
          'roUnit': {...unit, 'site': shop, 'photos': []},
        },
      };
    }
    return super.get(path, queryParameters: queryParameters);
  }

  @override
  Future<dynamic> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    endpoint = path;
    saved = data as Map;
    if (path == '/jobs') return job;
    return {...unit, 'id': 'new'};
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
  testWidgets('GPS off offers Settings and then clears the notice', (
    tester,
  ) async {
    const channel = MethodChannel('flutter.baseflow.com/geolocator');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'isLocationServiceEnabled');
      return false;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () => captureAddressGps(
                  context,
                  ref,
                  customerId: 'c',
                  addressId: 'a',
                ),
                child: const Text('GPS'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('GPS'));
    await tester.pumpAndSettle();
    expect(find.text('Turn on device GPS and try again.'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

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
  test(
    'a secure read started before logout cannot repopulate the session',
    () async {
      await StorageService.clearSession();
      FlutterSecureStorage.setMockInitialValues({
        'auth_access_token': 'fixture',
      });
      final pending = StorageService.getAccessToken();
      final logout = StorageService.clearSession();
      expect(await pending, isNull);
      await logout;
      expect(await StorageService.getAccessToken(), isNull);
    },
  );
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
      await StorageService.setLanguage('en');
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
    expect(find.text('Please sign in again.'), findsOneWidget);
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
  for (final role in ['OWNER', 'TECHNICIAN']) {
    testWidgets('wide navigation and return to phone tabs for $role', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1280, 900);
      addTearDown(tester.view.reset);
      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(FixtureClient()),
          authProvider.overrideWith(() => SignedIn(role)),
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
      expect(find.byType(BottomNavigationBar), findsNothing);
      expect(
        find.text('Billing'),
        role == 'OWNER' ? findsOneWidget : findsNothing,
      );
      await tester.tap(find.widgetWithText(ListTile, 'Customers'));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/customers');
      tester.view.physicalSize = const Size(360, 800);
      await tester.pumpAndSettle();
      expect(find.byType(BottomNavigationBar), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, '/customers');
      expect(tester.takeException(), isNull);
    });
  }
  for (final lang in ['en', 'gu']) {
    for (final role in ['OWNER', 'TECHNICIAN']) {
      for (final scale in [1.0, 1.3]) {
        testWidgets('compact routes $lang $role at $scale', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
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
              '/technicians/member',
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
            expect(tester.takeException(), isNull, reason: path);
            expect(find.byType(ErrorWidget), findsNothing, reason: path);
            if (path == '/login' && lang == 'en') {
              expect(find.text('Register a business'), findsOneWidget);
              expect(
                find.textContaining('your owner gave you'),
                findsOneWidget,
              );
            }
            if (path == '/invoices/invoice') {
              expect(find.byIcon(Icons.share_outlined), findsOneWidget);
              expect(find.byIcon(Icons.share_rounded), findsNothing);
            }
            if (path == '/ro-units/unit') {
              expect(find.byIcon(Icons.photo_library_outlined), findsOneWidget);
              expect(find.byIcon(Icons.photo_camera_outlined), findsNothing);
            }
            if (path == '/technicians' && lang == 'en') {
              expect(find.text('Add Technician'), findsOneWidget);
            }
            if (path == '/technicians/create' && lang == 'en') {
              final password = find.byType(EditableText).last;
              expect(tester.widget<EditableText>(password).obscureText, isTrue);
              for (final action in ['Show password', 'Hide password']) {
                final toggle = find.byTooltip(action);
                await tester.ensureVisible(toggle);
                await tester.tap(toggle);
                await tester.pumpAndSettle();
                expect(
                  tester.widget<EditableText>(password).obscureText,
                  action == 'Hide password',
                );
              }
            }
            if (path == '/technicians/member') {
              expect(find.text('Field technician'), findsOneWidget);
              expect(find.textContaining('Change filter'), findsOneWidget);
              expect(find.textContaining('Clean tank'), findsOneWidget);
            }
            if (path == '/jobs/job12345' && lang == 'en') {
              expect(find.text('Parts Consumed on Job'), findsNothing);
            }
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
  }
  for (final role in ['OWNER', 'TECHNICIAN']) {
    testWidgets('installation address and registration $role', (tester) async {
      final client = _InstallationClient();
      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(client),
          authProvider.overrideWith(() => SignedIn(role)),
        ],
      );
      addTearDown(container.dispose);
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = container.read(routerProvider);
      final key = GlobalKey();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: RepaintBoundary(key: key, child: const SterlingROApp()),
        ),
      );
      await container.read(localeProvider.notifier).setLocale('en');
      await tester.pumpAndSettle();
      Future<void> tap(String text) async {
        final target = find.text(text).last;
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      if (role == 'OWNER') {
        router.push('/ro-units/create?customerId=customer&replacesId=unit');
        await tester.pumpAndSettle();
        expect(find.text('Shop · Market Road').hitTestable(), findsOneWidget);
      } else {
        router.go('/jobs/job12345');
        await tester.pumpAndSettle();
        await tap('Register product');
        expect(find.textContaining('Market Road'), findsOneWidget);
        expect(find.text('Manage models'), findsNothing);
        expect(find.text('Replacing a machine'), findsNothing);
        await tap('Blue');
        await tap('RO model');
        expect(find.byType(ModelThumbnail).hitTestable(), findsWidgets);
        await tap('Prime');
        expect(find.byType(ModelThumbnail).hitTestable(), findsOneWidget);
      }
      if (capture) {
        await tester.runAsync(() async {
          final image =
              await (key.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary)
                  .toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File(
            'build/installation-$role.png',
          ).writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      await tap('Save product');
      expect(client.saved?['addressId'], 'shop');
      expect(client.saved?['customerId'], 'customer');
      if (role == 'OWNER') {
        expect(client.saved?['replacesId'], 'unit');
        expect(client.endpoint, '/ro-units');
        router.push('/jobs/create?customerId=customer');
        await tester.pumpAndSettle();
        await tap('Service');
        await tap('Installation');
        await tap('Installation address');
        await tap('Shop · Market Road');
        await tester.enterText(find.byType(TextField).last, 'Install');
        final submit = find.descendant(
          of: find.byType(Form),
          matching: find.text('Schedule Service Job'),
        );
        await tester.ensureVisible(submit);
        await tester.pumpAndSettle();
        await tester.tap(submit);
        await tester.pumpAndSettle();
        expect(client.endpoint, '/jobs');
        expect(client.saved?['installationAddressId'], 'shop');
        expect(client.saved?['roUnitId'], isNull);
      } else {
        expect(client.endpoint, '/ro-units/installation/job12345');
        expect(client.saved?['roModelId'], 'prime');
        expect(
          find.text('Add a product photo to complete installation.'),
          findsOneWidget,
        );
      }
    });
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
    expect(find.text('Assigned Work'), findsOneWidget);
    for (final blocked in [
      '/invoices',
      '/invoices/create',
      '/invoices/invoice',
      '/more',
      '/technicians',
      '/technicians/create',
      '/technicians/member',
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
  testWidgets(
    'owner dashboard metrics open exact filtered lists, show 5 quick actions, preserve tab state, and avoid redundant summary GETs',
    (tester) async {
      final nowUtc = DateTime.now().toUtc();
      final expiringEnd = nowUtc
          .add(const Duration(days: 10))
          .toIso8601String();
      final dueToday = nowUtc.toIso8601String();
      final futureDue = nowUtc.add(const Duration(days: 10)).toIso8601String();
      int summaryCalls = 0;

      final client = _DashboardFixtureClient(
        onSummary: () => summaryCalls++,
        expiringEnd: expiringEnd,
        dueToday: dueToday,
        futureDue: futureDue,
      );

      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(client),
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
      await container.read(localeProvider.notifier).setLocale('en');
      await tester.pumpAndSettle();

      // Owner bottom nav has exact 5 tabs and no Inventory
      for (final tab in ['Home', 'Customers', 'Services', 'Billing', 'More']) {
        expect(find.text(tab), findsOneWidget);
      }
      expect(find.text('Inventory'), findsNothing);

      expect(find.text('Scheduled'), findsOneWidget);
      // All 5 Quick Actions present on Owner Home
      expect(find.text('Add Customer'), findsOneWidget);
      expect(find.text('Schedule Job'), findsOneWidget);
      expect(find.text('Nearby Customers'), findsOneWidget);
      expect(find.text('New receipt'), findsOneWidget);
      expect(find.text('Record Income'), findsOneWidget);
      expect(summaryCalls, 1);

      // Tab switch preserves customer search and avoids redundant summary GETs
      await tester.tap(find.text('Customers').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Ravi');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Billing').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Home').last);
      await tester.pumpAndSettle();
      expect(summaryCalls, 1);
      await tester.tap(find.text('Customers').last);
      await tester.pumpAndSettle();
      expect(container.read(customerSearchQueryProvider), 'Ravi');
      expect(find.text('Ravi'), findsWidgets);

      // Return Home and verify Pending services -> filtered open jobs
      await tester.tap(find.text('Home').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Pending services'));
      await tester.tap(find.text('Pending services'));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/jobs');
      expect(container.read(jobStatusFilterProvider), 'OPEN');
      expect(find.text('Open install'), findsOneWidget);
      expect(find.text('Completed task'), findsNothing);

      // Return Home and verify Outstanding -> filtered outstanding invoices
      await tester.tap(find.text('Home').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Outstanding'));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/invoices');
      expect(container.read(invoiceFilterProvider), 'OUTSTANDING');
      expect(find.text('REC-00001'), findsOneWidget);
      expect(find.text('REC-PAID'), findsNothing);

      // Return Home and verify Reminders due -> filtered DUE reminders
      await tester.tap(find.text('Home').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Reminders due'));
      await tester.tap(find.text('Reminders due'));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/reminders');
      expect(container.read(reminderFilterStatusProvider), 'DUE');
      expect(find.text('Call Ravi'), findsOneWidget);
      expect(find.text('Future reminder'), findsNothing);

      // Return Home and verify AMC ending in 30 days -> filtered EXPIRING AMC
      router.pop();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('AMC ending in 30 days'));
      await tester.tap(find.text('AMC ending in 30 days'));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/amc');
      expect(container.read(amcFilterProvider), 'EXPIRING');
      expect(find.text('Ravi Patel'), findsOneWidget);
      expect(find.text('Far Customer'), findsNothing);

      // Verify Record Income quick action opens dialog and submits
      router.pop();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Record Income'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Record Income'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Verify logout clears persisted search and filters
      await container.read(authProvider.notifier).logout();
      await tester.pumpAndSettle();
      expect(container.read(customerSearchQueryProvider), '');
      expect(container.read(jobStatusFilterProvider), isNull);
      expect(container.read(invoiceFilterProvider), isNull);
      expect(container.read(amcFilterProvider), isNull);
      expect(container.read(reminderFilterStatusProvider), isNull);
    },
  );
  testWidgets(
    'customer profile shows direct actions, last service, owner balance, and separates active vs previous machines',
    (tester) async {
      final client = _CustomerV2Client();
      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(client),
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
      await container.read(localeProvider.notifier).setLocale('en');
      await tester.pumpAndSettle();

      router.go('/customers/customer');
      await tester.pumpAndSettle();

      expect(find.text('WhatsApp'), findsOneWidget);
      expect(find.text('Show location'), findsOneWidget);
      expect(find.text('Create bill'), findsOneWidget);
      expect(find.textContaining('Last service:'), findsOneWidget);
      expect(find.text('Last service: Today'), findsOneWidget);
      expect(find.textContaining('Outstanding: ₹55.00'), findsOneWidget);
      expect(find.textContaining('Active AMC: 1'), findsOneWidget);
      expect(find.textContaining('22.3000, 70.8000'), findsOneWidget);
      expect(find.textContaining('± 12 m'), findsOneWidget);
      expect(find.text('Previous machines (1)'), findsOneWidget);

      final editPayload = ROUnitModel(
        id: 'u1',
        customerId: 'customer',
        brand: 'Sterling',
        category: 'RO',
        status: 'INACTIVE',
        addressId: 'site-1',
        roModelId: 'model-1',
        color: 'White',
      ).toJson();
      expect(editPayload['status'], 'INACTIVE');
      expect(editPayload['color'], 'White');
      expect(editPayload['addressId'], 'site-1');
    },
  );

  test(
    'outdated customer search cancels its in-flight token on update',
    () async {
      CancelToken? firstToken;
      var calls = 0;
      final client = _CancelCaptureClient(
        onGet: (token) async {
          calls++;
          firstToken ??= token;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return [customer];
        },
      );
      final container = ProviderContainer(
        overrides: [apiClientProvider.overrideWithValue(client)],
      );
      addTearDown(container.dispose);

      container.read(customerSearchQueryProvider.notifier).setQuery('first');
      final sub = container.listen(customersListProvider, (_, __) {});
      addTearDown(sub.close);
      await Future<void>.delayed(const Duration(milliseconds: 270));
      expect(calls, 1);
      expect(firstToken?.isCancelled, isFalse);

      container.read(customerSearchQueryProvider.notifier).setQuery('second');
      expect(firstToken?.isCancelled, isTrue);
    },
  );

  test('picker cancels the pending search when its query changes', () async {
    CancelToken? firstToken;
    final started = Completer<void>();
    var calls = 0;
    final client = _CancelCaptureClient(
      onGet: (token) async {
        calls++;
        firstToken ??= token;
        started.complete();
        await token!.whenCancel;
        return [customer];
      },
    );
    final container = ProviderContainer(
      overrides: [apiClientProvider.overrideWithValue(client)],
    );
    addTearDown(container.dispose);

    final first = customerSearchPageProvider(('first', 1));
    final sub = container.listen(first, (_, __) {});

    await started.future;
    expect(calls, 1);
    expect(firstToken?.isCancelled, isFalse);

    final next = container.listen(
      customerSearchPageProvider(('second', 1)),
      (_, __) {},
    );
    addTearDown(next.close);
    sub.close();
    await container.pump();
    expect(firstToken?.isCancelled, isTrue);
  });
  test(
    'refresh after a payment skips reads started during the write',
    () async {
      final api = ApiClient();
      final writing = Completer<void>();
      final reading = Completer<void>();
      final commit = Completer<void>();
      final release = Completer<void>();
      var reads = 0;
      api.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) async {
            if (options.method == 'POST') {
              writing.complete();
              await commit.future;
            } else if (++reads == 1) {
              reading.complete();
              await release.future;
              handler.resolve(Response(requestOptions: options, data: 'old'));
              return;
            }
            handler.resolve(Response(requestOptions: options, data: 'current'));
          },
        ),
      );
      final payment = api.post(
        '/invoices/1/payments',
        data: {'amountPaise': 100},
      );
      await writing.future;
      final stale = api.get('/invoices/1');
      await reading.future;
      expect(api.get('/invoices/1'), same(stale));
      commit.complete();
      await payment;
      final fresh = api.get('/invoices/1');
      release.complete();
      expect(await stale, 'old');
      expect(await fresh, 'current');
      expect(reads, 2);
    },
  );

  testWidgets(
    'picker restores a missing selection and can browse older customers',
    (tester) async {
      String? selected;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(_PagedClient()),
            authProvider.overrideWith(() => SignedIn('OWNER')),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: CustomerPicker(
                value: 'customer',
                onChanged: (id) => selected = id,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Ravi Patel'), findsOneWidget);
      await tester.tap(find.byTooltip('Search all customers'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Older customer'));
      await tester.pumpAndSettle();
      expect(selected, 'older');
    },
  );
}

class _PagedClient extends FixtureClient {
  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    if (path == '/customers/customer') return customer;
    if (path == '/customers') {
      if (queryParameters?['page'] == 2) {
        return [
          {...customer, 'id': 'older', 'name': 'Older customer'},
        ];
      }
      return List.generate(
        customerPageSize,
        (i) => {...customer, 'id': 'sample-$i', 'name': 'Name $i'},
      );
    }
    throw StateError(path);
  }
}

class _CancelCaptureClient extends ApiClient {
  final Future<dynamic> Function(CancelToken? token) onGet;
  _CancelCaptureClient({required this.onGet});

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) => onGet(cancelToken);
}

class _DashboardFixtureClient extends ApiClient {
  final VoidCallback onSummary;
  final String expiringEnd;
  final String dueToday;
  final String futureDue;

  _DashboardFixtureClient({
    required this.onSummary,
    required this.expiringEnd,
    required this.dueToday,
    required this.futureDue,
  });

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    final openJob = {
      ...job,
      'id': 'job-open',
      'issueDescription': 'Open install',
      'kind': 'INSTALLATION',
      'status': 'SCHEDULED',
      'scheduledAt': dueToday,
    };
    final doneJob = {
      ...job,
      'id': 'job-done',
      'issueDescription': 'Completed task',
      'status': 'COMPLETED',
      'scheduledAt': dueToday,
    };
    final paidBill = {
      ...bill,
      'id': 'inv-paid',
      'receiptNumber': 'REC-PAID',
      'totalPaise': '10000',
      'paidAmountPaise': '10000',
      'status': 'PAID',
    };
    final expiringAmc = {
      'id': 'contract-exp',
      'customer': customer,
      'customerId': 'customer',
      'status': 'ACTIVE',
      'totalVisitsAllowed': 3,
      'startDate': '2026-01-01',
      'endDate': expiringEnd,
    };
    final laterAmc = {
      'id': 'contract-later',
      'customer': {'id': 'c2', 'name': 'Far Customer', 'phone': '9876500000'},
      'customerId': 'c2',
      'status': 'ACTIVE',
      'totalVisitsAllowed': 3,
      'startDate': '2026-01-01',
      'endDate': '2028-01-01',
    };

    if (path == '/reports/summary') {
      onSummary();
      return {
        'overview': {
          'installations': 1,
          'todayServices': 0,
          'todayVisits': 1,
          'overdueVisits': 0,
          'followUps': 1,
          'expiring': 1,
          'recentVisits': [openJob],
        },
        'jobs': {
          'total': 2,
          'byStatus': {'SCHEDULED': 1, 'COMPLETED': 1},
        },
        'financial': {'totalOutstandingPaise': '5500'},
      };
    }
    if (path == '/jobs') return [openJob, doneJob];
    if (path == '/customers') return [customer];
    if (path == '/invoices') return [bill, paidBill];
    if (path == '/reminders') {
      return [
        {
          'id': 'rem-due',
          'title': 'Call Ravi',
          'dueDate': dueToday,
          'status': 'PENDING',
        },
        {
          'id': 'rem-future',
          'title': 'Future reminder',
          'dueDate': futureDue,
          'status': 'PENDING',
        },
      ];
    }
    if (path == '/amc') return [expiringAmc, laterAmc];
    throw StateError(path);
  }

  @override
  Future<dynamic> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async => {'ok': true};
}

class _CustomerV2Client extends ApiClient {
  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    final completedJob = {
      ...job,
      'id': 'job-done-1',
      'status': 'COMPLETED',
      'kind': 'SERVICE',
      'scheduledAt': DateTime.now()
          .toUtc()
          .subtract(const Duration(days: 2))
          .toIso8601String(),
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    };
    final activeUnit = {
      'id': 'unit-active',
      'customerId': 'customer',
      'category': 'RO',
      'brand': 'Sterling',
      'model': 'Prime',
      'color': 'Black',
      'status': 'ACTIVE',
      'customer': customer,
    };
    final replacedUnit = {
      'id': 'unit-old',
      'customerId': 'customer',
      'category': 'SOLAR',
      'brand': 'Sterling',
      'capacityLitres': 150,
      'status': 'REPLACED',
      'replacedByProductId': 'unit-active',
      'customer': customer,
    };
    if (path == '/reports/summary') {
      return {
        'overview': {'todayVisits': 0, 'overdueVisits': 0, 'followUps': 0},
        'jobs': {'total': 1},
        'financial': {'totalOutstandingPaise': '5500'},
      };
    }
    if (path == '/customers/customer') {
      return {
        ...customer,
        'addresses': [
          {
            'id': 'site-1',
            'label': 'Home',
            'lines': 'Ring Road',
            'city': 'Surat',
            'latitude': 22.3,
            'longitude': 70.8,
            'accuracyMeters': 12,
          },
        ],
        'invoices': [bill],
        'amcContracts': [
          {'id': 'amc-1', 'status': 'ACTIVE'},
        ],
        'serviceJobs': [completedJob],
      };
    }
    if (path == '/ro-units') return [activeUnit, replacedUnit];
    throw StateError(path);
  }
}

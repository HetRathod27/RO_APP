import 'dart:io';
import 'package:sterling_ro/core/storage/secure_storage_service.dart';
import 'package:sterling_ro/features/settings/presentation/settings_screen.dart';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sterling_ro/app/localization/app_localization.dart';
import 'package:sterling_ro/app/localization/locale_provider.dart';
import 'package:sterling_ro/core/network/api_client.dart';
import 'package:sterling_ro/features/auth/models/user_model.dart';
import 'package:sterling_ro/features/auth/providers/auth_provider.dart';
import 'package:sterling_ro/features/billing/models/invoice_model.dart';
import 'package:sterling_ro/features/billing/presentation/create_invoice_screen.dart';
import 'package:sterling_ro/features/billing/presentation/invoice_detail_screen.dart';
import 'package:sterling_ro/features/billing/presentation/widgets/pdf_receipt_generator.dart';
import 'package:sterling_ro/features/billing/presentation/widgets/record_payment_dialog.dart';

class _BillingFixtureClient extends ApiClient {
  final List<Map<String, dynamic>> posts = [];

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    if (path == '/customers') {
      return [
        {
          'id': 'cust-1',
          'name': 'જુનેદભાઈ સાનીયા',
          'phone': '9537012727',
          'address': 'આશ્રય વસાહટ, ગોંડલ રોડ, રાજકોટ',
          'referenceSource': 'Existing customer referral',
          'referrerName': 'V.D.',
        },
      ];
    }
    if (path == '/jobs') {
      return [
        {
          'id': 'job-1',
          'customerId': 'cust-1',
          'serviceType': 'INSTALLATION',
          'kind': 'INSTALLATION',
          'issueDescription': 'ST Kainet Black Installation',
          'status': 'COMPLETED',
        },
      ];
    }
    if (path == '/invoices/income') {
      return [
        {
          'id': 'inc-1',
          'customerId': 'cust-1',
          'jobId': 'job-1',
          'type': 'SERVICE_INCOME',
          'method': 'CASH',
          'amountPaise': '50000',
        },
      ];
    }
    if (path == '/invoices/inv-open') {
      return _sampleInvoiceJson(paidPaise: '100000', status: 'PARTIALLY_PAID');
    }
    if (path == '/invoices/inv-paid') {
      return _sampleInvoiceJson(paidPaise: '1050000', status: 'PAID');
    }
    throw StateError('Unhandled GET $path');
  }

  @override
  Future<dynamic> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    posts.add({'path': path, 'data': Map<String, dynamic>.from(data as Map)});
    if (path == '/invoices') {
      return _sampleInvoiceJson(paidPaise: '50000', status: 'PARTIALLY_PAID')
        ..['id'] = 'inv-created'
        ..['receiptNumber'] = 'REC-QA-00012';
    }
    if (path.endsWith('/payments')) {
      return {'ok': true};
    }
    throw StateError('Unhandled POST $path');
  }
}

Map<String, dynamic> _sampleInvoiceJson({
  required String paidPaise,
  required String status,
}) {
  return {
    'id': 'inv-open',
    'customerId': 'cust-1',
    'serviceJobId': 'job-1',
    'receiptNumber': 'REC-DEMO-00501',
    'issueDate': '2026-10-26T06:00:00.000Z',
    'subtotalPaise': '1050000',
    'discountPaise': '50000',
    'taxAmountPaise': '50000',
    'totalPaise': '1050000',
    'paidAmountPaise': paidPaise,
    'status': status,
    'customer': {
      'id': 'cust-1',
      'name': 'જુનેદભાઈ સાનીયા',
      'phone': '9537012727',
      'address': 'આશ્રય વસાહટ ર્વા.ગોટ, ખોડિયારનગર, ગોંડલ રોડ, રાજકોટ-360004',
    },
    'receiptSnapshot': {
      'businessName': 'Sterling Water Solutions',
      'customerName': 'જુનેદભાઈ સાનીયા',
      'phone': '9537012727',
      'address': 'આશ્રય વસાહટ ર્વા.ગોટ, ખોડિયારનગર, ગોંડલ રોડ, રાજકોટ-360004',
      'reference': 'V.D.',
      'serviceType': 'INSTALLATION',
      'taxPercentBps': 500,
      'product': {
        'brand': 'Sterling',
        'category': 'RO',
        'model': 'ST Kainet',
        'color': 'Black',
        'serialNumber': 'SN-501',
      },
      'components': {
        'PUMP': 'STP405M011',
        'MEMBRANE': 'TW-150',
        'ALK_B12': '9.7',
        'SMPS': 'CP',
        'EXTERNAL_FILTER': '2 NOS.',
        'COVER': false,
        'OPENER': true,
        'TDS': 'RML 45',
      },
      'settings': {
        'upiId': 'fixture@okbank',
        'payee': 'Sterling Water Solutions',
        'reviewUrl': 'https://g.page/r/sterling-qa/review',
        'address':
            'Samrat Industrial Area, Street No. 20, Gondal Road, Rajkot-360004',
        'phones': '98258 00001, 70486 00002',
        'signature': 'Authorized Signatory',
        'terms':
            '1) Warranty 1 year on product, 2 years on motor. 2) Physical damage and rubber/electrical burn excluded.',
      },
    },
    'lineItems': [
      {
        'description': 'ST Kainet Black',
        'quantity': 1,
        'unitRatePaise': '1050000',
        'lineTotalPaise': '1050000',
      },
    ],
    'payments': [
      {
        'id': 'pay-adv',
        'type': 'ADVANCE',
        'method': 'CASH',
        'amountPaise': '100000',
        'createdAt': '2026-10-26T05:30:00.000Z',
      },
      if (paidPaise == '1050000')
        {
          'id': 'pay-bal',
          'type': 'RECEIPT',
          'method': 'UPI',
          'amountPaise': '950000',
          'notes': 'UPI-REF-501',
          'createdAt': '2026-10-26T07:00:00.000Z',
        },
    ],
  };
}

class _ReceiptClient extends ApiClient {
  final saved = {
    'address': 'Main Road',
    'phones': '9876543201',
    'upiId': 'fixture@bank',
    'payee': 'Test Shop',
    'reviewUrl': 'https://g.page/r/test/review',
    'signature': 'QA Signer',
    'terms': 'Test terms',
  };
  Map? lastPatch;

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async => {
    'id': 'biz-1',
    'name': 'Sterling Water Solutions',
    'receiptSettings': saved,
  };
  @override
  Future<dynamic> patch(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    lastPatch = data as Map;
    saved.addAll(Map<String, String>.from(data));
    return get(path);
  }
}

class _SignedInOwner extends AuthNotifier {
  @override
  AuthState build() => AuthState(
    isAuthenticated: true,
    user: UserModel(
      id: 'owner-1',
      email: 'owner@example.org',
      name: 'QA Owner',
      role: 'OWNER',
      businessId: 'biz-1',
      businessName: 'Sterling Water Solutions',
    ),
  );
}

Widget _wrapRouter(ApiClient client, GoRouter router, {String locale = 'en'}) {
  return ProviderScope(
    overrides: [
      apiClientProvider.overrideWithValue(client),
      authProvider.overrideWith(() => _SignedInOwner()),
    ],
    child: Consumer(
      builder: (context, ref, _) {
        final activeLocale = ref.watch(localeProvider);
        if (activeLocale.languageCode != locale && locale == 'gu') {
          Future.microtask(
            () => ref.read(localeProvider.notifier).setLocale('gu'),
          );
        }
        return MaterialApp.router(
          locale: activeLocale,
          localizationsDelegates: const [
            AppLocalization.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en'), Locale('gu')],
          routerConfig: router,
        );
      },
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
    });
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await StorageService.setLanguage('en');
  });

  for (final language in ['en', 'gu']) {
    testWidgets(
      'Receipt settings $language keep Save visible and submit only changes',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 740);
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final client = _ReceiptClient();
        final router = GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => const SettingsScreen()),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(_wrapRouter(client, router, locale: language));
        await tester.pumpAndSettle();
        Future<void> open() async {
          await tester.tap(find.byIcon(Icons.receipt_long_outlined));
          await tester.pumpAndSettle();
        }

        await open();
        final save = find.byIcon(Icons.save_outlined).hitTestable();
        expect(save, findsOneWidget);
        final fields = find.byType(TextFormField);
        expect(fields, findsNWidgets(8));
        await tester.ensureVisible(fields.at(3));
        await tester.enterText(fields.at(3), 'bad');
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(client.lastPatch, isNull);
        await tester.enterText(fields.at(3), 'fixture@bank');
        await tester.ensureVisible(fields.last);
        await tester.enterText(fields.last, 'નવી શરતો');
        await tester.pumpAndSettle();
        expect(save, findsOneWidget);
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(client.lastPatch, {'terms': 'નવી શરતો'});
        await open();
        expect(
          tester
              .widgetList<TextFormField>(fields)
              .map((f) => f.controller!.text),
          ['Sterling Water Solutions', ...client.saved.values],
        );
      },
    );
  }

  late Future<Map<String, dynamic>?> paymentResult;
  Future<void> openPayment(
    WidgetTester tester, {
    required int total,
    required int paid,
    required List<Map<String, dynamic>> payments,
  }) async {
    final invoice = InvoiceModel.fromJson({
      'totalPaise': total,
      'paidAmountPaise': paid,
      'payments': payments,
    });
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    paymentResult = RecordPaymentDialog.show(
      context: tester.element(find.byType(Scaffold)),
      invoice: invoice,
    );
    await tester.pumpAndSettle();
  }

  final amount = find.byType(TextFormField).first;
  String amountText(WidgetTester tester) =>
      tester.widget<TextFormField>(amount).controller!.text;

  for (final mode in ['Refund', 'Correction']) {
    testWidgets('$mode uses the remaining ₹60 and rejects ₹60.01', (
      tester,
    ) async {
      await openPayment(
        tester,
        total: 25000,
        paid: 6000,
        payments: [
          {'id': 'cash', 'amountPaise': 10000},
          {
            'id': 'r',
            'amountPaise': -3000,
            'referencePaymentId': 'cash',
            'type': 'REFUND',
          },
          {
            'id': 'c',
            'amountPaise': -1000,
            'referencePaymentId': 'cash',
            'type': 'CORRECTION',
          },
        ],
      );
      expect(amountText(tester), '190.00');
      await tester.tap(find.text(mode));
      await tester.pumpAndSettle();
      expect(amountText(tester), '60.00');
      final submit = find.widgetWithText(ElevatedButton, 'Record $mode');
      await tester.enterText(amount, '60.01');
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Max refundable ₹60.00'), findsOneWidget);
      await tester.enterText(amount, '60.00');
      await tester.tap(submit);
      await tester.pumpAndSettle();
      final entry = await paymentResult;
      expect(entry?['amountPaise'], -6000);
      expect(entry?['type'], mode.toUpperCase());
      expect(entry?['referencePaymentId'], 'cash');
    });
  }

  testWidgets(
    'Paid receipt skips exhausted payments and updates the selected limit',
    (tester) async {
      await openPayment(
        tester,
        total: 8001,
        paid: 8001,
        payments: [
          {'id': 'spent', 'amountPaise': 5000},
          {'id': 'refund', 'amountPaise': -5000, 'referencePaymentId': 'spent'},
          {'id': 'first', 'amountPaise': 6000},
          {'id': 'second', 'amountPaise': 2001},
        ],
      );
      expect(amountText(tester), '60.00');
      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('₹20.01').last);
      await tester.pumpAndSettle();
      expect(amountText(tester), '20.01');
      await tester.enterText(amount, '10');
      await tester.tap(find.text('Correction'));
      await tester.pumpAndSettle();
      expect(amountText(tester), '20.01');
    },
  );

  testWidgets(
    'CreateInvoiceScreen links unallocated job income without duplicating and computes integer-paise discount & tax %',
    (tester) async {
      final client = _BillingFixtureClient();
      final router = GoRouter(
        initialLocation: '/invoices/create',
        routes: [
          GoRoute(
            path: '/invoices/create',
            builder: (_, _) => const CreateInvoiceScreen(
              initialCustomerId: 'cust-1',
              initialServiceJobId: 'job-1',
            ),
          ),
          GoRoute(
            path: '/invoices/:id',
            builder: (_, s) =>
                InvoiceDetailScreen(invoiceId: s.pathParameters['id']!),
          ),
        ],
      );

      await tester.pumpWidget(_wrapRouter(client, router));
      await tester.pumpAndSettle();

      // Existing unallocated ₹500 service income is surfaced for the linked job
      expect(find.textContaining('₹500.00'), findsWidgets);

      final fields = find.byType(TextField);
      // Field order: Item #1 desc [0], qty [1], rate [2]; scroll down for Discount & Tax %
      await tester.enterText(fields.at(0), 'RO Service & Filter');
      await tester.enterText(fields.at(1), '1');
      await tester.enterText(fields.at(2), '1050.00');
      await tester.drag(find.byType(ListView), const Offset(0, -450));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, '0').first,
        '50.00',
      );
      await tester.enterText(find.widgetWithText(TextField, '0').last, '5');
      await tester.pumpAndSettle();

      // Subtotal 1050 - discount 50 = 1000 + 5% tax (50) = 1050 total, balance 550 after 500 income
      expect(find.text('₹1,050.00'), findsWidgets);
      expect(find.text('₹550.00'), findsOneWidget);

      final submitBtn = find.text('Create receipt');
      await tester.scrollUntilVisible(
        submitBtn,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      final posted = client.posts.singleWhere((p) => p['path'] == '/invoices');
      expect(posted['data']['serviceJobId'], 'job-1');
      expect(posted['data']['discountPaise'], 5000);
      expect(posted['data']['taxPercentBps'], 500);
      expect(posted['data']['taxAmountPaise'], 5000);
    },
  );

  testWidgets(
    'InvoiceDetailScreen shows product/components/QRs when unpaid, omits UPI QR when paid, and submits CORRECTION ledger entries',
    (tester) async {
      final client = _BillingFixtureClient();
      final router = GoRouter(
        initialLocation: '/invoices/inv-open',
        routes: [
          GoRoute(
            path: '/invoices/:id',
            builder: (_, s) =>
                InvoiceDetailScreen(invoiceId: s.pathParameters['id']!),
          ),
        ],
      );

      await tester.pumpWidget(_wrapRouter(client, router));
      await tester.pumpAndSettle();

      expect(find.text('REC-DEMO-00501'), findsOneWidget);
      expect(find.textContaining('V.D.'), findsOneWidget);
      expect(find.textContaining('ST Kainet • Black'), findsOneWidget);
      expect(find.textContaining('STP405M011'), findsOneWidget);
      expect(find.text('UPI Payment'), findsOneWidget);
      expect(find.text('Review us'), findsOneWidget);

      // Open Record Payment dialog and switch to Correction mode
      final payBtn = find.text('Record Payment');
      await tester.ensureVisible(payBtn);
      await tester.tap(payBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Correction'));
      await tester.pumpAndSettle();

      final dialogFields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(dialogFields.at(0), '100.00');
      await tester.enterText(dialogFields.at(1), 'Rate adjustment');
      await tester.tap(
        find.widgetWithText(ElevatedButton, 'Record Correction'),
      );
      await tester.pumpAndSettle();

      final paymentPost = client.posts.last;
      expect(paymentPost['path'], '/invoices/inv-open/payments');
      expect(paymentPost['data']['type'], 'CORRECTION');
      expect(paymentPost['data']['amountPaise'], -10000);
      expect(paymentPost['data']['referencePaymentId'], 'pay-adv');

      // Paid receipt hides UPI Payment QR and displays Paid in full
      router.go('/invoices/inv-paid');
      await tester.pumpAndSettle();
      expect(
        find.text('Paid in full — no UPI payment request.'),
        findsOneWidget,
      );
      expect(find.text('UPI Payment'), findsNothing);
      expect(find.text('Review us'), findsOneWidget);
    },
  );

  test(
    'receipt name follows the issued business and only exact Sterling aliases change',
    () {
      InvoiceModel sample(String? issued) {
        final data = _sampleInvoiceJson(paidPaise: '0', status: 'UNPAID');
        data['receiptSnapshot'] = {
          ...data['receiptSnapshot'] as Map,
          'businessName': issued,
        };
        return InvoiceModel.fromJson(data);
      }

      for (final legacy in [
        'Sterling',
        ' Sterling RO ',
        'STERLING RO MANAGEMENT',
        'Sterling Water Solution',
      ]) {
        final invoice = sample(legacy);
        expect(
          invoice.receiptBusinessName('Current'),
          'Sterling Water Solutions',
        );
        expect(invoice.snapshot['businessName'], legacy);
        for (final gu in [true, false]) {
          expect(
            PdfReceiptGenerator.whatsappMessage(
              invoice: invoice,
              businessName: 'Current',
              gu: gu,
            ),
            contains('Sterling Water Solutions'),
          );
        }
      }
      expect(
        sample('Sterling RO Services').receiptBusinessName('Sterling'),
        'Sterling RO Services',
      );
      expect(
        sample('Other Store').receiptBusinessName('Renamed Store'),
        'Other Store',
      );
      expect(sample('  ').receiptBusinessName('અમદાવાદ વોટર'), 'અમદાવાદ વોટર');
      expect(
        sample(null).receiptBusinessName('Sterling RO'),
        'Sterling Water Solutions',
      );
    },
  );

  test(
    'PDF generator renders EN, multi-page GU long text, and paid zero-QR receipts cleanly',
    () async {
      final legacy = _sampleInvoiceJson(
        paidPaise: '100000',
        status: 'PARTIALLY_PAID',
      );
      (legacy['receiptSnapshot'] as Map)['businessName'] = 'Sterling RO';
      final openInvoice = InvoiceModel.fromJson(legacy);
      expect(openInvoice.paymentUri, contains('am=9500.00'));
      expect(openInvoice.paymentUri, contains('pa=fixture%40okbank'));

      final paidInvoice = InvoiceModel.fromJson(
        _sampleInvoiceJson(paidPaise: '1050000', status: 'PAID'),
      );
      expect(paidInvoice.balancePaise, 0);
      expect(paidInvoice.paymentUri, isNull);

      final enBytes = await PdfReceiptGenerator.generate(
        invoice: openInvoice,
        businessName: 'Sterling Water Solutions',
        gu: false,
      );
      expect(String.fromCharCodes(enBytes.take(4)), '%PDF');

      final longGuJson = _sampleInvoiceJson(
        paidPaise: '100000',
        status: 'PARTIALLY_PAID',
      );
      (longGuJson['receiptSnapshot'] as Map)['businessName'] =
          'Sterling RO Management';
      (longGuJson['receiptSnapshot'] as Map<String, dynamic>)['customerName'] =
          'શ્રીમતી કમળાબેન રમેશભાઈ પટેલ - લાંબા ગ્રાહક નામ અને શાખા ચકાસણી (રાજકોટ પશ્ચિમ)';
      (longGuJson['receiptSnapshot'] as Map<String, dynamic>)['address'] =
          'પ્લોટ નં. ૧૦૮, આશ્રય વસાહટ સોસાયટી, બીજો માળ,\nખોડિયારનગર મેઈન રોડ, ગોંડલ હાઈવે પાસે,\nરાજકોટ - ૩૬૦૦૦૪, ગુજરાત';
      longGuJson['lineItems'] = [
        for (int i = 1; i <= 32; i++)
          {
            'description':
                'આર.ઓ. મેમ્બ્રેન અને ફિલ્ટર સર્વિસ કિટ #$i (ST Kainet)',
            'quantity': 1,
            'unitRatePaise': i <= 30 ? '32500' : '37500',
            'lineTotalPaise': i <= 30 ? '32500' : '37500',
          },
      ];
      final guLong = InvoiceModel.fromJson(longGuJson);
      expect(
        (longGuJson['lineItems'] as List).fold<int>(
          0,
          (total, row) => total + int.parse(row['lineTotalPaise']),
        ),
        guLong.subtotalPaise,
      );
      final guMultiBytes = await PdfReceiptGenerator.generate(
        invoice: guLong,
        businessName: 'Sterling Water Solutions',
        gu: true,
      );
      expect(String.fromCharCodes(guMultiBytes.take(4)), '%PDF');

      final paidBytes = await PdfReceiptGenerator.generate(
        invoice: paidInvoice,
        businessName: 'Sterling Water Solutions',
        gu: false,
      );
      expect(String.fromCharCodes(paidBytes.take(4)), '%PDF');

      if (const bool.fromEnvironment('CAPTURE_BILL_PDF')) {
        Directory('build/qa-pdfs').createSync(recursive: true);
        File('build/qa-pdfs/en_memo.pdf').writeAsBytesSync(enBytes);
        File('build/qa-pdfs/gu_multipage.pdf').writeAsBytesSync(guMultiBytes);
        File('build/qa-pdfs/paid_zero.pdf').writeAsBytesSync(paidBytes);
      }
    },
  );
}

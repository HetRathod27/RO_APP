import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sterling_ro/core/errors/api_exception.dart';
import 'package:sterling_ro/core/utils/phone_validator.dart';
import 'package:sterling_ro/features/auth/providers/auth_provider.dart';
import 'package:sterling_ro/features/customers/data/address_lookup.dart';
import 'package:sterling_ro/features/customers/presentation/address_form.dart';
import 'package:sterling_ro/features/customers/providers/customers_provider.dart';
import 'business_test.dart' show FixtureClient, SignedIn;
import 'package:dio/dio.dart' show CancelToken;

class _Denied extends FixtureClient {
  _Denied(this.code);
  final int code;
  int reads = 0;
  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    reads++;
    throw ApiException(
      statusCode: code,
      code: 'DENIED',
      message: 'Unavailable',
    );
  }
}

void main() {
  for (final status in [401, 403, 404]) {
    testWidgets('customer $status ends after one request', (tester) async {
      final client = _Denied(status);
      final scope = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(client),
          authProvider.overrideWith(() => SignedIn('TECHNICIAN')),
        ],
      );
      addTearDown(scope.dispose);
      final provider = customerDetailProvider('denied');
      scope.listen(provider, (_, _) {});
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(scope.read(provider).isLoading, isFalse);
      expect(scope.read(provider).hasError, isTrue);
      expect(client.reads, 1);
    });
  }

  test('Gujarati digits and partial reverse-geocoding results', () {
    expect(PhoneValidator.clean('+૯૧ ૯૮૭૬૫-૪૩૨૧૦'), '9876543210');
    const result = {
      'features': [
        {
          'properties': {
            'village': 'ગામ',
            'district': 'વિસ્તાર',
            'street': 'શેરી',
            'postcode': 'invalid',
          },
        },
      ],
    };
    expect(addressSuggestion(result, separateArea: true), {
      'city': 'ગામ',
      'lines': 'શેરી',
      'area': 'વિસ્તાર',
    });
    expect(addressSuggestion(result, separateArea: false), {
      'city': 'ગામ',
      'lines': 'શેરી, વિસ્તાર',
    });
    expect(addressSuggestion({}, separateArea: true), isEmpty);
  });

  testWidgets('server rejection appears inline and clears after editing', (
    tester,
  ) async {
    final fields = CustomerFields();
    addTearDown(fields.dispose);
    fields['lines'].text = 'Road';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Form(
              key: fields.key,
              child: AddressFields(fields, additional: true),
            ),
          ),
        ),
      ),
    );
    expect(fields.validate(), isTrue);
    expect(
      fields.serverErrors(
        ApiException.fromResponse(400, {
          'details': ['lines invalid'],
        }),
      ),
      isTrue,
    );
    await tester.pump();
    expect(find.text('Check this value'), findsOneWidget);
    fields['lines'].text = 'નવું સરનામું';
    expect(fields.validate(), isTrue);
    await tester.pump();
    expect(find.text('Check this value'), findsNothing);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sterling_ro/app/router/app_router.dart';
import 'package:sterling_ro/features/customers/providers/customers_provider.dart';
import 'package:sterling_ro/features/customers/models/customer_model.dart';
import 'package:sterling_ro/features/ro_units/providers/ro_units_provider.dart';
import 'package:sterling_ro/features/ro_units/models/ro_unit_model.dart';
import 'package:sterling_ro/features/auth/providers/auth_provider.dart';
import 'package:sterling_ro/features/auth/models/user_model.dart';

void main() {
  testWidgets(
    'GoRouter navigation to /customers/9e4e1d53 with real data shape',
    (WidgetTester tester) async {
      final rawCustomerJson = {
        "id": "9e4e1d53-e800-4521-b354-0b0191a508e9",
        "businessId": "45cfd999-6281-4945-af09-efff8c5f703c",
        "name": "Rajesh Patel",
        "phone": "9876500001",
        "address": "tapan 112 behind onlu dosa rajkot",
        "notes": null,
        "isArchived": false,
        "createdAt": "2026-11-02T09:39:49.741Z",
        "updatedAt": "2026-11-02T09:39:49.741Z",
        "roUnits": [],
        "serviceJobs": [],
        "amcContracts": [],
      };

      final customer = CustomerModel.fromJson(rawCustomerJson);

      final container = ProviderContainer(
        overrides: [
          customerDetailProvider(
            customer.id,
          ).overrideWith((ref) => Future.value(customer)),
          customersListProvider.overrideWith((ref) => Future.value([customer])),
          roUnitsByCustomerProvider(
            customer.id,
          ).overrideWith((ref) => Future.value(<ROUnitModel>[])),
          authProvider.overrideWith(() => FakeAuthNotifier()),
        ],
      );

      final router = container.read(routerProvider);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );

      await tester.pump();
      router.go('/customers');
      await tester.pumpAndSettle();

      expect(find.text('Rajesh Patel'), findsOneWidget);

      // Tap on card
      await tester.tap(find.text('Rajesh Patel'));
      await tester.pumpAndSettle();

      expect(find.text('Customer Details'), findsOneWidget);
      expect(find.text('tapan 112 behind onlu dosa rajkot'), findsOneWidget);
      expect(find.text('+91 9876500001'), findsOneWidget);
    },
  );
}

class FakeAuthNotifier extends AuthNotifier {
  @override
  AuthState build() {
    return AuthState(
      isAuthenticated: true,
      user: UserModel(
        id: 'user-1',
        name: 'Owner',
        email: 'owner@test.com',
        role: 'OWNER',
        businessId: 'biz-1',
        businessName: 'Sterling RO',
      ),
    );
  }
}

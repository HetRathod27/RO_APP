import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sterling_ro/app/app.dart';

void main() {
  testWidgets('SterlingROApp smoke test mounts root application', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: SterlingROApp(),
      ),
    );

    // Initial frame builds MaterialApp.router and splash screen
    await tester.pump();
    expect(find.byType(MaterialApp), findsOneWidget);

    // Advance fake clock past splash delay to resolve pending timer
    await tester.pump(const Duration(milliseconds: 1300));
  });
}

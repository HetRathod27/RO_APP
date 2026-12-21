import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sterling_ro/features/reports/breakdowns.dart';

void main() {
  for (final gu in [false, true]) {
    testWidgets('Month chart scroll and selection at 320dp, Gujarati $gu', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      DateTime? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
              child: ListView(
                children: [
                  ReportGroups(
                    gu: gu,
                    onMonth: (day) => selected = day,
                    rows: [
                      {
                        'section': 'sales',
                        'label': 'SERVICE',
                        'value': '123456789',
                      },
                      for (int month = 1; month <= 12; month++)
                        {
                          'section': 'months',
                          'label': '2025-${month.toString().padLeft(2, '0')}',
                          'value': '${month * 1000}',
                        },
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      final title = find.text(gu ? 'માસિક વેચાણ' : 'Monthly sales');
      await tester.tap(title);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.drag(find.text('25/02'), const Offset(-1100, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('25/12'));
      expect(selected, DateTime(2025, 12));
      await tester.tap(title);
      await tester.pumpAndSettle();
      await tester.tap(title);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}

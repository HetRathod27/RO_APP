import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/utils/currency_formatter.dart';

const headings = <String, (String, String)>{
  'sales': ('Product sales and service revenue', 'ઉત્પાદન વેચાણ અને સેવા આવક'),
  'months': ('Monthly sales', 'માસિક વેચાણ'),
  'incomeType': ('Billed by visit type', 'મુલાકાત મુજબ વેચાણ'),
  'revenue': ('Billed by product', 'ઉત્પાદન મુજબ વેચાણ'),
  'installed': ('Installations', 'ઇન્સ્ટોલેશન'),
  'base': ('Active products today', 'હાલનાં ઉત્પાદનો'),
  'models': ('RO models', 'આરઓ મોડલ'),
  'colors': ('RO colours', 'આરઓ રંગ'),
  'solar': ('Solar capacity', 'સોલાર ક્ષમતા'),
  'geyser': ('Geyser types', 'ગીઝરના પ્રકાર'),
  'jobs': ('Visit status', 'મુલાકાતની સ્થિતિ'),
  'summary': ('Service visits', 'સર્વિસ મુલાકાત'),
  'repairs': ('Common repair activities', 'સમારકામનાં સામાન્ય કાર્યો'),
  'activities': ('Work performed', 'કરેલ કામ'),
  'workload': ('Visits by technician', 'ટેકનિશિયન મુજબ મુલાકાત'),
  'completed': ('Completed by technician', 'ટેકનિશિયને પૂર્ણ કરેલ'),
  'customers': ('Customers', 'ગ્રાહકો'),
  'sources': ('How customers found us', 'ગ્રાહક સંદર્ભ'),
  'areas': ('New customers by area', 'વિસ્તાર મુજબ નવા ગ્રાહકો'),
};
const labels = <String, (String, String)>{
  '—': ('Unspecified', 'વિગત ઉપલબ્ધ નથી'),
  'PRODUCT': ('Product sales', 'ઉત્પાદન વેચાણ'),
  'UNCLASSIFIED': ('Other receipts', 'અન્ય રસીદો'),
  'GAP': ('Last service over 6 months ago', 'છેલ્લી સર્વિસને ૬ મહિનાથી વધુ'),
  'REPEAT': ('Repeat visits', 'ફરી મુલાકાત'),
  'AMC': ('AMC visits used', 'વપરાયેલી AMC મુલાકાત'),
  'NEW': ('New', 'નવા'),
  'RETURNING': ('Returning', 'ફરી આવેલા'),
  'SOLAR': ('Solar', 'સોલાર'),
  'GEYSER': ('Geyser', 'ગીઝર'),
  'GAS': ('Gas', 'ગેસ'),
  'ELECTRIC': ('Electric', 'ઇલેક્ટ્રિક'),
  'SERVICE': ('Service', 'સર્વિસ'),
  'INSTALLATION': ('Installation', 'ઇન્સ્ટોલેશન'),
  'REPAIR': ('Repair', 'રિપેર'),
  'PENDING': ('Pending', 'બાકી'),
  'SCHEDULED': ('Scheduled', 'નક્કી થયેલ'),
  'ASSIGNED': ('Assigned', 'સોંપેલ'),
  'IN_PROGRESS': ('In progress', 'ચાલુ'),
  'COMPLETED': ('Completed', 'પૂર્ણ'),
  'CANCELLED': ('Cancelled', 'રદ'),
  'RESCHEDULE_REQUIRED': ('Reschedule', 'ફરી સમય નક્કી કરો'),
};

class ReportGroups extends StatelessWidget {
  final List rows;
  final bool gu;
  final ValueChanged<DateTime>? onMonth;
  const ReportGroups({
    super.key,
    required this.rows,
    required this.gu,
    this.onMonth,
  });
  String text((String, String) pair) => gu ? pair.$2 : pair.$1;
  @override
  Widget build(BuildContext context) {
    final bySection = <String, List<Map>>{};
    for (final row in rows.whereType<Map>()) {
      bySection.putIfAbsent(row['section'], () => []).add(row);
    }
    return Column(
      children: [
        for (final item in headings.entries)
          ExpansionTile(
            initiallyExpanded: item.key == 'sales',
            key: PageStorageKey(item.key),
            title: Text(text(item.value)),
            children: [section(context, item.key, bySection[item.key] ?? [])],
          ),
      ],
    );
  }

  Widget section(BuildContext context, String name, List<Map> data) {
    if (data.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          gu ? 'આ સમયગાળામાં કોઈ નોંધ નથી' : 'No records for these dates',
        ),
      );
    }
    final monetary = [
      'months',
      'incomeType',
      'revenue',
      'sales',
    ].contains(name);
    final values = data
        .map((row) => int.parse(row['value'].toString()))
        .toList();
    final highest = values.fold<int>(1, math.max);
    final theme = Theme.of(context).colorScheme;
    final palette = [
      theme.primary,
      theme.tertiary,
      theme.secondary,
      theme.outline,
    ];
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          if (name == 'months')
            LayoutBuilder(
              builder: (context, box) {
                final width = math.max(box.maxWidth, values.length * 92.0);
                return SingleChildScrollView(
                  key: const PageStorageKey('month-scroll'),
                  primary: false,
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: width,
                    child: Column(
                      children: [
                        SizedBox(
                          width: width,
                          height: 128,
                          child: CustomPaint(
                            painter: _Chart(values, palette, false),
                          ),
                        ),
                        Row(
                          children: [
                            for (final row in data)
                              Expanded(
                                child: TextButton(
                                  onPressed: onMonth == null
                                      ? null
                                      : () => onMonth!(
                                          DateTime.parse("${row['label']}-01"),
                                        ),
                                  child: Text(
                                    row['label']
                                        .toString()
                                        .substring(2)
                                        .replaceFirst('-', '/'),
                                    maxLines: 1,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          if (name == 'base')
            SizedBox(
              width: double.infinity,
              height: 144,
              child: CustomPaint(painter: _Chart(values, palette, true)),
            ),
          for (final (i, row) in data.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      if (name == 'base')
                        Icon(
                          Icons.circle,
                          size: 16,
                          color: palette[i % palette.length],
                        ),
                      Expanded(
                        child: Text(
                          text(
                            labels[row['label']] ??
                                (
                                  row['label'].toString(),
                                  row['label'].toString(),
                                ),
                          ),
                        ),
                      ),
                      Flexible(
                        child: Text(
                          monetary
                              ? CurrencyFormatter.formatPaise(values[i])
                              : values[i].toString(),
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
                  if (name != 'base' && name != 'months')
                    LinearProgressIndicator(
                      value: (values[i] / highest).clamp(0, 1),
                      minHeight: 6,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Chart extends CustomPainter {
  final List<int> values;
  final List<Color> palette;
  final bool donut;
  _Chart(this.values, this.palette, this.donut);
  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint();
    if (donut) {
      final total = values.fold<int>(0, (a, b) => a + b);
      if (total <= 0) return;
      double angle = -math.pi / 2;
      for (final (i, n) in values.indexed) {
        final sweep = n * 2 * math.pi / total;
        canvas.drawArc(
          Rect.fromCircle(
            center: size.center(Offset.zero),
            radius: size.shortestSide * .38,
          ),
          angle,
          sweep,
          false,
          pen
            ..style = PaintingStyle.stroke
            ..strokeWidth = 18
            ..color = palette[i % palette.length],
        );
        angle += sweep;
      }
    } else {
      final width = size.width / values.length;
      final peak = values.fold<int>(1, math.max);
      Offset? last;
      for (final (i, n) in values.indexed) {
        final point = Offset(
          (i + .5) * width,
          size.height - 4 - (size.height - 10) * n / peak,
        );
        canvas.drawRect(
          Rect.fromLTRB(
            point.dx - width * .3,
            point.dy,
            point.dx + width * .3,
            size.height,
          ),
          pen..color = palette.first.withAlpha(65),
        );
        pen.color = palette.first;
        if (last != null) canvas.drawLine(last, point, pen..strokeWidth = 2);
        canvas.drawCircle(point, 3, pen);
        last = point;
      }
    }
  }

  @override
  bool shouldRepaint(_Chart old) =>
      old.values != values || old.palette != palette;
}

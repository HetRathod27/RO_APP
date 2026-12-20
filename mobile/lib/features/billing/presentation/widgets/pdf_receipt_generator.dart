import 'dart:ui' as ui;
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../models/invoice_model.dart';

class PdfReceiptGenerator {
  static String whatsappMessage({
    required InvoiceModel invoice,
    required String businessName,
    bool gu = false,
  }) {
    final snap = invoice.snapshot;
    final store = snap['businessName']?.toString() ?? businessName;
    final customer = snap['customerName']?.toString() ?? invoice.customerName;
    final money = CurrencyFormatter.formatPaise;
    final upi = invoice.setting('upiId');
    final review = invoice.setting('reviewUrl');
    final lines = <String>[
      if (customer != null && customer.trim().isNotEmpty)
        gu ? 'નમસ્તે $customer,' : 'Hello $customer,',
      gu
          ? '$store — રસીદ નં. ${invoice.invoiceNumber}'
          : '$store — Receipt ${invoice.invoiceNumber}',
      gu
          ? 'કુલ રકમ: ${money(invoice.totalPaise)}'
          : 'Total: ${money(invoice.totalPaise)}',
      if (invoice.balancePaise > 0)
        gu
            ? 'બાકી રકમ: ${money(invoice.balancePaise)}'
            : 'Balance due: ${money(invoice.balancePaise)}',
      if (invoice.balancePaise > 0 && upi.isNotEmpty)
        gu
            ? 'UPI ID: $upi (રકમ ${money(invoice.balancePaise)})'
            : 'UPI ID: $upi (Amount ${money(invoice.balancePaise)})',
      if (review.isNotEmpty)
        gu
            ? 'અમારી સેવા માટે અભિપ્રાય આપો: $review'
            : 'Please review our service: $review',
      gu ? 'આભાર.' : 'Thank you for your business.',
    ];
    return lines.join('\n');
  }

  static Future<void> shareReceipt({
    required InvoiceModel invoice,
    required String businessName,
    bool gu = false,
  }) async {
    final bytes = await generate(
      invoice: invoice,
      businessName: businessName,
      gu: gu,
    );
    final message = whatsappMessage(
      invoice: invoice,
      businessName: businessName,
      gu: gu,
    );
    try {
      final safe = invoice.invoiceNumber.replaceAll(
        RegExp(r'[^a-zA-Z0-9_-]'),
        '_',
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              mimeType: 'application/pdf',
              name: 'Receipt_$safe.pdf',
            ),
          ],
          text: message,
          subject: '${invoice.invoiceNumber} - $businessName',
        ),
      );
      return;
    } catch (_) {
      final rawPhone =
          (invoice.snapshot['phone'] ?? invoice.customerPhone ?? '').toString();
      final digits = rawPhone.replaceAll(RegExp(r'\D'), '');
      if (digits.length >= 10) {
        final ten = digits.substring(digits.length - 10);
        await launchUrl(
          Uri.https('wa.me', '/91$ten', {'text': message}),
          mode: LaunchMode.externalApplication,
        );
        return;
      }
      rethrow;
    }
  }

  static Future<void> printOrShareReceipt({
    required InvoiceModel invoice,
    required String businessName,
    bool gu = false,
  }) async {
    final bytes = await generate(
      invoice: invoice,
      businessName: businessName,
      gu: gu,
    );
    await Printing.layoutPdf(
      onLayout: (_) async => bytes,
      name: 'Receipt_${invoice.invoiceNumber}.pdf',
    );
  }

  static Future<Uint8List> generate({
    required InvoiceModel invoice,
    required String businessName,
    bool gu = false,
  }) async {
    await (_font ??= (FontLoader(
      'Receipt',
    )..addFont(rootBundle.load('assets/fonts/NotoSansGujarati.ttf'))).load());
    final doc = pw.Document();
    final snap = invoice.snapshot;
    final money = CurrencyFormatter.formatPaise;
    String label(String en, String local) => gu ? local : en;
    final rows = <pw.Widget>[];
    Future<void> line(
      String text, {
      double size = 11,
      double width = 520,
    }) async {
      if (text.trim().isEmpty) return;
      rows.add(await _render(text, width, size));
      rows.add(pw.SizedBox(height: 4));
    }

    await line(snap['businessName']?.toString() ?? businessName, size: 19);
    await line(invoice.setting('address'));
    await line(invoice.setting('phones'));
    await line(
      "${label('Service and sales receipt', 'સર્વિસ અને વેચાણ રસીદ')}   ${invoice.invoiceNumber}    ${DateFormatter.formatDate(invoice.createdAt)}",
      size: 13,
    );
    await line(
      [
        snap['customerName'] ?? invoice.customerName,
        snap['phone'] ?? invoice.customerPhone,
      ].whereType<String>().join('   '),
      size: 13,
    );
    await line((snap['address'] ?? invoice.customerAddress ?? '').toString());
    if ((snap['reference'] ?? '') != '') {
      await line("${label('Ref.', 'સંદર્ભ')}  ${snap['reference']}");
    }
    final table = <pw.TableRow>[];
    Future<void> row(List<String> cells, {bool heading = false}) async {
      const widths = [24.0, 228.0, 42.0, 82.0, 94.0];
      final images = await Future.wait([
        for (int i = 0; i < 5; i++) _render(cells[i], widths[i], 10),
      ]);
      table.add(
        pw.TableRow(
          repeat: heading,
          decoration: heading
              ? const pw.BoxDecoration(color: PdfColors.teal50)
              : null,
          children: images
              .map(
                (e) =>
                    pw.Padding(padding: const pw.EdgeInsets.all(4), child: e),
              )
              .toList(),
        ),
      );
    }

    await row(
      gu
          ? ['નં.', 'વિગત', 'નંગ', 'ભાવ', 'રકમ']
          : ['No.', 'Particulars', 'Qty', 'Rate', 'Amount'],
      heading: true,
    );
    for (final e in invoice.items.indexed) {
      final item = e.$2;
      await row([
        '${e.$1 + 1}',
        item.description,
        item.quantity.toString(),
        money(item.unitRatePaise),
        money(item.totalPaise),
      ]);
    }
    rows.add(
      pw.Table(
        border: pw.TableBorder.all(width: .4, color: PdfColors.blueGrey200),
        children: table,
      ),
    );
    rows.add(pw.SizedBox(height: 10));
    final parts = snap['components'] as Map? ?? {};
    for (final entry in parts.entries) {
      final value = entry.value.toString();
      final title =
          const {
            'PUMP': 'Pump No.',
            'MEMBRANE': 'Membrane No.',
            'ALK_B12': 'Alk. B12 No.',
            'EXTERNAL_FILTER': 'External Filter No.',
            'SMPS': 'SMPS No.',
            'COVER': 'Cover',
            'OPENER': 'Opener',
            'TDS': 'TDS',
          }[entry.key] ??
          entry.key;
      await line(
        '$title   ${value == 'true'
            ? '[x]'
            : value == 'false'
            ? '[ ]'
            : value}',
      );
    }
    final totals = {
      label('Subtotal', 'પેટા સરવાળો'): invoice.subtotalPaise,
      label('Discount', 'ડિસ્કાઉન્ટ'): invoice.discountPaise,
      if (invoice.taxPaise != '0')
        label('Tax', 'કર'): int.parse(invoice.taxPaise),
      label('Grand total', 'કુલ રકમ'): int.parse(invoice.totalPaise),
      label('Advance', 'અગાઉ મળેલ'): invoice.advance,
      label('Other payments, net', 'અન્ય ચોખ્ખી ચુકવણી'):
          int.parse(invoice.paidAmountPaise) - invoice.advance,
      label('Balance due', 'બાકી રકમ'): invoice.balancePaise,
    };
    for (final e in totals.entries) {
      rows.add(
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.end,
          children: [
            await _render(e.key, 156, 11),
            await _render(money(e.value), 128, 11),
          ],
        ),
      );
    }
    await line(
      invoice.payments.map((e) => e.paymentMethod).toSet().join(' / '),
    );
    final codes = <pw.Widget>[];
    for (final code in [invoice.paymentUri, invoice.setting('reviewUrl')]) {
      if (code == null || code.isEmpty) continue;
      codes.add(
        pw.Column(
          children: [
            pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(),
              data: code,
              width: 88,
              height: 88,
            ),
            pw.SizedBox(height: 8),
            await _render(
              code == invoice.paymentUri
                  ? "${invoice.setting('upiId')}  ${money(invoice.balancePaise)}"
                  : label('Review us', 'અભિપ્રાય આપો'),
              232,
              10,
            ),
          ],
        ),
      );
    }
    if (codes.isNotEmpty) {
      rows.add(
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 14),
          child: pw.Row(children: codes),
        ),
      );
    }
    await line(invoice.setting('terms'), size: 9);
    await line(label('Thank you for your business.', 'આભાર.'), size: 12);
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (_) => rows,
      ),
    );
    return doc.save();
  }

  static Future<void>? _font;
  // Shape Indic text with Flutter before embedding it in a printable PDF.
  static Future<pw.Widget> _render(
    String value,
    double width,
    double size,
  ) async {
    final builder =
        ui.ParagraphBuilder(
            ui.ParagraphStyle(
              fontFamily: 'Receipt',
              fontSize: size * 3,
              height: 1.45,
            ),
          )
          ..pushStyle(ui.TextStyle(color: const ui.Color(0xff103148)))
          ..addText(value);
    final paragraph = builder.build()
      ..layout(ui.ParagraphConstraints(width: width * 3));
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawParagraph(paragraph, ui.Offset.zero);
    final picture = recorder.endRecording();
    final height = paragraph.height.ceil() + 3;
    final image = await picture.toImage((width * 3).ceil(), height);
    picture.dispose();
    paragraph.dispose();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return pw.Image(
      pw.MemoryImage(bytes!.buffer.asUint8List()),
      width: width,
      height: height / 3,
    );
  }
}

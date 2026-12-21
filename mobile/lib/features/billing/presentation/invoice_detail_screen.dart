import '../../customers/providers/customers_provider.dart';
import '../../jobs/providers/jobs_provider.dart';
import '../../../app/localization/app_localization.dart';
import 'package:sterling_ro/features/dashboard/providers/dashboard_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/widgets.dart' show Barcode, BarcodeBar;
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/status_badge.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/invoice_model.dart';
import '../providers/billing_provider.dart';
import 'widgets/record_payment_dialog.dart';
import 'widgets/pdf_receipt_generator.dart';

class InvoiceDetailScreen extends ConsumerStatefulWidget {
  final String invoiceId;

  const InvoiceDetailScreen({super.key, required this.invoiceId});

  @override
  ConsumerState<InvoiceDetailScreen> createState() =>
      _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends ConsumerState<InvoiceDetailScreen> {
  bool? _shareGuOverride;

  Future<void> _handleRecordPayment(
    BuildContext context,
    InvoiceModel invoice,
  ) async {
    final result = await RecordPaymentDialog.show(
      context: context,
      invoice: invoice,
    );
    if (result != null) {
      try {
        await ref
            .read(billingRepositoryProvider)
            .recordPayment(
              widget.invoiceId,
              amountPaise: result['amountPaise'] as int,
              paymentMethod: result['paymentMethod'] as String,
              type: result['type'] as String?,
              referencePaymentId: result['referencePaymentId'] as String?,
              notes: result['notes'] as String?,
            );
        ref.invalidate(invoiceDetailProvider(widget.invoiceId));
        ref.invalidate(invoiceListProvider);
        ref.invalidate(customerDetailProvider(invoice.customerId));
        final jobId = invoice.serviceJobId;
        if (jobId != null) ref.invalidate(jobDetailProvider(jobId));
        ref.invalidate(dashboardSummaryProvider);
        if (context.mounted) {
          final gu = Localizations.localeOf(context).languageCode == 'gu';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                gu ? 'ચુકવણી વ્યવહાર નોંધાયો' : 'Payment transaction recorded',
              ),
              backgroundColor: AppColors.success,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.tr('action_failed')),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final invoiceAsync = ref.watch(invoiceDetailProvider(widget.invoiceId));
    final businessName =
        ref.watch(authProvider.select((s) => s.user?.businessName)) ??
        'Sterling Water Solutions';
    final appGu = Localizations.localeOf(context).languageCode == 'gu';
    final shareGu = _shareGuOverride ?? appGu;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(context.tr('ui_service_receipt_details')),
        actions: [
          IconButton(
            tooltip: context.tr('share_whatsapp'),
            icon: const Icon(Icons.share_rounded, color: AppColors.primary),
            onPressed: () {
              invoiceAsync.whenData((invoice) async {
                try {
                  await PdfReceiptGenerator.shareReceipt(
                    invoice: invoice,
                    businessName: businessName,
                    gu: shareGu,
                  );
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(context.tr('action_failed')),
                        backgroundColor: AppColors.error,
                      ),
                    );
                  }
                }
              });
            },
          ),
        ],
      ),
      body: invoiceAsync.when(
        loading: () => LoadingIndicator(message: context.tr('loading_bill')),
        error: (err, _) => Center(child: Text(context.tr('load_failed'))),
        data: (invoice) {
          final snap = invoice.snapshot;
          final address =
              snap['address']?.toString() ?? invoice.customerAddress;
          final components = invoice.components;
          final reviewUrl = invoice.setting('reviewUrl');
          final upiId = invoice.setting('upiId');
          final paymentUri = invoice.paymentUri;
          final taxInt = int.tryParse(invoice.taxPaise) ?? 0;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Receipt Top Summary Card
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            invoice.invoiceNumber,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                              color: AppColors.primary,
                            ),
                          ),
                          StatusBadge.fromInvoiceStatus(invoice.status),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${appGu ? 'તારીખ' : 'Date'}: ${context.displayDate(invoice.createdAt)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const Divider(height: 20),
                      Text(
                        snap['customerName']?.toString() ??
                            invoice.customerName ??
                            context.tr('ui_customer'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      if ((snap['phone'] ?? invoice.customerPhone) != null)
                        Text(
                          '+91 ${snap['phone'] ?? invoice.customerPhone}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      if (address != null && address.isNotEmpty)
                        Text(
                          address,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      if (invoice.reference.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          '${appGu ? 'સંદર્ભ' : 'Ref.'}: ${invoice.reference}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      if (invoice.productLabel.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          '${appGu ? 'પ્રોડક્ટ' : 'Product'}: ${invoice.productLabel}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Technical Components if captured on snapshot
                if (components.isNotEmpty) ...[
                  Text(
                    appGu ? 'ટેકનિકલ વિગતો' : 'Technical Components',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  AppCard(
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        for (final e in components.entries)
                          Chip(
                            label: Text(
                              '${context.tr(e.key)}: ${e.value == true || e.value == 'true'
                                  ? '✓'
                                  : e.value == false || e.value == 'false'
                                  ? '—'
                                  : e.value}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Line Items
                Text(
                  context.tr('ui_line_items'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                AppCard(
                  child: Column(
                    children: [
                      ...invoice.items.map((item) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.description,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      '${item.quantity} x ${CurrencyFormatter.formatPaise(item.unitRatePaise)}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                CurrencyFormatter.formatPaise(item.totalPaise),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      const Divider(height: 20),
                      _SummaryLine(
                        label: context.tr('subtotal'),
                        value: CurrencyFormatter.formatPaise(
                          invoice.subtotalPaise,
                        ),
                      ),
                      if (invoice.discountPaise > 0)
                        _SummaryLine(
                          label: appGu ? 'ડિસ્કાઉન્ટ' : 'Discount',
                          value: CurrencyFormatter.formatPaise(
                            invoice.discountPaise,
                          ),
                        ),
                      if (taxInt > 0)
                        _SummaryLine(
                          label: invoice.taxPercentBps > 0
                              ? '${context.tr('tax')} (${(invoice.taxPercentBps / 100).toStringAsFixed(invoice.taxPercentBps % 100 == 0 ? 0 : 2)}%)'
                              : context.tr('tax'),
                          value: CurrencyFormatter.formatPaise(taxInt),
                        ),
                      _SummaryLine(
                        label: context.tr('ui_total_bill_amount'),
                        value: CurrencyFormatter.formatPaise(
                          invoice.totalPaise,
                        ),
                        isBold: true,
                      ),
                      if (invoice.advance > 0)
                        _SummaryLine(
                          label: appGu ? 'અગાઉ મળેલ એડવાન્સ' : 'Advance',
                          value: CurrencyFormatter.formatPaise(invoice.advance),
                        ),
                      _SummaryLine(
                        label: context.tr('ui_total_paid'),
                        value: CurrencyFormatter.formatPaise(
                          invoice.paidAmountPaise,
                        ),
                        color: AppColors.success,
                      ),
                      _SummaryLine(
                        label: context.tr('ui_balance_due'),
                        value: CurrencyFormatter.formatPaise(
                          invoice.balancePaise,
                        ),
                        isBold: true,
                        color: invoice.balancePaise > 0
                            ? AppColors.warning
                            : AppColors.success,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // QR Payment & Review Card
                if (paymentUri != null ||
                    reviewUrl.isNotEmpty ||
                    invoice.balancePaise == 0)
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (invoice.balancePaise == 0)
                          Row(
                            children: [
                              const Icon(
                                Icons.verified_rounded,
                                color: AppColors.success,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  appGu
                                      ? 'સંપૂર્ણ ચુકવણી થઈ ગઈ છે — કોઈ UPI ચુકવણી વિનંતી નથી.'
                                      : 'Paid in full — no UPI payment request.',
                                  style: const TextStyle(
                                    color: AppColors.success,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        if (paymentUri != null || reviewUrl.isNotEmpty) ...[
                          if (invoice.balancePaise == 0)
                            const SizedBox(height: 12),
                          Wrap(
                            spacing: 20,
                            runSpacing: 16,
                            children: [
                              if (paymentUri != null)
                                SizedBox(
                                  width: 150,
                                  child: Column(
                                    children: [
                                      _QrCodeBox(data: paymentUri, size: 128),
                                      const SizedBox(height: 6),
                                      Text(
                                        appGu ? 'UPI ચુકવણી' : 'UPI Payment',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                      Text(
                                        '$upiId · ${CurrencyFormatter.formatPaise(invoice.balancePaise)}',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (reviewUrl.isNotEmpty)
                                SizedBox(
                                  width: 150,
                                  child: Column(
                                    children: [
                                      _QrCodeBox(data: reviewUrl, size: 128),
                                      const SizedBox(height: 6),
                                      Text(
                                        appGu ? 'Google સમીક્ષા' : 'Review us',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                const SizedBox(height: 16),

                // Per-receipt PDF & WhatsApp Language Selector
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      appGu ? 'રસીદ ભાષા:' : 'Receipt language:',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('English'),
                      selected: !shareGu,
                      onSelected: (_) =>
                          setState(() => _shareGuOverride = false),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('ગુજરાતી'),
                      selected: shareGu,
                      onSelected: (_) =>
                          setState(() => _shareGuOverride = true),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Action Buttons: Record Payment & PDF
                Row(
                  children: [
                    if (invoice.balancePaise > 0 ||
                        invoice.payments.isNotEmpty) ...[
                      Expanded(
                        child: AppButton(
                          text: invoice.balancePaise == 0
                              ? context.tr('ui_refund')
                              : context.tr('ui_record_payment'),
                          icon: Icons.payments_outlined,
                          onPressed: () =>
                              _handleRecordPayment(context, invoice),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: AppButton(
                        text: context.tr('ui_pdf_receipt'),
                        icon: Icons.print_outlined,
                        variant: AppButtonVariant.secondary,
                        onPressed: () =>
                            PdfReceiptGenerator.printOrShareReceipt(
                              invoice: invoice,
                              businessName: businessName,
                              gu: shareGu,
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                AppButton(
                  text: context.tr('share_whatsapp'),
                  icon: Icons.share_outlined,
                  variant: AppButtonVariant.secondary,
                  onPressed: () async {
                    try {
                      await PdfReceiptGenerator.shareReceipt(
                        invoice: invoice,
                        businessName: businessName,
                        gu: shareGu,
                      );
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(context.tr('action_failed')),
                            backgroundColor: AppColors.error,
                          ),
                        );
                      }
                    }
                  },
                ),
                const SizedBox(height: 24),

                // Payment Ledger History
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      context.tr('ui_payment_ledger'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                if (invoice.payments.isEmpty)
                  AppCard(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: Text(
                        context.tr('ui_no_payments_recorded_yet'),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  )
                else
                  AppCard(
                    child: Column(
                      children: invoice.payments.map((p) {
                        final badge = p.isCorrection
                            ? 'CORRECTION'
                            : p.isRefund
                            ? 'REFUND'
                            : p.type == 'ADVANCE'
                            ? 'ADVANCE'
                            : p.type == 'SERVICE_INCOME'
                            ? 'INCOME'
                            : null;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 6,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          context.tr(p.paymentMethod),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13,
                                          ),
                                        ),
                                        if (badge != null)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 5,
                                              vertical: 1,
                                            ),
                                            decoration: BoxDecoration(
                                              color: p.isRefund
                                                  ? AppColors.errorBg
                                                  : AppColors.primary
                                                        .withValues(
                                                          alpha: 0.12,
                                                        ),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              context.tr(badge),
                                              style: TextStyle(
                                                color: p.isRefund
                                                    ? AppColors.error
                                                    : AppColors.primary,
                                                fontSize: 9,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    Text(
                                      context.displayDateTime(p.createdAt),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                    if (p.notes != null && p.notes!.isNotEmpty)
                                      Text(
                                        '${context.tr('ref_label')}: ${p.notes}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Text(
                                CurrencyFormatter.formatPaise(p.amountPaise),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: p.isRefund
                                      ? AppColors.error
                                      : AppColors.success,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _QrCodeBox extends StatelessWidget {
  final String data;
  final double size;

  const _QrCodeBox({required this.data, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: CustomPaint(painter: _QrPainter(data: data)),
    );
  }
}

class _QrPainter extends CustomPainter {
  final String data;

  _QrPainter({required this.data});

  @override
  void paint(Canvas canvas, Size size) {
    final elements = Barcode.qrCode().make(
      data,
      width: size.width,
      height: size.height,
    );
    final paint = Paint()..color = const Color(0xFF103148);
    for (final e in elements) {
      if (e is BarcodeBar && e.black) {
        canvas.drawRect(Rect.fromLTWH(e.left, e.top, e.width, e.height), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter oldDelegate) => oldDelegate.data != data;
}

class _SummaryLine extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final Color? color;

  const _SummaryLine({
    required this.label,
    required this.value,
    this.isBold = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
              color: color ?? AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

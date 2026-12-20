import '../../../app/localization/app_localization.dart';
import 'package:sterling_ro/features/dashboard/providers/dashboard_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/status_badge.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/billing_provider.dart';
import 'widgets/record_payment_dialog.dart';
import 'widgets/pdf_receipt_generator.dart';

class InvoiceDetailScreen extends ConsumerWidget {
  final String invoiceId;

  const InvoiceDetailScreen({super.key, required this.invoiceId});

  Future<void> _handleRecordPayment(
    BuildContext context,
    WidgetRef ref,
    dynamic invoice,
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
              invoiceId,
              amountPaise: result['amountPaise'] as int,
              paymentMethod: result['paymentMethod'] as String,
              referencePaymentId: result['referencePaymentId'] as String?,
              notes: result['notes'] as String?,
            );
        ref.invalidate(invoiceDetailProvider(invoiceId));
        ref.invalidate(invoiceListProvider);
        ref.invalidate(dashboardSummaryProvider);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Payment transaction recorded'),
              backgroundColor: AppColors.success,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: $e'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoiceAsync = ref.watch(invoiceDetailProvider(invoiceId));
    final authState = ref.watch(authProvider);
    final businessName =
        authState.user?.businessName ?? 'Sterling Water Solutions';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(context.tr('ui_service_receipt_details')),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_rounded, color: AppColors.primary),
            onPressed: () {
              invoiceAsync.whenData((invoice) async {
                try {
                  await PdfReceiptGenerator.shareReceipt(
                    invoice: invoice,
                    businessName: businessName,
                    gu: Localizations.localeOf(context).languageCode == 'gu',
                  );
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error: $e'),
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
        loading: () => const LoadingIndicator(message: 'Loading receipt...'),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (invoice) {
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
                        'Date: ${DateFormatter.formatDate(invoice.createdAt)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const Divider(height: 20),
                      Text(
                        invoice.customerName ?? context.tr('ui_customer'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      if (invoice.customerPhone != null)
                        Text(
                          '+91 ${invoice.customerPhone}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      if (invoice.customerAddress != null)
                        Text(
                          invoice.customerAddress!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Line Items
                Text(
                  context.tr('ui_line_items'),
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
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
                        label:
                            Localizations.localeOf(context).languageCode == 'gu'
                            ? 'ડિસ્કાઉન્ટ'
                            : 'Discount',
                        value: CurrencyFormatter.formatPaise(
                          invoice.discountPaise,
                        ),
                      ),
                      _SummaryLine(
                        label: context.tr('ui_total_bill_amount'),
                        value: CurrencyFormatter.formatPaise(
                          invoice.totalPaise,
                        ),
                        isBold: true,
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
                const SizedBox(height: 20),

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
                              _handleRecordPayment(context, ref, invoice),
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
                              gu:
                                  Localizations.localeOf(
                                    context,
                                  ).languageCode ==
                                  'gu',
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
                        gu:
                            Localizations.localeOf(context).languageCode ==
                            'gu',
                      );
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Error: $e'),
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
                      style: TextStyle(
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
                        style: TextStyle(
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
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        p.paymentMethod,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                      if (p.isRefund) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                            vertical: 1,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.errorBg,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: const Text(
                                            'REFUND',
                                            style: TextStyle(
                                              color: AppColors.error,
                                              fontSize: 9,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  Text(
                                    DateFormatter.formatDateTime(p.createdAt),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  if (p.notes != null)
                                    Text(
                                      'Ref: ${p.notes}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                ],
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

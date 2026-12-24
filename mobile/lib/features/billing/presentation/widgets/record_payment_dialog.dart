import 'package:sterling_ro/app/localization/app_localization.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../models/invoice_model.dart';

class RecordPaymentDialog extends StatefulWidget {
  final InvoiceModel invoice;

  const RecordPaymentDialog({super.key, required this.invoice});

  static Future<Map<String, dynamic>?> show({
    required BuildContext context,
    required InvoiceModel invoice,
  }) async {
    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => RecordPaymentDialog(invoice: invoice),
    );
  }

  @override
  State<RecordPaymentDialog> createState() => _RecordPaymentDialogState();
}

class _RecordPaymentDialogState extends State<RecordPaymentDialog> {
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  String _paymentMethod = 'UPI';
  String _mode = 'RECEIPT';
  String? _referencePaymentId;

  bool get _gu => Localizations.localeOf(context).languageCode == 'gu';
  bool get _isNegative => _mode != 'RECEIPT';

  final _remainingPaise = <String, int>{};
  final _refundablePayments = <PaymentModel>[];

  @override
  void initState() {
    super.initState();
    final invoice = widget.invoice;
    final paid = int.tryParse(invoice.paidAmountPaise) ?? 0;
    // Both refunds and corrections are signed ledger rows, in any order.
    for (final payment in invoice.payments) {
      final id = payment.isRefund ? payment.referencePaymentId : payment.id;
      if (id == null) continue;
      _remainingPaise[id] =
          (_remainingPaise[id] ?? 0) + (int.tryParse(payment.amountPaise) ?? 0);
    }
    for (final payment in invoice.payments) {
      if (payment.isRefund) continue;
      final remaining = _remainingPaise[payment.id]!;
      if (remaining <= 0 || paid <= 0) continue;
      _remainingPaise[payment.id] = remaining < paid ? remaining : paid;
      _refundablePayments.add(payment);
    }
    _referencePaymentId = _refundablePayments.firstOrNull?.id;
    _mode = invoice.balancePaise == 0 ? 'REFUND' : 'RECEIPT';
    _prefillAmount();
  }

  int get _limitPaise => _isNegative
      ? _remainingPaise[_referencePaymentId] ?? 0
      : widget.invoice.balancePaise;

  void _prefillAmount() {
    final paise = _limitPaise;
    _amountController.text = paise > 0
        ? '${paise ~/ 100}.${(paise % 100).toString().padLeft(2, '0')}'
        : '';
  }

  void _selectMode(String mode) {
    if (_mode == mode) return;
    setState(() {
      _mode = mode;
      _prefillAmount();
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gu = _gu;
    final balance = widget.invoice.balancePaise;
    final positive = _refundablePayments;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(switch (_mode) {
        'REFUND' => gu ? 'રિફંડ નોંધો' : 'Record Refund',
        'CORRECTION' => gu ? 'સુધારો નોંધો' : 'Record Correction',
        _ => gu ? 'ચુકવણી નોંધો' : 'Record Payment',
      }, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${gu ? 'રસીદ નં.' : 'Receipt #'}: ${widget.invoice.invoiceNumber}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${gu ? 'બાકી રકમ' : 'Balance Due'}: ${CurrencyFormatter.formatPaise(balance)}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),

              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (balance > 0)
                    ChoiceChip(
                      label: Text(gu ? 'ચુકવણી' : 'Payment'),
                      selected: _mode == 'RECEIPT',
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: _mode == 'RECEIPT'
                            ? Colors.white
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => _selectMode('RECEIPT'),
                    ),
                  if (positive.isNotEmpty) ...[
                    ChoiceChip(
                      label: Text(gu ? 'રિફંડ' : 'Refund'),
                      selected: _mode == 'REFUND',
                      selectedColor: AppColors.error,
                      labelStyle: TextStyle(
                        color: _mode == 'REFUND'
                            ? Colors.white
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => _selectMode('REFUND'),
                    ),
                    ChoiceChip(
                      label: Text(gu ? 'સુધારો' : 'Correction'),
                      selected: _mode == 'CORRECTION',
                      selectedColor: AppColors.warning,
                      labelStyle: TextStyle(
                        color: _mode == 'CORRECTION'
                            ? Colors.white
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => _selectMode('CORRECTION'),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),

              if (_isNegative) ...[
                Text(
                  gu ? 'મૂળ ચુકવણી પસંદ કરો *' : 'Reference Payment Entry *',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                if (positive.isEmpty)
                  Text(
                    gu
                        ? 'રિફંડ માટે કોઈ ચુકવણી મળી નથી.'
                        : 'No existing payments found to refund.',
                    style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 12,
                    ),
                  )
                else
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _referencePaymentId,
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                    ),
                    hint: Text(
                      gu ? 'મૂળ ચુકવણી પસંદ કરો' : 'Select original payment',
                    ),
                    items: positive.map((p) {
                      final rem = _remainingPaise[p.id]!;
                      return DropdownMenuItem(
                        value: p.id,
                        child: Text(
                          '${context.tr(p.paymentMethod)} - ${CurrencyFormatter.formatPaise(p.amountPaise)} (${gu ? 'બાકી' : 'rem'} ${CurrencyFormatter.formatPaise(rem)})',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val == null || val == _referencePaymentId) return;
                      setState(() {
                        _referencePaymentId = val;
                        _prefillAmount();
                      });
                    },
                    validator: (val) => _isNegative && val == null
                        ? (gu ? 'મૂળ ચુકવણી જરૂરી છે' : 'Reference required')
                        : null,
                  ),
                const SizedBox(height: 16),
              ],

              AppTextField(
                controller: _amountController,
                label: '${gu ? 'રકમ (₹)' : 'Amount (₹)'} *',
                hint: '0.00',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                prefix: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                  child: const Text(
                    '₹ ',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return gu ? 'રકમ જરૂરી છે' : 'Amount is required';
                  }
                  if (!RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(val.trim())) {
                    return gu ? 'માન્ય રકમ દાખલ કરો' : 'Enter valid amount';
                  }
                  final paise = CurrencyFormatter.rupeesToPaise(val);
                  if (paise <= 0) {
                    return gu
                        ? '૦ કરતાં વધુ હોવી જોઈએ'
                        : 'Must be greater than 0';
                  }
                  if (!_isNegative && paise > balance) {
                    return gu
                        ? 'બાકી રકમ (${CurrencyFormatter.formatPaise(balance)}) કરતાં વધુ ન હોઈ શકે'
                        : 'Cannot exceed balance (${CurrencyFormatter.formatPaise(balance)})';
                  }
                  if (_isNegative) {
                    final maxRefund = _limitPaise;
                    if (paise > maxRefund) {
                      return gu
                          ? 'મહત્તમ રિફંડ ${CurrencyFormatter.formatPaise(maxRefund)}'
                          : 'Max refundable ${CurrencyFormatter.formatPaise(maxRefund)}';
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              Text(
                gu ? 'ચુકવણી પદ્ધતિ' : 'Payment Method',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _paymentMethod,
                decoration: const InputDecoration(
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
                items: [
                  DropdownMenuItem(
                    value: 'UPI',
                    child: Text(gu ? 'UPI / QR કોડ' : 'UPI / QR Code'),
                  ),
                  DropdownMenuItem(
                    value: 'CASH',
                    child: Text(gu ? 'રોકડ' : 'Cash'),
                  ),
                  DropdownMenuItem(
                    value: 'BANK_TRANSFER',
                    child: Text(
                      gu ? 'બેંક ટ્રાન્સફર / NEFT' : 'Bank Transfer / NEFT',
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'CARD',
                    child: Text(gu ? 'કાર્ડ' : 'Card'),
                  ),
                  DropdownMenuItem(
                    value: 'CHEQUE',
                    child: Text(gu ? 'ચેક' : 'Cheque'),
                  ),
                  DropdownMenuItem(
                    value: 'OTHER',
                    child: Text(gu ? 'અન્ય' : 'Other'),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _paymentMethod = val);
                },
              ),
              const SizedBox(height: 14),

              AppTextField(
                controller: _notesController,
                label: gu ? 'સંદર્ભ / નોંધ' : 'Reference / Notes',
                hint: gu
                    ? 'દા.ત. UPI રેફ નં., ચેક નં., કારણ'
                    : 'e.g. UPI Ref #, Cheque #, reason',
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: Text(
            gu ? 'રદ કરો' : 'Cancel',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _isNegative ? AppColors.error : AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              final rawPaise = CurrencyFormatter.rupeesToPaise(
                _amountController.text.trim(),
              );
              final finalPaise = _isNegative ? -rawPaise : rawPaise;
              Navigator.of(context).pop({
                'amountPaise': finalPaise,
                'paymentMethod': _paymentMethod,
                'type': _mode,
                'referencePaymentId': _isNegative ? _referencePaymentId : null,
                'notes': _notesController.text.trim(),
              });
            }
          },
          child: Text(switch (_mode) {
            'REFUND' => gu ? 'રિફંડ નોંધો' : 'Record Refund',
            'CORRECTION' => gu ? 'સુધારો નોંધો' : 'Record Correction',
            _ => gu ? 'ચુકવણી સાચવો' : 'Save Payment',
          }),
        ),
      ],
    );
  }
}

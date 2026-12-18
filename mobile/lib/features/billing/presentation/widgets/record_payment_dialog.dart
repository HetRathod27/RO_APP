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
  bool _isRefund = false;
  String? _referencePaymentId;

  @override
  void initState() {
    super.initState();
    // Default amount to outstanding balance
    final balanceRupees = widget.invoice.balancePaise;
    _isRefund = balanceRupees == 0;
    if (balanceRupees > 0) {
      _amountController.text =
          '${balanceRupees ~/ 100}.${(balanceRupees % 100).toString().padLeft(2, '0')}';
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        _isRefund ? 'Record Refund / Correction' : 'Record Payment',
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Receipt #: ${widget.invoice.invoiceNumber}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Balance Due: ${CurrencyFormatter.formatPaise(widget.invoice.balancePaise)}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),

              // Toggle between Payment and Refund
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Payment')),
                      selected: !_isRefund,
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: !_isRefund
                            ? Colors.white
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (val) => setState(() => _isRefund = false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Refund')),
                      selected: _isRefund,
                      selectedColor: AppColors.error,
                      labelStyle: TextStyle(
                        color: _isRefund ? Colors.white : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (val) => setState(() => _isRefund = true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // If Refund, must select reference payment
              if (_isRefund) ...[
                const Text(
                  'Reference Payment Entry *',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                if (widget.invoice.payments.isEmpty)
                  const Text(
                    'No existing payments found to refund.',
                    style: TextStyle(color: AppColors.error, fontSize: 12),
                  )
                else
                  DropdownButtonFormField<String>(
                    value: _referencePaymentId,
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                    ),
                    hint: const Text('Select original payment'),
                    items: widget.invoice.payments.where((p) => !p.isRefund).map((
                      p,
                    ) {
                      return DropdownMenuItem(
                        value: p.id,
                        child: Text(
                          '${p.paymentMethod} - ${CurrencyFormatter.formatPaise(p.amountPaise)}',
                          style: const TextStyle(fontSize: 13),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) =>
                        setState(() => _referencePaymentId = val),
                    validator: (val) => _isRefund && val == null
                        ? 'Reference payment required'
                        : null,
                  ),
                const SizedBox(height: 16),
              ],

              AppTextField(
                controller: _amountController,
                label: 'Amount (₹ INR) *',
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
                    return 'Amount is required';
                  }
                  final paise = CurrencyFormatter.rupeesToPaise(val);
                  if (paise <= 0) return 'Must be greater than 0';
                  return null;
                },
              ),
              const SizedBox(height: 14),

              const Text(
                'Payment Method',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _paymentMethod,
                decoration: const InputDecoration(
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
                items: const [
                  DropdownMenuItem(value: 'UPI', child: Text('UPI / QR Code')),
                  DropdownMenuItem(value: 'CASH', child: Text('Cash')),
                  DropdownMenuItem(
                    value: 'BANK_TRANSFER',
                    child: Text('Bank Transfer / NEFT'),
                  ),
                  DropdownMenuItem(value: 'CHEQUE', child: Text('Cheque')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _paymentMethod = val);
                },
              ),
              const SizedBox(height: 14),

              AppTextField(
                controller: _notesController,
                label: 'Payment Reference / Transaction ID',
                hint: 'e.g. UPI Ref #, Cheque #, notes',
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text(
            'Cancel',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _isRefund ? AppColors.error : AppColors.primary,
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
              final finalPaise = _isRefund ? -rawPaise : rawPaise;
              Navigator.of(context).pop({
                'amountPaise': finalPaise,
                'paymentMethod': _paymentMethod,
                'referencePaymentId': _isRefund ? _referencePaymentId : null,
                'notes': _notesController.text.trim(),
              });
            }
          },
          child: Text(_isRefund ? 'Record Refund' : 'Save Payment'),
        ),
      ],
    );
  }
}

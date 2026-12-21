import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/localization/app_localization.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../customers/models/customer_model.dart';
import '../../../customers/providers/customers_provider.dart';
import '../../../dashboard/providers/dashboard_provider.dart';
import '../../../jobs/models/job_model.dart';
import '../../../jobs/providers/jobs_provider.dart';
import '../../providers/billing_provider.dart';

class RecordIncomeDialog extends ConsumerStatefulWidget {
  const RecordIncomeDialog({super.key});

  static Future<bool?> show(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const RecordIncomeDialog(),
    );
  }

  @override
  ConsumerState<RecordIncomeDialog> createState() => _RecordIncomeDialogState();
}

class _RecordIncomeDialogState extends ConsumerState<RecordIncomeDialog> {
  String? _customerId;
  String? _jobId;
  String _type = 'SERVICE_INCOME';
  String _method = 'UPI';
  String _amountText = '';
  bool _loadingJobs = false;
  bool _saving = false;
  String? _error;
  List<JobModel> _jobs = const [];

  bool get gu => Localizations.localeOf(context).languageCode == 'gu';

  Future<void> _loadJobs(String customerId) async {
    setState(() {
      _loadingJobs = true;
      _jobId = null;
      _jobs = const [];
      _error = null;
    });
    try {
      final raw = await ref
          .read(apiClientProvider)
          .pages(
            '/jobs',
            queryParameters: {'customerId': customerId, 'limit': 50},
          );
      final list = raw
          .map((e) => JobModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .where((j) => j.status != 'CANCELLED')
          .toList();
      if (!mounted || _customerId != customerId) return;
      setState(() {
        _jobs = list;
        _jobId = list.isNotEmpty ? list.first.id : null;
        _loadingJobs = false;
      });
    } catch (_) {
      if (mounted && _customerId == customerId) {
        setState(() {
          _loadingJobs = false;
          _error = context.tr('ui_retry');
        });
      }
    }
  }

  Future<void> _submit() async {
    if (_customerId == null) {
      setState(() => _error = gu ? 'ગ્રાહક પસંદ કરો' : 'Select a customer');
      return;
    }
    if (_jobId == null) {
      setState(
        () => _error = gu
            ? 'પહેલાં આ ગ્રાહક માટે સેવા કામ ઉમેરો'
            : 'Schedule a service visit for this customer first',
      );
      return;
    }
    final paise = CurrencyFormatter.rupeesToPaise(_amountText);
    if (paise <= 0) {
      setState(() => _error = gu ? 'રકમ તપાસો' : 'Enter a valid amount');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(apiClientProvider)
          .post(
            '/invoices/income',
            data: {
              'amountPaise': paise,
              'type': _type,
              'method': _method,
              'customerId': _customerId,
              'jobId': _jobId,
            },
          );
      if (!mounted) return;
      ref.invalidate(dashboardSummaryProvider);
      ref.invalidate(invoiceListProvider);
      ref.invalidate(jobsListProvider);
      ref.invalidate(jobDetailProvider(_jobId!));
      ref.invalidate(customerDetailProvider(_customerId!));
      Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = gu
              ? 'રસીદ તપાસો અથવા ફરી પ્રયાસ કરો'
              : 'Check if a receipt already exists for this visit';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final customersAsync = ref.watch(customerPickerProvider);

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      title: Text(gu ? 'આવક નોંધો' : 'Record income'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            customersAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => TextButton(
                onPressed: () => ref.invalidate(customerPickerProvider),
                child: Text(context.tr('ui_retry')),
              ),
              data: (List<CustomerModel> customers) =>
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    isDense: true,
                    initialValue: _customerId,
                    decoration: InputDecoration(
                      labelText: context.tr('ui_select_customer'),
                    ),
                    items: [
                      for (final c in customers)
                        DropdownMenuItem(
                          value: c.id,
                          child: Text(
                            '${c.name} (${c.phone})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: _saving
                        ? null
                        : (val) {
                            setState(() => _customerId = val);
                            if (val != null) _loadJobs(val);
                          },
                  ),
            ),
            const SizedBox(height: 8),
            if (_loadingJobs)
              const LinearProgressIndicator()
            else if (_customerId != null && _jobs.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  gu
                      ? 'આ ગ્રાહક માટે કોઈ સક્રિય કામ મળ્યું નથી'
                      : 'No visits found for this customer.',
                  style: const TextStyle(fontSize: 12),
                ),
              )
            else if (_jobs.isNotEmpty)
              DropdownButtonFormField<String>(
                isExpanded: true,
                isDense: true,
                initialValue: _jobId,
                decoration: InputDecoration(
                  labelText: gu ? 'સેવા કામ' : 'Service visit',
                ),
                items: [
                  for (final j in _jobs)
                    DropdownMenuItem(
                      value: j.id,
                      child: Text(
                        j.description,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _saving
                    ? null
                    : (val) => setState(() => _jobId = val),
              ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              isDense: true,
              initialValue: _type,
              decoration: InputDecoration(
                labelText: gu ? 'પ્રકાર' : 'Income type',
              ),
              items: [
                DropdownMenuItem(
                  value: 'SERVICE_INCOME',
                  child: Text(gu ? 'સર્વિસ આવક' : 'Service income'),
                ),
                DropdownMenuItem(
                  value: 'ADVANCE',
                  child: Text(gu ? 'એડવાન્સ' : 'Advance'),
                ),
              ],
              onChanged: _saving ? null : (val) => setState(() => _type = val!),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              isDense: true,
              initialValue: _method,
              decoration: InputDecoration(
                labelText: gu ? 'ચુકવણી પદ્ધતિ' : 'Payment method',
              ),
              items: [
                for (final v in [
                  'UPI',
                  'CASH',
                  'CHEQUE',
                  'BANK_TRANSFER',
                  'CARD',
                  'OTHER',
                ])
                  DropdownMenuItem(value: v, child: Text(context.tr(v))),
              ],
              onChanged: _saving
                  ? null
                  : (val) => setState(() => _method = val!),
            ),
            const SizedBox(height: 8),
            TextField(
              enabled: !_saving,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: gu ? 'રકમ (₹)' : 'Amount (₹)',
                errorText: _error,
              ),
              onChanged: (val) => _amountText = val,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(gu ? 'નોંધો' : 'Record'),
        ),
      ],
    );
  }
}

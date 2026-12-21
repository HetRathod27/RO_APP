import 'package:sterling_ro/features/dashboard/providers/dashboard_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_localization.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../customers/providers/customers_provider.dart';
import '../providers/reminders_provider.dart';
import '../models/reminder_model.dart';
import '../../ro_units/providers/ro_units_provider.dart';

class CreateReminderScreen extends ConsumerStatefulWidget {
  final String? initialCustomerId;
  final String? initialServiceJobId;

  const CreateReminderScreen({
    super.key,
    this.initialCustomerId,
    this.initialServiceJobId,
  });

  @override
  ConsumerState<CreateReminderScreen> createState() =>
      _CreateReminderScreenState();
}

class _CreateReminderScreenState extends ConsumerState<CreateReminderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  DateTime _dueDate = DateFormatter.indiaNow().add(const Duration(days: 1));
  TimeOfDay _dueTime = const TimeOfDay(hour: 10, minute: 0);
  String? _selectedCustomerId, _productId, _addressId, _jobId;
  String _category = 'GENERAL';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedCustomerId = widget.initialCustomerId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateFormatter.indiaNow().subtract(const Duration(days: 1)),
      lastDate: DateFormatter.indiaNow().add(const Duration(days: 730)),
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _dueTime,
    );
    if (picked != null) {
      setState(() => _dueTime = picked);
    }
  }

  DateTime get _combinedDueDateTime {
    return DateFormatter.fromIndia(
      _dueDate.year,
      _dueDate.month,
      _dueDate.day,
      _dueTime.hour,
      _dueTime.minute,
    );
  }

  Future<void> _submitReminder() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final repository = ref.read(remindersRepositoryProvider);
      await repository.createReminder(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        dueDate: _combinedDueDateTime,
        customerId: _selectedCustomerId,
        serviceJobId: widget.initialServiceJobId ?? _jobId,
        category: _category,
        productId: _productId,
        addressId: _addressId,
      );

      if (!mounted) return;
      ref.invalidate(reminderListProvider);
      ref.invalidate(dashboardSummaryProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('reminder_saved')),
            backgroundColor: AppColors.success,
          ),
        );
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/reminders');
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('save_failed')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    final gu = Localizations.localeOf(context).languageCode == 'gu';
    final customersAsync = ref.watch(customerPickerProvider);

    return Scaffold(
      appBar: AppBar(title: Text(loc.translate('create_reminder'))),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: InputDecoration(
                      labelText: gu ? 'પ્રકાર' : 'Reminder type',
                    ),
                    items: [
                      for (final key in ReminderModel.categories.keys)
                        DropdownMenuItem(
                          value: key,
                          child: Text(ReminderModel.label(key, gu)),
                        ),
                    ],
                    onChanged: (key) {
                      if (key != null) _category = key;
                    },
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: _titleController,
                    label: '${loc.translate('reminder_title')} *',
                    hint: context.tr('reminder_example'),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? context.tr('title_needed')
                        : null,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _descriptionController,
                    label:
                        '${loc.translate('notes')} (${loc.translate('optional')})',
                    hint: context.tr('reminder_notes'),
                    maxLines: 3,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Due Date & Time Card
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loc.translate('due_date'),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickDate,
                          icon: const Icon(Icons.calendar_today, size: 18),
                          label: Text(context.calendarDate(_dueDate)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickTime,
                          icon: const Icon(Icons.access_time, size: 18),
                          label: Text(_dueTime.format(context)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Customer Association
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${loc.translate('customer')} (${loc.translate('optional')})',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  customersAsync.when(
                    data: (customers) {
                      return DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: _selectedCustomerId,
                        decoration: InputDecoration(
                          hintText: context.tr('general_reminder'),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          prefixIcon: const Icon(Icons.person_outline),
                        ),
                        items: [
                          DropdownMenuItem<String>(
                            value: null,
                            child: Text(context.tr('general_task')),
                          ),
                          ...customers.map((c) {
                            return DropdownMenuItem<String>(
                              value: c.id,
                              child: Text('${c.name} (${c.phone})'),
                            );
                          }),
                        ],
                        onChanged: (val) {
                          setState(() {
                            _selectedCustomerId = val;
                            _productId = null;
                            _addressId = null;
                            _jobId = null;
                          });
                        },
                      );
                    },
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (err, _) => Text(
                      context.tr('load_failed'),
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            if (_selectedCustomerId != null &&
                widget.initialServiceJobId == null) ...[
              ref
                  .watch(customerDetailProvider(_selectedCustomerId!))
                  .when(
                    loading: () => const LinearProgressIndicator(),
                    error: (_, __) => TextButton(
                      onPressed: () => ref.invalidate(
                        customerDetailProvider(_selectedCustomerId!),
                      ),
                      child: Text(loc.translate('ui_retry')),
                    ),
                    data: (customer) => Column(
                      children: [
                        if (customer.sites.isNotEmpty &&
                            _productId == null &&
                            _jobId == null)
                          DropdownButtonFormField<String>(
                            key: ValueKey('site-$_selectedCustomerId'),
                            isExpanded: true,
                            initialValue: _addressId,
                            decoration: InputDecoration(
                              labelText: gu ? 'સરનામું' : 'Address',
                            ),
                            items: [
                              DropdownMenuItem(
                                value: null,
                                child: Text(loc.translate('optional')),
                              ),
                              for (final site in customer.sites)
                                DropdownMenuItem(
                                  value: site['id'] as String,
                                  child: Text(
                                    [
                                      site['label'],
                                      site['lines'],
                                      site['city'],
                                    ].whereType<String>().join(', '),
                                  ),
                                ),
                            ],
                            onChanged: (v) => setState(() => _addressId = v),
                          ),
                        if (customer.history.isNotEmpty &&
                            _addressId == null &&
                            _productId == null)
                          DropdownButtonFormField<String>(
                            key: ValueKey('visit-$_selectedCustomerId'),
                            isExpanded: true,
                            initialValue: _jobId,
                            decoration: InputDecoration(
                              labelText: gu ? 'મુલાકાત' : 'Visit',
                            ),
                            items: [
                              DropdownMenuItem(
                                value: null,
                                child: Text(loc.translate('optional')),
                              ),
                              for (final visit in customer.history)
                                DropdownMenuItem(
                                  value: visit.id,
                                  child: Text(
                                    '${visit.hasSchedule ? DateFormatter.formatShortDate(visit.scheduledAt) : ''} ${visit.description}',
                                  ),
                                ),
                            ],
                            onChanged: (v) => setState(() => _jobId = v),
                          ),
                      ],
                    ),
                  ),
              if (_addressId == null && _jobId == null)
                ref
                    .watch(roUnitsByCustomerProvider(_selectedCustomerId!))
                    .when(
                      loading: () => const LinearProgressIndicator(),
                      error: (_, __) => TextButton(
                        onPressed: () => ref.invalidate(
                          roUnitsByCustomerProvider(_selectedCustomerId!),
                        ),
                        child: Text(loc.translate('ui_retry')),
                      ),
                      data: (units) => units.isEmpty
                          ? const SizedBox.shrink()
                          : DropdownButtonFormField<String>(
                              key: ValueKey('product-$_selectedCustomerId'),
                              isExpanded: true,
                              initialValue: _productId,
                              decoration: InputDecoration(
                                labelText: gu ? 'ઉત્પાદન' : 'Product',
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: null,
                                  child: Text(loc.translate('optional')),
                                ),
                                for (final unit in units)
                                  DropdownMenuItem(
                                    value: unit.id,
                                    child: Text(
                                      context.productName(unit.displayName),
                                    ),
                                  ),
                              ],
                              onChanged: (v) => setState(() => _productId = v),
                            ),
                    ),
              const SizedBox(height: 16),
            ],
            AppButton(
              text: loc.translate('save'),
              isLoading: _isLoading,
              onPressed: _submitReminder,
            ),
          ],
        ),
      ),
    );
  }
}

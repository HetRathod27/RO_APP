import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../customers/providers/customers_provider.dart';
import '../../ro_units/providers/ro_units_provider.dart';
import '../models/job_model.dart';
import '../providers/jobs_provider.dart';

class CreateJobScreen extends ConsumerStatefulWidget {
  final String? customerId;
  final String? roUnitId;

  const CreateJobScreen({super.key, this.customerId, this.roUnitId});

  @override
  ConsumerState<CreateJobScreen> createState() => _CreateJobScreenState();
}

class _CreateJobScreenState extends ConsumerState<CreateJobScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();

  String? _selectedCustomerId;
  String? _selectedUnitId;
  DateTime _scheduledDate = DateTime.now().add(const Duration(hours: 2));
  TimeOfDay _scheduledTime = const TimeOfDay(hour: 11, minute: 0);
  String _priority = 'MEDIUM';
  bool _amcCovered = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedCustomerId = widget.customerId;
    _selectedUnitId = widget.roUnitId;
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _scheduledDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() => _scheduledDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _scheduledTime,
    );
    if (picked != null) {
      setState(() => _scheduledTime = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCustomerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a customer for this service job')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final scheduledDateTime = DateTime(
        _scheduledDate.year,
        _scheduledDate.month,
        _scheduledDate.day,
        _scheduledTime.hour,
        _scheduledTime.minute,
      );

      final job = JobModel(
        id: '',
        customerId: _selectedCustomerId!,
        roUnitId: _selectedUnitId,
        status: 'SCHEDULED',
        priority: _priority,
        description: _descriptionController.text.trim(),
        scheduledAt: scheduledDateTime,
        amcCovered: _amcCovered,
      );

      await ref.read(jobsRepositoryProvider).createJob(job);
      ref.invalidate(jobsListProvider);

      if (mounted) context.pop();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error scheduling job: $e'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final customersAsync = ref.watch(customersListProvider);
    final unitsAsync = _selectedCustomerId != null
        ? ref.watch(roUnitsByCustomerProvider(_selectedCustomerId!))
        : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Schedule Service Job'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Customer selection
              const Text('Customer *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              customersAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Error: $e'),
                data: (customers) {
                  return DropdownButtonFormField<String>(
                    value: _selectedCustomerId,
                    decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
                    hint: const Text('Select Customer'),
                    items: customers.map((c) {
                      return DropdownMenuItem(
                        value: c.id,
                        child: Text('${c.name} (+91 ${c.phone})', style: const TextStyle(fontSize: 14)),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setState(() {
                        _selectedCustomerId = val;
                        _selectedUnitId = null;
                      });
                    },
                    validator: (val) => val == null ? 'Customer is required' : null,
                  );
                },
              ),
              const SizedBox(height: 16),

              // RO Unit selection (if customer selected)
              if (_selectedCustomerId != null && unitsAsync != null) ...[
                const Text('RO Purifier Unit (Optional)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                unitsAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text('Error: $e'),
                  data: (units) {
                    return DropdownButtonFormField<String>(
                      value: _selectedUnitId,
                      decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
                      hint: const Text('Select Purifier Unit (Optional)'),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('None / General Service')),
                        ...units.map((u) {
                          return DropdownMenuItem(
                            value: u.id,
                            child: Text('${u.brand} ${u.model ?? ""}'.trim(), style: const TextStyle(fontSize: 14)),
                          );
                        }),
                      ],
                      onChanged: (val) => setState(() => _selectedUnitId = val),
                    );
                  },
                ),
                const SizedBox(height: 16),
              ],

              // Problem / Service description
              AppTextField(
                controller: _descriptionController,
                label: 'Service Description / Reported Issue *',
                hint: 'e.g. Low water flow, membrane change, periodic servicing',
                maxLines: 3,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Description is required';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Scheduled Date & Time
              const Text('Appointment Date & Time *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(DateFormatter.formatDate(_scheduledDate), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.primary),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      onTap: _pickTime,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(_scheduledTime.format(context), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            const Icon(Icons.access_time_rounded, size: 16, color: AppColors.primary),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Priority Selector
              const Text('Priority Level', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _priority,
                decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
                items: const [
                  DropdownMenuItem(value: 'LOW', child: Text('Low')),
                  DropdownMenuItem(value: 'MEDIUM', child: Text('Medium (Normal)')),
                  DropdownMenuItem(value: 'HIGH', child: Text('High')),
                  DropdownMenuItem(value: 'URGENT', child: Text('Urgent (Breakdown / Leaking)')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _priority = val);
                },
              ),
              const SizedBox(height: 16),

              // AMC Covered Checkbox
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: CheckboxListTile(
                  title: const Text('Covered under AMC Contract', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: const Text('Consumes 1 visit from customer active AMC balance', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  value: _amcCovered,
                  activeColor: AppColors.primary,
                  onChanged: (val) => setState(() => _amcCovered = val ?? false),
                ),
              ),
              const SizedBox(height: 28),

              AppButton(
                text: 'Schedule Service Job',
                isLoading: _isLoading,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}


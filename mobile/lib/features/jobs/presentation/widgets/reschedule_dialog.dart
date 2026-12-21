import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_text_field.dart';

class RescheduleDialog extends StatefulWidget {
  final DateTime currentScheduledAt;

  const RescheduleDialog({super.key, required this.currentScheduledAt});

  static Future<Map<String, dynamic>?> show({
    required BuildContext context,
    required DateTime currentScheduledAt,
  }) async {
    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) =>
          RescheduleDialog(currentScheduledAt: currentScheduledAt),
    );
  }

  @override
  State<RescheduleDialog> createState() => _RescheduleDialogState();
}

class _RescheduleDialogState extends State<RescheduleDialog> {
  late DateTime _newDate;
  TimeOfDay _newTime = const TimeOfDay(hour: 10, minute: 0);
  final _reasonController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    final current = DateFormatter.indiaTime(widget.currentScheduledAt);
    final now = DateFormatter.indiaNow();
    _newDate = (current.isBefore(now) ? now : current).add(
      const Duration(days: 1),
    );
    _newTime = TimeOfDay.fromDateTime(current);
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _newDate,
      firstDate: DateFormatter.indiaNow(),
      lastDate: _newDate.add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _newDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _newTime,
    );
    if (picked != null) {
      setState(() => _newTime = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text(
        'Reschedule Service Job',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choose the new time in India. Assign a technician again after rescheduling.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),

              // Date Picker
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        DateFormatter.calendarDate(_newDate),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 16,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Time Picker
              InkWell(
                onTap: _pickTime,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _newTime.format(context),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const Icon(
                        Icons.access_time_rounded,
                        size: 16,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              AppTextField(
                controller: _reasonController,
                label: 'Reason for Rescheduling *',
                hint:
                    'Customer requested evening slot, technician delayed, etc.',
                maxLines: 2,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Reason is mandatory';
                  }
                  return null;
                },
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
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              final finalDateTime = DateFormatter.fromIndia(
                _newDate.year,
                _newDate.month,
                _newDate.day,
                _newTime.hour,
                _newTime.minute,
              );
              Navigator.of(context).pop({
                'newScheduledAt': finalDateTime,
                'reason': _reasonController.text.trim(),
              });
            }
          },
          child: const Text('Confirm Reschedule'),
        ),
      ],
    );
  }
}

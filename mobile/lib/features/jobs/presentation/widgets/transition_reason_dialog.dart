import 'package:sterling_ro/app/localization/app_localization.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_text_field.dart';

class TransitionReasonDialog extends StatefulWidget {
  final String title;
  final String actionLabel;
  final bool isDestructive;

  const TransitionReasonDialog({
    super.key,
    required this.title,
    required this.actionLabel,
    this.isDestructive = false,
  });

  static Future<String?> show({
    required BuildContext context,
    required String title,
    required String actionLabel,
    bool isDestructive = false,
  }) async {
    return showDialog<String>(
      context: context,
      builder: (context) => TransitionReasonDialog(
        title: title,
        actionLabel: actionLabel,
        isDestructive: isDestructive,
      ),
    );
  }

  @override
  State<TransitionReasonDialog> createState() => _TransitionReasonDialogState();
}

class _TransitionReasonDialogState extends State<TransitionReasonDialog> {
  final _reasonController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        widget.title,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('reason_help'),
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _reasonController,
              hint: context.tr('enter_reason'),
              maxLines: 3,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return context.tr('reason_needed');
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: Text(
            context.tr('cancel'),
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: widget.isDestructive
                ? AppColors.error
                : AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop(_reasonController.text.trim());
            }
          },
          child: Text(widget.actionLabel),
        ),
      ],
    );
  }
}

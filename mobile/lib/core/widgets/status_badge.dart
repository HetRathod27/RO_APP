import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;
  final Color? borderColor;

  const StatusBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.borderColor,
  });

  factory StatusBadge.simple({required String label, required Color color}) {
    return StatusBadge(
      label: label,
      backgroundColor: color.withValues(alpha: 0.12),
      textColor: color,
      borderColor: color.withValues(alpha: 0.25),
    );
  }

  factory StatusBadge.fromJobStatus(String status) {
    switch (status.toUpperCase()) {
      case 'SCHEDULED':
        return const StatusBadge(
          label: 'Scheduled',
          backgroundColor: AppColors.infoBg,
          textColor: AppColors.info,
          borderColor: AppColors.infoBorder,
        );
      case 'ASSIGNED':
        return const StatusBadge(
          label: 'Assigned',
          backgroundColor: AppColors.infoBg,
          textColor: AppColors.info,
          borderColor: AppColors.infoBorder,
        );
      case 'IN_PROGRESS':
        return const StatusBadge(
          label: 'In Progress',
          backgroundColor: AppColors.warningBg,
          textColor: AppColors.warning,
          borderColor: AppColors.warningBorder,
        );
      case 'COMPLETED':
        return const StatusBadge(
          label: 'Completed',
          backgroundColor: AppColors.successBg,
          textColor: AppColors.success,
          borderColor: AppColors.successBorder,
        );
      case 'CANCELLED':
        return const StatusBadge(
          label: 'Cancelled',
          backgroundColor: AppColors.errorBg,
          textColor: AppColors.error,
          borderColor: AppColors.errorBorder,
        );
      case 'RESCHEDULE_REQUIRED':
        return const StatusBadge(
          label: 'Reschedule Req',
          backgroundColor: AppColors.errorBg,
          textColor: AppColors.error,
          borderColor: AppColors.errorBorder,
        );
      default:
        return StatusBadge(
          label: status,
          backgroundColor: AppColors.surfaceDim,
          textColor: AppColors.textSecondary,
        );
    }
  }

  factory StatusBadge.fromInvoiceStatus(String status) {
    switch (status.toUpperCase()) {
      case 'PAID':
        return const StatusBadge(
          label: 'Paid',
          backgroundColor: AppColors.successBg,
          textColor: AppColors.success,
          borderColor: AppColors.successBorder,
        );
      case 'PARTIALLY_PAID':
        return const StatusBadge(
          label: 'Partially Paid',
          backgroundColor: AppColors.warningBg,
          textColor: AppColors.warning,
          borderColor: AppColors.warningBorder,
        );
      case 'UNPAID':
        return const StatusBadge(
          label: 'Unpaid',
          backgroundColor: AppColors.errorBg,
          textColor: AppColors.error,
          borderColor: AppColors.errorBorder,
        );
      default:
        return StatusBadge(
          label: status,
          backgroundColor: AppColors.surfaceDim,
          textColor: AppColors.textSecondary,
        );
    }
  }

  factory StatusBadge.fromAMCStatus(String status) {
    switch (status.toUpperCase()) {
      case 'ACTIVE':
        return const StatusBadge(
          label: 'Active AMC',
          backgroundColor: AppColors.successBg,
          textColor: AppColors.success,
          borderColor: AppColors.successBorder,
        );
      case 'EXHAUSTED':
        return const StatusBadge(
          label: 'Visits used up',
          backgroundColor: AppColors.warningBg,
          textColor: AppColors.warning,
        );
      case 'EXPIRED':
        return const StatusBadge(
          label: 'Expired',
          backgroundColor: AppColors.surfaceDim,
          textColor: AppColors.textSecondary,
        );
      case 'CANCELLED':
        return const StatusBadge(
          label: 'Cancelled',
          backgroundColor: AppColors.errorBg,
          textColor: AppColors.error,
          borderColor: AppColors.errorBorder,
        );
      default:
        return StatusBadge(
          label: status,
          backgroundColor: AppColors.surfaceDim,
          textColor: AppColors.textSecondary,
        );
    }
  }

  String display(BuildContext context) {
    if (Localizations.localeOf(context).languageCode != 'gu') return label;
    return const {
          'Scheduled': 'નક્કી થયેલ',
          'Assigned': 'સોંપેલ',
          'In Progress': 'ચાલુ',
          'Completed': 'પૂર્ણ',
          'Cancelled': 'રદ',
          'Reschedule Req': 'તારીખ બદલવાની વિનંતી',
          'Paid': 'ચૂકવેલ',
          'Partially Paid': 'આંશિક ચુકવણી',
          'Unpaid': 'બાકી',
          'Active AMC': 'ચાલુ કરાર',
          'Expired': 'મુદત પૂરી',
          'Visits used up': 'બધી મુલાકાત પૂરી થઈ',
        }[label] ??
        label;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(9999),
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1)
            : null,
      ),
      child: Text(
        display(context),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: textColor,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}

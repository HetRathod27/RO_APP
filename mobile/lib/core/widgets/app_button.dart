import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

enum AppButtonVariant { primary, secondary, destructive, text }

class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final AppButtonVariant variant;
  final double? width;
  final double height;

  const AppButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.width,
    this.height = 50,
  });

  @override
  Widget build(BuildContext context) {
    if (variant == AppButtonVariant.text) {
      return TextButton(
        onPressed: isLoading ? null : onPressed,
        child: Text(
          text,
          style: const TextStyle(
            fontFamilyFallback: ['NotoSansGujarati'],
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    final isDestructive = variant == AppButtonVariant.destructive;
    final isSecondary = variant == AppButtonVariant.secondary;

    final bgColor = isDestructive
        ? AppColors.errorBg
        : isSecondary
        ? Colors.transparent
        : AppColors.primary;

    final fgColor = isDestructive
        ? AppColors.error
        : isSecondary
        ? AppColors.primary
        : AppColors.textOnPrimary;

    final borderColor = isDestructive
        ? AppColors.errorBorder
        : isSecondary
        ? AppColors.primary
        : Colors.transparent;

    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: height,
        minWidth: width ?? double.infinity,
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: bgColor,
          foregroundColor: fgColor,
          elevation: 0,
          side: BorderSide(color: borderColor, width: isSecondary ? 1.5 : 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10),
        ),
        onPressed: isLoading ? null : onPressed,
        child: isLoading
            ? SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(fgColor),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: fgColor),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      text,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamilyFallback: const ['NotoSansGujarati'],
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: fgColor,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

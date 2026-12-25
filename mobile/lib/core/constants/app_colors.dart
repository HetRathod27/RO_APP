import 'package:flutter/material.dart';

/// Shared Sterling palette for sunlight-readable controls and surfaces.
class AppColors {
  static const Color ocean = Color(0xFF08375C);
  static const Color aqua = Color(0xFF48E1D1);
  static const Color mist = Color(0xFFE1F4F6);
  // Brand colors
  static const Color primary = Color(0xFF006D71); // Deep Teal
  static const Color primaryContainer = Color(0xFF005C82);
  static const Color primaryLight = Color(0xFF005C82);
  static const Color secondary = Color(0xFF006B62); // Aqua
  static const Color secondaryContainer = Color(0xFFC6F4EC);

  // Background and Surfaces
  static const Color background = Color(0xFFF1F6FA); // Anti-glare cool canvas
  static const Color surface = Color(0xFFFFFFFF); // Pure white elevated card
  static const Color surfaceDim = Color(0xFFE1EFF5);
  static const Color border = Color(0xFFCDDEE8); // Hairline border
  static const Color divider = Color(0xFFD6E7ED);

  // Typography Neutrals
  static const Color textPrimary = Color(0xFF092E49); // Deep Navy WCAG AAA
  static const Color textSecondary = Color(0xFF415F71); // Slate subtitle
  static const Color textTertiary = Color(0xFF526C7B); // Subtitle tertiary
  static const Color textMuted = Color(0xFF526C7B);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Status & Semantic Colors
  static const Color success = Color(0xFF00745A);
  static const Color successBg = Color(0xFFECFDF5);
  static const Color successBorder = Color(0xFFA7F3D0);

  static const Color warning = Color(0xFF965000);
  static const Color warningBg = Color(0xFFFFFBEB);
  static const Color warningBorder = Color(0xFFFDE68A);

  static const Color error = Color(0xFFBC263F);
  static const Color errorBg = Color(0xFFFEF2F2);
  static const Color errorBorder = Color(0xFFFECACA);

  static const Color info = Color(0xFF00689D);
  static const Color infoBg = Color(0xFFF0F9FF);
  static const Color infoBorder = Color(0xFFBAE6FD);
}

abstract final class AppLayout {
  static const gap = 12.0;
  static const inset = 16.0;
  static const radius = 14.0;
  static const target = 48.0;
  static const desktopWidth = 1080.0;
  static const twoColumns = 720.0;
  static const railBreakpoint = 960.0;
  static const railWidth = 216.0;
  static const section = 20.0;
  static const small = 8.0;
  static const page = EdgeInsets.all(inset);
  static const listWithAction = EdgeInsets.fromLTRB(inset, small, inset, 96);
  static const iconTile = BoxDecoration(
    color: AppColors.mist,
    borderRadius: corners,
  );
  static const sheetRadius = BorderRadius.vertical(top: Radius.circular(22));
  static const corners = BorderRadius.all(Radius.circular(radius));
}

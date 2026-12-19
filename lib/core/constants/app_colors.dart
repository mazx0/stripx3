import 'package:flutter/material.dart';

/// Shared ink-and-blue palette for desktop and mobile.
class AppColors {
  AppColors._();

  static const Color background = Color(0xFF0A0D12);
  static const Color surface = Color(0xFF10151D);
  static const Color surfaceElevated = Color(0xFF171E29);
  static const Color surfaceHighlight = Color(0xFF202A38);

  static const Color border = Color(0xFF252E3B);
  static const Color borderHover = Color(0xFF354255);
  static const Color borderAccent = Color(0x664F8CFF);

  static const Color accent = Color(0xFF4F8CFF);
  static const Color accentMuted = Color(0x224F8CFF);
  static const Color accentHover = Color(0xFF75A5FF);
  static const Color secondaryAccent = Color(0xFF75A5FF);
  static const Color accentGlow = Color(0x334F8CFF);

  static const Color success = Color(0xFF39C98A);
  static const Color successMuted = Color(0x2239C98A);
  static const Color warning = Color(0xFFFFC35A);
  static const Color warningMuted = Color(0x22FFC35A);
  static const Color error = Color(0xFFFF647C);
  static const Color errorMuted = Color(0x22FF647C);

  static const Color textPrimary = Color(0xFFF4F7FB);
  static const Color textSecondary = Color(0xFFAAB5C4);
  static const Color textTertiary = Color(0xFF778497);
  static const Color textMuted = Color(0xFF566273);

  static const List<Color> presetColors = [
    Color(0xFF4F8CFF),
    Color(0xFF20B8E8),
    Color(0xFF8B72F8),
    Color(0xFFEC6BA8),
    Color(0xFFEF6262),
    Color(0xFFFFB454),
    Color(0xFF48C98A),
    Color(0xFFFFFFFF),
    Color(0xFFFFE9C6),
  ];
}

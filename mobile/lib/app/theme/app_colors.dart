import 'package:flutter/material.dart';

/// Brand & UI palette aligned with the WaitLess Stitch design system.
class AppColors {
  AppColors._();

  // Brand (Deep Midnight Navy + Flame Orange from logo)
  static const Color primary = Color(0xFF0E1B33);
  static const Color primaryLight = Color(0xFF243049);
  static const Color primaryDark = Color(0xFF081020);
  static const Color primarySurface = Color(0xFFD8E2FF);

  static const Color secondary = Color(0xFF243049);
  static const Color secondarySurface = Color(0xFFEBF1FF);

  static const Color accent = Color(0xFFFA5A0F);
  static const Color accentDeep = Color(0xFFC94100);
  static const Color accentLight = Color(0xFFFF8C42);
  static const Color accentSurface = Color(0xFFFFEDE8);
  static const Color onAccentContainer = Color(0xFF5B1A00);

  // Surfaces
  static const Color background = Color(0xFFF6F8FC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFEEF2F8);

  // Typography
  static const Color textPrimary = Color(0xFF0E1B33);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);

  // Subtle divider / input border (NOT used as card outlines)
  static const Color border = Color(0xFFE2E8F0);

  // Semantic status
  static const Color success = Color(0xFF15803D);
  static const Color successSurface = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFB45309);
  static const Color warningSurface = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFBA1A1A);
  static const Color errorSurface = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF410002);

  // Subtle ambient shadow for borderless cards
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0D0E1B33),
      blurRadius: 20,
      offset: Offset(0, 4),
    ),
    BoxShadow(
      color: Color(0x060E1B33),
      blurRadius: 6,
      offset: Offset(0, 1),
    ),
  ];

  static const List<BoxShadow> heroShadow = [
    BoxShadow(
      color: Color(0x1F0E1B33),
      blurRadius: 24,
      offset: Offset(0, 10),
    ),
  ];
}

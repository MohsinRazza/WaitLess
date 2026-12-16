import 'package:flutter/material.dart';

/// Brand palette derived from the WaitLess logo (cobalt/sky clock + coral ticket).
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF1D5FD6);
  static const Color primaryLight = Color(0xFF168AE0);
  static const Color primaryDark = Color(0xFF163A8A);
  static const Color primarySurface = Color(0xFFEFF5FF);

  static const Color accent = Color(0xFFFA6448);
  static const Color accentLight = Color(0xFFFF8C42);
  static const Color accentSurface = Color(0xFFFFF3EE);

  static const Color background = Color(0xFFF6F8FC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF1F5F9);

  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);

  static const Color border = Color(0xFFE2E8F0);

  static const Color success = Color(0xFF10B981);
  static const Color successSurface = Color(0xFFECFDF5);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningSurface = Color(0xFFFFFBEB);
  static const Color error = Color(0xFFEF4444);
  static const Color errorSurface = Color(0xFFFEF2F2);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryDark, primary, primaryLight],
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
  );

  static const LinearGradient ticketGradient = LinearGradient(
    colors: [accentLight, accent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

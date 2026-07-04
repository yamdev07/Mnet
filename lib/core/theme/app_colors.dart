import 'package:flutter/material.dart';

/// Palette centralisée de Mnet — verts frais + neutres doux pour un rendu net.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF16A34A); // green 600
  static const Color primaryDark = Color(0xFF15803D); // green 700
  static const Color primaryLight = Color(0xFFDCFCE7); // green 100
  static const Color accent = Color(0xFFF59E0B); // amber 500
  static const Color accentLight = Color(0xFFFEF3C7); // amber 100

  static const Color background = Color(0xFFF6F7F9);
  static const Color surface = Colors.white;
  static const Color border = Color(0xFFECEEF1);

  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textFaint = Color(0xFF9CA3AF);

  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFDC2626);
}

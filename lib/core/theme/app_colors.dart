import 'package:flutter/material.dart';

/// Palette centralisée de Mnet.
/// Le vert évoque l'agriculture ; l'orange sert d'accent (commandes, alertes).
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF2E7D32); // green 800
  static const Color primaryDark = Color(0xFF1B5E20);
  static const Color primaryLight = Color(0xFFE8F5E9);
  static const Color accent = Color(0xFFEF6C00); // orange 800

  static const Color background = Color(0xFFFAFAFA);
  static const Color surface = Colors.white;

  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF757575);

  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFF9A825);
  static const Color danger = Color(0xFFC62828);
}

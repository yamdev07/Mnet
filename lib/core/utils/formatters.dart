import 'package:intl/intl.dart';
import '../config/app_config.dart';

/// Fonctions de formatage réutilisables (prix, dates).
class Formatters {
  Formatters._();

  static final NumberFormat _price =
      NumberFormat.decimalPattern('fr_FR');

  /// Ex : `1500` -> `1 500 FCFA`.
  static String price(num value) =>
      '${_price.format(value)} ${AppConfig.currency}';

  /// Prix compact pour les petites cartes : `22 000` -> `22 k`.
  static String priceCompact(num value) => value >= 1000
      ? '${(value / 1000).toStringAsFixed(value % 1000 == 0 ? 0 : 1)} k'
          ' ${AppConfig.currency}'
      : price(value);

  /// Ex : `1500` avec unité `kg` -> `1 500 FCFA / kg`.
  static String pricePerUnit(num value, String unit) =>
      '${price(value)} / $unit';

  /// Date courte lisible (ex : `04 juil.`).
  static String shortDate(DateTime date) =>
      DateFormat('dd MMM', 'fr_FR').format(date);

  /// Ancienneté lisible d'une publication (ex : `il y a 3 h`, `hier`).
  static String relativeTime(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'à l\'instant';
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'il y a ${diff.inHours} h';
    if (diff.inDays == 1) return 'hier';
    if (diff.inDays < 7) return 'il y a ${diff.inDays} j';
    return shortDate(date);
  }

  /// Distance en km avec une décimale (ex : `3.4 km`).
  static String distanceKm(double km) =>
      km < 1 ? '${(km * 1000).round()} m' : '${km.toStringAsFixed(1)} km';
}

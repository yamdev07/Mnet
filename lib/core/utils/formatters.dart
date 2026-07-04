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

  /// Ex : `1500` avec unité `kg` -> `1 500 FCFA / kg`.
  static String pricePerUnit(num value, String unit) =>
      '${price(value)} / $unit';

  /// Date courte lisible (ex : `04 juil.`).
  static String shortDate(DateTime date) =>
      DateFormat('dd MMM', 'fr_FR').format(date);

  /// Distance en km avec une décimale (ex : `3.4 km`).
  static String distanceKm(double km) =>
      km < 1 ? '${(km * 1000).round()} m' : '${km.toStringAsFixed(1)} km';
}

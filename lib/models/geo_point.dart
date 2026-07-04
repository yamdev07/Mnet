import 'dart:math' as math;

/// Point géographique (latitude/longitude) avec un libellé lisible.
/// Sert à la géolocalisation « producteurs proches » (PostGIS côté serveur).
class GeoPoint {
  final double latitude;
  final double longitude;
  final String label;

  const GeoPoint({
    required this.latitude,
    required this.longitude,
    this.label = '',
  });

  /// Distance à vol d'oiseau (formule de haversine), en kilomètres.
  double distanceKmTo(GeoPoint other) {
    const earthRadiusKm = 6371.0;
    final dLat = _rad(other.latitude - latitude);
    final dLng = _rad(other.longitude - longitude);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_rad(latitude)) *
            math.cos(_rad(other.latitude)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return earthRadiusKm * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  static double _rad(double deg) => deg * math.pi / 180;

  factory GeoPoint.fromJson(Map<String, dynamic> json) => GeoPoint(
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        label: json['label'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
        'label': label,
      };
}

import '../models/geo_point.dart';
import '../models/product.dart';
import 'mock/mock_data.dart';

/// Calculs de proximité (« producteurs proches »). Côté serveur, ces requêtes
/// seront faites en PostGIS ; ici on utilise la distance de haversine.
class GeoService {
  GeoService._();
  static final GeoService instance = GeoService._();

  /// Position simulée de l'utilisateur courant.
  GeoPoint get currentPosition => MockData.cotonou;

  /// Trie une liste de produits du plus proche au plus loin d'un point.
  List<Product> sortByDistance(List<Product> products, GeoPoint from) {
    final copy = [...products];
    copy.sort((a, b) {
      final da = a.localisation?.distanceKmTo(from) ?? double.infinity;
      final db = b.localisation?.distanceKmTo(from) ?? double.infinity;
      return da.compareTo(db);
    });
    return copy;
  }

  double? distanceKm(GeoPoint? point) =>
      point == null ? null : point.distanceKmTo(currentPosition);
}

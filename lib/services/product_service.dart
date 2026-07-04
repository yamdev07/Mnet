import '../models/enums.dart';
import '../models/product.dart';
import 'mock/mock_data.dart';

/// Accès au catalogue : recherche, filtres, gestion des offres d'un vendeur.
/// Implémentation simulée ; branchera `GET/POST /products` en lot L2.
class ProductService {
  ProductService._();
  static final ProductService instance = ProductService._();

  final List<Product> _products = [...MockData.products];

  /// Recherche filtrée (type de culture, prix max, disponibilité).
  Future<List<Product>> search({
    String? query,
    String? typeCulture,
    double? prixMax,
    bool disponibleUniquement = false,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return _products.where((p) {
      if (query != null && query.isNotEmpty) {
        final q = query.toLowerCase();
        if (!p.titre.toLowerCase().contains(q) &&
            !p.typeCulture.toLowerCase().contains(q)) {
          return false;
        }
      }
      if (typeCulture != null && p.typeCulture != typeCulture) return false;
      if (prixMax != null && p.prix > prixMax) return false;
      if (disponibleUniquement &&
          p.disponibilite != Availability.disponible) {
        return false;
      }
      return true;
    }).toList();
  }

  /// Offres publiées par un vendeur donné.
  Future<List<Product>> byVendeur(String vendeurId) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return _products.where((p) => p.vendeurId == vendeurId).toList();
  }

  /// Ajoute une offre localement (sera un POST /products).
  Future<Product> create(Product product) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _products.insert(0, product);
    return product;
  }

  /// Supprime une offre.
  Future<void> delete(String id) async {
    _products.removeWhere((p) => p.id == id);
  }

  /// Liste des types de cultures disponibles (pour les filtres).
  List<String> get culturesDisponibles =>
      _products.map((p) => p.typeCulture).toSet().toList()..sort();
}

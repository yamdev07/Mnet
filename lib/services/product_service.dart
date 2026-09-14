import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../models/product.dart';

/// Catalogue, branché sur le backend réel (`/products`).
class ProductService {
  ProductService._();
  static final ProductService instance = ProductService._();

  List<String> _cultures = [];

  /// Cultures rencontrées lors de la dernière recherche (pour les filtres).
  List<String> get culturesDisponibles => _cultures;

  Future<List<Product>> search({
    String? query,
    String? typeCulture,
    double? prixMax,
    bool disponibleUniquement = false,
  }) async {
    final res = await ApiClient.instance.dio.get(
      ApiEndpoints.products,
      queryParameters: {
        if (query != null && query.isNotEmpty) 'query': query,
        if (typeCulture != null) 'type': typeCulture,
        if (disponibleUniquement) 'dispo': 'true',
      },
    );
    final list = (res.data['products'] as List)
        .map((e) => Product.fromJson(e as Map<String, dynamic>))
        .toList();
    _cultures = list.map((p) => p.typeCulture).toSet().toList()..sort();
    if (prixMax != null) {
      return list.where((p) => p.prix <= prixMax).toList();
    }
    return list;
  }

  Future<List<Product>> byVendeur(String vendeurId) async {
    final res = await ApiClient.instance.dio.get(
      ApiEndpoints.products,
      queryParameters: {'vendeur': vendeurId},
    );
    return (res.data['products'] as List)
        .map((e) => Product.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Product> create(Product product) async {
    final res = await ApiClient.instance.dio.post(
      ApiEndpoints.products,
      data: {
        'titre': product.titre,
        'type_culture': product.typeCulture,
        'description': product.description,
        'prix': product.prix,
        'unite': product.unite.name,
        'quantite_disponible': product.quantiteDisponible,
        'disponibilite': product.disponibilite.name,
        'saisonnalite': product.saisonnalite,
        'localisation': product.localisation?.toJson(),
        'photos': product.photos,
      },
    );
    return Product.fromJson(res.data as Map<String, dynamic>);
  }

  Future<Product> byId(String id) async {
    final res = await ApiClient.instance.dio.get(ApiEndpoints.product(id));
    return Product.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> delete(String id) async {
    await ApiClient.instance.dio.delete(ApiEndpoints.product(id));
  }
}

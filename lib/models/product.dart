import 'enums.dart';
import 'geo_point.dart';

/// Offre de produit publiée par un vendeur (producteur/entreprise).
class Product {
  final String id;
  final String vendeurId;
  final String vendeurNom;
  final String titre;
  final String typeCulture;
  final String description;
  final double prix;
  final ProductUnit unite;
  final double quantiteDisponible;
  final Availability disponibilite;
  final String? saisonnalite;
  final GeoPoint? localisation;
  final List<String> photos;

  const Product({
    required this.id,
    required this.vendeurId,
    required this.vendeurNom,
    required this.titre,
    required this.typeCulture,
    this.description = '',
    required this.prix,
    required this.unite,
    required this.quantiteDisponible,
    this.disponibilite = Availability.disponible,
    this.saisonnalite,
    this.localisation,
    this.photos = const [],
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['id'] as String,
        vendeurId: json['vendeur_id'] as String,
        vendeurNom: json['vendeur_nom'] as String? ?? '',
        titre: json['titre'] as String,
        typeCulture: json['type_culture'] as String,
        description: json['description'] as String? ?? '',
        prix: (json['prix'] as num).toDouble(),
        unite: ProductUnitX.fromApi(json['unite'] as String),
        quantiteDisponible: (json['quantite_disponible'] as num).toDouble(),
        disponibilite: Availability.values.firstWhere(
          (a) => a.name == json['disponibilite'],
          orElse: () => Availability.disponible,
        ),
        saisonnalite: json['saisonnalite'] as String?,
        localisation: json['localisation'] == null
            ? null
            : GeoPoint.fromJson(json['localisation'] as Map<String, dynamic>),
        photos: (json['photos'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            const [],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'vendeur_id': vendeurId,
        'vendeur_nom': vendeurNom,
        'titre': titre,
        'type_culture': typeCulture,
        'description': description,
        'prix': prix,
        'unite': unite.name,
        'quantite_disponible': quantiteDisponible,
        'disponibilite': disponibilite.name,
        'saisonnalite': saisonnalite,
        'localisation': localisation?.toJson(),
        'photos': photos,
      };
}

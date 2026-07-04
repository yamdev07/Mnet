import 'geo_point.dart';

/// Publication du fil d'actualité.
///
/// ⭐ Règle métier : dans l'UI, [lieuLibelle] est affiché EN TÊTE du post,
/// avant le nom de l'auteur (voir cahier de charge + CONCEPTION_TECHNIQUE.md §4).
class Post {
  final String id;
  final String auteurId;
  final String auteurNom;
  final String lieuLibelle;
  final GeoPoint? localisation;
  final String contenu;
  final String? productId;
  final List<String> photos;
  final DateTime createdAt;

  const Post({
    required this.id,
    required this.auteurId,
    required this.auteurNom,
    required this.lieuLibelle,
    this.localisation,
    required this.contenu,
    this.productId,
    this.photos = const [],
    required this.createdAt,
  });

  factory Post.fromJson(Map<String, dynamic> json) => Post(
        id: json['id'] as String,
        auteurId: json['auteur_id'] as String,
        auteurNom: json['auteur_nom'] as String? ?? '',
        lieuLibelle: json['lieu_libelle'] as String,
        localisation: json['localisation'] == null
            ? null
            : GeoPoint.fromJson(json['localisation'] as Map<String, dynamic>),
        contenu: json['contenu'] as String,
        productId: json['product_id'] as String?,
        photos: (json['photos'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            const [],
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'auteur_id': auteurId,
        'auteur_nom': auteurNom,
        'lieu_libelle': lieuLibelle,
        'localisation': localisation?.toJson(),
        'contenu': contenu,
        'product_id': productId,
        'photos': photos,
        'created_at': createdAt.toIso8601String(),
      };
}

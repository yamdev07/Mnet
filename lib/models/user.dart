import 'enums.dart';
import 'geo_point.dart';

/// Utilisateur Mnet. Un seul modèle porte le rôle (producteur/acheteur/admin),
/// afin qu'un compte puisse évoluer sans migration (CONCEPTION_TECHNIQUE.md §4).
class User {
  final String id;
  final UserRole role;
  final String nom;
  final String telephone;
  final String? email;
  final GeoPoint? localisation;
  final String? adresseTexte;

  /// Renseignés uniquement pour les producteurs.
  final List<String> cultures;
  final String? saisonnalite;

  final double noteMoyenne;
  final bool verifie;

  const User({
    required this.id,
    required this.role,
    required this.nom,
    required this.telephone,
    this.email,
    this.localisation,
    this.adresseTexte,
    this.cultures = const [],
    this.saisonnalite,
    this.noteMoyenne = 0,
    this.verifie = false,
  });

  bool get isProducteur => role == UserRole.producteur;

  User copyWith({
    String? nom,
    String? telephone,
    String? email,
    GeoPoint? localisation,
    String? adresseTexte,
    List<String>? cultures,
    String? saisonnalite,
    double? noteMoyenne,
    bool? verifie,
  }) =>
      User(
        id: id,
        role: role,
        nom: nom ?? this.nom,
        telephone: telephone ?? this.telephone,
        email: email ?? this.email,
        localisation: localisation ?? this.localisation,
        adresseTexte: adresseTexte ?? this.adresseTexte,
        cultures: cultures ?? this.cultures,
        saisonnalite: saisonnalite ?? this.saisonnalite,
        noteMoyenne: noteMoyenne ?? this.noteMoyenne,
        verifie: verifie ?? this.verifie,
      );

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json['id'] as String,
        role: UserRoleX.fromApi(json['role'] as String),
        nom: json['nom'] as String,
        telephone: json['telephone'] as String,
        email: json['email'] as String?,
        localisation: json['localisation'] == null
            ? null
            : GeoPoint.fromJson(json['localisation'] as Map<String, dynamic>),
        adresseTexte: json['adresse_texte'] as String?,
        cultures: (json['cultures'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            const [],
        saisonnalite: json['saisonnalite'] as String?,
        noteMoyenne: (json['note_moyenne'] as num?)?.toDouble() ?? 0,
        verifie: json['verifie'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role.api,
        'nom': nom,
        'telephone': telephone,
        'email': email,
        'localisation': localisation?.toJson(),
        'adresse_texte': adresseTexte,
        'cultures': cultures,
        'saisonnalite': saisonnalite,
        'note_moyenne': noteMoyenne,
        'verifie': verifie,
      };
}

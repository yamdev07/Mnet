import 'enums.dart';
import 'order_item.dart';

/// Commande passée par un acheteur auprès d'un vendeur.
class Order {
  final String id;
  final String acheteurId;
  final String acheteurNom;
  final String vendeurId;
  final String vendeurNom;
  final List<OrderItem> lignes;
  final OrderStatus statut;
  final DateTime createdAt;

  const Order({
    required this.id,
    required this.acheteurId,
    this.acheteurNom = '',
    required this.vendeurId,
    required this.vendeurNom,
    required this.lignes,
    this.statut = OrderStatus.enAttente,
    required this.createdAt,
  });

  double get montantTotal =>
      lignes.fold(0, (sum, l) => sum + l.sousTotal);

  /// Statut final (plus aucune action possible).
  bool get estClose =>
      statut == OrderStatus.livree || statut == OrderStatus.annulee;

  factory Order.fromJson(Map<String, dynamic> json) => Order(
        id: json['id'] as String,
        acheteurId: json['acheteur_id'] as String,
        acheteurNom: json['acheteur_nom'] as String? ?? '',
        vendeurId: json['vendeur_id'] as String,
        vendeurNom: json['vendeur_nom'] as String? ?? '',
        lignes: (json['lignes'] as List<dynamic>)
            .map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        statut: OrderStatus.values.firstWhere(
          (s) => s.name == json['statut'],
          orElse: () => OrderStatus.enAttente,
        ),
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'acheteur_id': acheteurId,
        'acheteur_nom': acheteurNom,
        'vendeur_id': vendeurId,
        'vendeur_nom': vendeurNom,
        'lignes': lignes.map((e) => e.toJson()).toList(),
        'statut': statut.name,
        'created_at': createdAt.toIso8601String(),
      };
}

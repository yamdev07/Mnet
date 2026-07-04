/// Avis et note (1 à 5) laissés par un utilisateur sur un autre,
/// idéalement rattachés à une commande réelle.
class Review {
  final String id;
  final String auteurId;
  final String auteurNom;
  final String cibleId;
  final String? orderId;
  final int note;
  final String commentaire;
  final DateTime createdAt;

  const Review({
    required this.id,
    required this.auteurId,
    required this.auteurNom,
    required this.cibleId,
    this.orderId,
    required this.note,
    this.commentaire = '',
    required this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> json) => Review(
        id: json['id'] as String,
        auteurId: json['auteur_id'] as String,
        auteurNom: json['auteur_nom'] as String? ?? '',
        cibleId: json['cible_id'] as String,
        orderId: json['order_id'] as String?,
        note: json['note'] as int,
        commentaire: json['commentaire'] as String? ?? '',
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'auteur_id': auteurId,
        'auteur_nom': auteurNom,
        'cible_id': cibleId,
        'order_id': orderId,
        'note': note,
        'commentaire': commentaire,
        'created_at': createdAt.toIso8601String(),
      };
}

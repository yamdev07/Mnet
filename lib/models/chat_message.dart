/// Message du chat public (ambiance marché réel, disponible 24h).
/// Les salons regroupent les échanges par lieu/marché (voir §4).
class ChatMessage {
  final String id;
  final String salonId;
  final String auteurId;
  final String auteurNom;
  final String contenu;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.salonId,
    required this.auteurId,
    required this.auteurNom,
    required this.contenu,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: json['id'] as String,
        salonId: json['salon_id'] as String,
        auteurId: json['auteur_id'] as String,
        auteurNom: json['auteur_nom'] as String? ?? '',
        contenu: json['contenu'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'salon_id': salonId,
        'auteur_id': auteurId,
        'auteur_nom': auteurNom,
        'contenu': contenu,
        'created_at': createdAt.toIso8601String(),
      };
}

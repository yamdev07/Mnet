/// Notification utilisateur (nouvelle offre, confirmation de commande,
/// rappel de livraison…). Nommée `AppNotification` pour ne pas entrer en
/// conflit avec les types `Notification` de Flutter.
class AppNotification {
  final String id;
  final String userId;
  final String type;
  final String titre;
  final String message;
  final bool lu;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.userId,
    required this.type,
    required this.titre,
    required this.message,
    this.lu = false,
    required this.createdAt,
  });

  AppNotification copyWith({bool? lu}) => AppNotification(
        id: id,
        userId: userId,
        type: type,
        titre: titre,
        message: message,
        lu: lu ?? this.lu,
        createdAt: createdAt,
      );

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        type: json['type'] as String,
        titre: json['titre'] as String,
        message: json['message'] as String,
        lu: json['lu'] as bool? ?? false,
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'type': type,
        'titre': titre,
        'message': message,
        'lu': lu,
        'created_at': createdAt.toIso8601String(),
      };
}

import 'package:flutter/foundation.dart';
import '../models/chat_message.dart';
import 'mock/mock_data.dart';

/// Chat public en temps réel (ambiance marché, 24h).
/// Expose les messages via un [ValueNotifier] ; branchera le WebSocket `/ws`
/// (`chat:join`, `chat:message`) en lot L5.
class ChatService {
  ChatService._();
  static final ChatService instance = ChatService._();

  final ValueNotifier<List<ChatMessage>> messages =
      ValueNotifier<List<ChatMessage>>([...MockData.chat]);

  Future<void> send({
    required String salonId,
    required String auteurId,
    required String auteurNom,
    required String contenu,
  }) async {
    final message = ChatMessage(
      id: 'm_${DateTime.now().microsecondsSinceEpoch}',
      salonId: salonId,
      auteurId: auteurId,
      auteurNom: auteurNom,
      contenu: contenu,
      createdAt: DateTime.now(),
    );
    messages.value = [...messages.value, message];
  }
}

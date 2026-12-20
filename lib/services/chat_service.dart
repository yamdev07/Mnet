import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../core/config/app_config.dart';
import '../models/chat_message.dart';

/// Chat public en temps réel (ambiance marché, 24h).
///
/// Se connecte au relais WebSocket servi par `tools/dev_server.dart` sur le
/// même hôte que la page (`/ws`) : tous les appareils du réseau voient les
/// mêmes messages instantanément. Si le relais est indisponible, l'envoi
/// bascule en local pour ne pas bloquer l'interface.
class ChatService {
  ChatService._();
  static final ChatService instance = ChatService._();

  final ValueNotifier<List<ChatMessage>> messages =
      ValueNotifier<List<ChatMessage>>([]);
  final ValueNotifier<bool> connected = ValueNotifier<bool>(false);

  WebSocketChannel? _channel;
  bool _connecting = false;

  /// URL du relais : origine de la page (web) ou AppConfig.wsUrl (natif).
  String get _wsUrl {
    if (!kIsWeb || AppConfig.hasExplicitHost) return AppConfig.wsUrl;
    final base = Uri.base;
    final scheme = base.scheme == 'https' ? 'wss' : 'ws';
    final port = base.hasPort ? base.port : (scheme == 'wss' ? 443 : 80);
    return '$scheme://${base.host}:$port/ws';
  }

  void ensureConnected() {
    if (_channel != null || _connecting) return;
    _connecting = true;
    try {
      final channel = WebSocketChannel.connect(Uri.parse(_wsUrl));
      _channel = channel;
      connected.value = true;
      channel.stream.listen(
        _onData,
        onDone: _onDisconnect,
        onError: (_) => _onDisconnect(),
        cancelOnError: true,
      );
    } catch (_) {
      _onDisconnect();
    } finally {
      _connecting = false;
    }
  }

  void _onData(dynamic data) {
    if (data is! String) return;
    try {
      final msg = ChatMessage.fromJson(
          jsonDecode(data) as Map<String, dynamic>);
      _append(msg);
    } catch (_) {
      // message ignoré si illisible
    }
  }

  void _onDisconnect() {
    connected.value = false;
    _channel = null;
  }

  void _append(ChatMessage message) {
    if (messages.value.any((m) => m.id == message.id)) return;
    messages.value = [...messages.value, message];
  }

  Future<void> send({
    required String salonId,
    required String auteurId,
    required String auteurNom,
    required String contenu,
  }) async {
    final message = ChatMessage(
      id: 'm_${DateTime.now().microsecondsSinceEpoch}_$auteurId',
      salonId: salonId,
      auteurId: auteurId,
      auteurNom: auteurNom,
      contenu: contenu,
      createdAt: DateTime.now(),
    );
    final channel = _channel;
    if (channel != null && connected.value) {
      // Le message reviendra via le relais et sera ajouté à ce moment-là.
      channel.sink.add(jsonEncode(message.toJson()));
    } else {
      _append(message); // repli local si le relais est absent
    }
  }
}

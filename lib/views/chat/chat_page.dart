import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/chat_message.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../widgets/content_width.dart';
import '../../widgets/empty_state.dart';

/// Chat public en temps réel (ambiance marché, ouvert 24h).
/// Un seul salon « général » au démarrage ; les salons par lieu viendront ensuite.
class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  static const _salon = 'general';

  @override
  void initState() {
    super.initState();
    // Rejoint le relais WebSocket du marché (temps réel, partagé).
    ChatService.instance.ensureConnected();
    ChatService.instance.messages.addListener(_scrollToEnd);
  }

  @override
  void dispose() {
    ChatService.instance.messages.removeListener(_scrollToEnd);
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Garde le dernier message visible à l'arrivée d'un nouveau.
  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _send() {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    final user = AuthService.instance.currentUser.value;
    ChatService.instance.send(
      salonId: _salon,
      auteurId: user?.id ?? 'anon',
      auteurNom: user?.nom ?? 'Invité',
      contenu: text,
    );
    _ctrl.clear();
    _scrollToEnd();
  }

  @override
  Widget build(BuildContext context) {
    final myId = AuthService.instance.currentUser.value?.id;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 66,
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primary, AppColors.primaryDark],
                ),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(Icons.forum, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Place du marché',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    height: 1.1,
                  ),
                ),
                ValueListenableBuilder<bool>(
                  valueListenable: ChatService.instance.connected,
                  builder: (context, online, _) => Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color:
                              online ? AppColors.success : AppColors.textFaint,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        online ? 'en direct' : 'hors ligne',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ValueListenableBuilder<List<ChatMessage>>(
              valueListenable: ChatService.instance.messages,
              builder: (context, messages, _) {
                if (messages.isEmpty) {
                  return const EmptyState(
                    icon: Icons.forum_outlined,
                    message: 'Le marché est calme.\n'
                        'Lancez la conversation !',
                  );
                }
                return ContentWidth(
                  child: ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    itemCount: messages.length,
                    itemBuilder: (context, i) {
                      final m = messages[i];
                      final prev = i == 0 ? null : messages[i - 1];
                      return _Bubble(
                        message: m,
                        mine: m.auteurId == myId,
                        // On masque l'auteur si c'est le même qu'au-dessus.
                        showAuthor: prev?.auteurId != m.auteurId,
                      );
                    },
                  ),
                );
              },
            ),
          ),
          _Composer(controller: _ctrl, onSend: _send),
        ],
      ),
    );
  }
}

/// Bulle de message façon messagerie : la mienne à droite en vert plein,
/// celles des autres à gauche en blanc bordé.
class _Bubble extends StatelessWidget {
  final ChatMessage message;
  final bool mine;
  final bool showAuthor;

  const _Bubble({
    required this.message,
    required this.mine,
    required this.showAuthor,
  });

  static const List<List<Color>> _tints = [
    [Color(0xFF16A34A), Color(0xFF15803D)],
    [Color(0xFFF59E0B), Color(0xFFD97706)],
    [Color(0xFF2563EB), Color(0xFF1D4ED8)],
    [Color(0xFF9333EA), Color(0xFF7E22CE)],
    [Color(0xFF0D9488), Color(0xFF0F766E)],
    [Color(0xFFDB2777), Color(0xFFBE185D)],
  ];

  List<Color> get _tint =>
      _tints[message.auteurNom.codeUnits.fold(0, (a, b) => a + b) %
          _tints.length];

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft: Radius.circular(mine ? 18 : 6),
      bottomRight: Radius.circular(mine ? 6 : 18),
    );
    return Padding(
      padding: EdgeInsets.only(top: showAuthor ? 12 : 3),
      child: Row(
        mainAxisAlignment:
            mine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!mine)
            SizedBox(
              width: 30,
              child: showAuthor
                  ? Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: _tint,
                        ),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Text(
                        _initials(message.auteurNom),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    )
                  : null,
            ),
          if (!mine) const SizedBox(width: 8),
          Flexible(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 330),
              padding: const EdgeInsets.fromLTRB(13, 9, 13, 9),
              decoration: BoxDecoration(
                color: mine ? AppColors.primary : AppColors.surface,
                borderRadius: radius,
                border: mine
                    ? null
                    : Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (showAuthor && !mine)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        message.auteurNom,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: _tint.first,
                        ),
                      ),
                    ),
                  Text(
                    message.contenu,
                    style: TextStyle(
                      color: mine ? Colors.white : const Color(0xFF374151),
                      height: 1.35,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    Formatters.relativeTime(message.createdAt),
                    style: TextStyle(
                      fontSize: 10,
                      color: mine
                          ? Colors.white.withOpacity(0.8)
                          : AppColors.textFaint,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Barre de saisie posée sur une surface blanche, détachée du fil.
class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;

  const _Composer({required this.controller, required this.onSend});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: ContentWidth(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    onSubmitted: (_) => onSend(),
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      hintText: 'Écrire au marché…',
                      contentPadding: EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: onSend,
                    borderRadius: BorderRadius.circular(14),
                    child: const SizedBox(
                      width: 46,
                      height: 46,
                      child: Icon(Icons.send_rounded,
                          color: Colors.white, size: 20),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

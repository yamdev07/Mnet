// Serveur de développement Mnet.
//
// Sert le build web (build/web) ET relaie le chat public en temps réel par
// WebSocket sur le même port (8080, chemin /ws). Ainsi tous les appareils du
// réseau local voient les mêmes messages instantanément.
//
// Lancement :  dart run tools/dev_server.dart
// Accès       :  http://<IP-du-PC>:8080   (WebSocket sur /ws)

import 'dart:convert';
import 'dart:io';

const _port = 8080;
final Directory _webDir = Directory('build/web');

// Clients connectés + court historique renvoyé aux nouveaux arrivants.
final Set<WebSocket> _clients = {};
final List<String> _history = [
  jsonEncode({
    'id': 'srv_welcome',
    'salon_id': 'general',
    'auteur_id': 'srv',
    'auteur_nom': 'Mnet',
    'contenu': 'Bienvenue sur le chat public du marché 👋',
    'created_at': '2026-07-04T09:00:00.000',
  }),
];

Future<void> main() async {
  final server = await HttpServer.bind(InternetAddress.anyIPv4, _port);
  stdout.writeln('Mnet dev server → http://0.0.0.0:$_port  (WS: /ws)');
  await for (final HttpRequest req in server) {
    if (req.uri.path == '/ws') {
      _handleWebSocket(req);
    } else {
      await _serveStatic(req);
    }
  }
}

Future<void> _handleWebSocket(HttpRequest req) async {
  if (!WebSocketTransformer.isUpgradeRequest(req)) {
    req.response.statusCode = HttpStatus.badRequest;
    await req.response.close();
    return;
  }
  final ws = await WebSocketTransformer.upgrade(req);
  _clients.add(ws);
  // Historique récent pour le nouvel arrivant.
  for (final m in _history) {
    ws.add(m);
  }
  ws.listen(
    (data) {
      if (data is! String) return;
      _history.add(data);
      if (_history.length > 60) _history.removeAt(0);
      for (final c in _clients) {
        if (c.readyState == WebSocket.open) c.add(data);
      }
    },
    onDone: () => _clients.remove(ws),
    onError: (_) => _clients.remove(ws),
    cancelOnError: true,
  );
}

Future<void> _serveStatic(HttpRequest req) async {
  var path = req.uri.path;
  if (path == '/' || path.isEmpty) path = '/index.html';
  var file = File('${_webDir.path}$path');
  // Repli SPA : toute route inconnue renvoie index.html.
  if (!file.existsSync()) file = File('${_webDir.path}/index.html');

  final res = req.response;
  if (!file.existsSync()) {
    res.statusCode = HttpStatus.notFound;
    await res.close();
    return;
  }
  res.headers.contentType = _contentType(file.path);
  res.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
  await res.addStream(file.openRead());
  await res.close();
}

ContentType _contentType(String path) {
  switch (path.split('.').last.toLowerCase()) {
    case 'html':
      return ContentType.html;
    case 'js':
      return ContentType('application', 'javascript', charset: 'utf-8');
    case 'json':
      return ContentType('application', 'json', charset: 'utf-8');
    case 'wasm':
      return ContentType('application', 'wasm');
    case 'css':
      return ContentType('text', 'css', charset: 'utf-8');
    case 'png':
      return ContentType('image', 'png');
    case 'jpg':
    case 'jpeg':
      return ContentType('image', 'jpeg');
    case 'ico':
      return ContentType('image', 'x-icon');
    case 'svg':
      return ContentType('image', 'svg+xml');
    case 'ttf':
      return ContentType('font', 'ttf');
    case 'otf':
      return ContentType('font', 'otf');
    case 'woff':
      return ContentType('font', 'woff');
    case 'woff2':
      return ContentType('font', 'woff2');
    default:
      return ContentType('application', 'octet-stream');
  }
}

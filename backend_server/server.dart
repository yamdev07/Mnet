// Mnet — Backend réel (Dart) sur base de données SQLite.
//
// Vrai serveur REST + authentification JWT + base SQL (backend_server/mnet.db),
// partagée par TOUS les appareils du réseau. Sert aussi le build web et relaie
// le chat public (WebSocket /ws) sur le même port. Contrat d'API : voir
// docs/CONCEPTION_TECHNIQUE.md (§5).
//
// Lancement :  dart run backend_server/server.dart   (MNET_PORT=8090 pour changer)
//
// NB qualité démo (à durcir en prod — cible NestJS/PostgreSQL du doc) :
//  - mot de passe haché en SHA-256 salé (prod : argon2/bcrypt)
//  - SQLite embarqué (prod : PostgreSQL + PostGIS)
//  - secret JWT en dur (prod : variable d'environnement)

import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:sqlite3/open.dart';
import 'package:sqlite3/sqlite3.dart';

/// Port : variable d'environnement MNET_PORT, sinon 8080 (repli automatique
/// sur 8090, 8081, 3000 si le port est déjà pris, ex. par Apache/XAMPP).
int _port = int.tryParse(Platform.environment['MNET_PORT'] ?? '') ?? 8080;
const _secret = 'mnet-dev-secret-change-me';
final Directory _webDir = Directory('build/web');
final Random _rng = Random.secure();

late final Database _db;
final Set<WebSocket> _wsClients = {};

Future<void> main() async {
  _openDatabase();
  _migrate();
  _seedIfEmpty();

  final server = await _bind();
  final users = _db.select('SELECT count(*) c FROM users').first['c'];
  final prods = _db.select('SELECT count(*) c FROM products').first['c'];
  stdout.writeln('Mnet backend (SQLite) → http://0.0.0.0:$_port'
      '  (API /api/v1, WS /ws, $users users, $prods produits)');
  // Adresses LAN pour ouvrir l'app depuis un téléphone sur le même Wi-Fi.
  for (final iface in await NetworkInterface.list(type: InternetAddressType.IPv4)) {
    for (final addr in iface.addresses) {
      if (addr.isLoopback) continue;
      stdout.writeln('  → http://${addr.address}:$_port  (${iface.name})');
    }
  }

  await for (final req in server) {
    try {
      await _route(req);
    } catch (e) {
      await _json(req, HttpStatus.internalServerError, {'error': '$e'});
    }
  }
}

Future<HttpServer> _bind() async {
  final candidates = [_port, 8090, 8081, 3000];
  for (final p in candidates) {
    try {
      final s = await HttpServer.bind(InternetAddress.anyIPv4, p);
      _port = p;
      return s;
    } on SocketException {
      stderr.writeln('Port $p déjà utilisé, essai suivant…');
    }
  }
  throw StateError('Aucun port libre parmi $candidates');
}

void _openDatabase() {
  // Charge la librairie native SQLite (copiée dans backend_server/).
  open.overrideFor(OperatingSystem.windows, () {
    for (final p in ['backend_server/sqlite3.dll', 'sqlite3.dll']) {
      try {
        return DynamicLibrary.open(p);
      } catch (_) {}
    }
    return DynamicLibrary.open('sqlite3.dll');
  });
  _db = sqlite3.open('backend_server/mnet.db');
  _db.execute('PRAGMA journal_mode = WAL;');
}

void _migrate() {
  _db.execute('''
    CREATE TABLE IF NOT EXISTS users (
      id TEXT PRIMARY KEY, role TEXT NOT NULL, nom TEXT, telephone TEXT UNIQUE,
      email TEXT, localisation TEXT, adresse_texte TEXT, cultures TEXT,
      saisonnalite TEXT, note_moyenne REAL DEFAULT 0, verifie INTEGER DEFAULT 0,
      salt TEXT NOT NULL, password_hash TEXT NOT NULL,
      created_at TEXT DEFAULT (datetime('now'))
    );
    CREATE TABLE IF NOT EXISTS products (
      id TEXT PRIMARY KEY, vendeur_id TEXT NOT NULL, vendeur_nom TEXT,
      titre TEXT, type_culture TEXT, description TEXT, prix REAL,
      unite TEXT, quantite_disponible REAL, disponibilite TEXT,
      saisonnalite TEXT, localisation TEXT, photos TEXT,
      actif INTEGER DEFAULT 1, created_at TEXT
    );
    CREATE TABLE IF NOT EXISTS orders (
      id TEXT PRIMARY KEY, acheteur_id TEXT, vendeur_id TEXT, vendeur_nom TEXT,
      lignes TEXT, statut TEXT, created_at TEXT
    );
    CREATE TABLE IF NOT EXISTS posts (
      id TEXT PRIMARY KEY, auteur_id TEXT, auteur_nom TEXT, lieu_libelle TEXT,
      localisation TEXT, contenu TEXT, product_id TEXT, photos TEXT,
      created_at TEXT
    );
    CREATE TABLE IF NOT EXISTS messages (
      id TEXT PRIMARY KEY, salon_id TEXT, auteur_id TEXT, auteur_nom TEXT,
      contenu TEXT, created_at TEXT
    );
    CREATE TABLE IF NOT EXISTS reviews (
      id TEXT PRIMARY KEY, auteur_id TEXT, auteur_nom TEXT, cible_id TEXT,
      order_id TEXT, note INTEGER, commentaire TEXT, created_at TEXT
    );
    CREATE TABLE IF NOT EXISTS notifications (
      id TEXT PRIMARY KEY, user_id TEXT, type TEXT, titre TEXT, message TEXT,
      lu INTEGER DEFAULT 0, created_at TEXT
    );
    CREATE TABLE IF NOT EXISTS meta (key TEXT PRIMARY KEY, value TEXT);
  ''');
}

// ---------------------------------------------------------------------------
// Routing
// ---------------------------------------------------------------------------

Future<void> _route(HttpRequest req) async {
  final path = req.uri.path;
  // CORS : l'app peut être servie depuis une autre origine (flutter run -d
  // chrome) ; on autorise tout en dev, y compris le preflight OPTIONS.
  final res = req.response;
  res.headers.set('Access-Control-Allow-Origin', '*');
  res.headers.set('Access-Control-Allow-Methods',
      'GET, POST, PATCH, PUT, DELETE, OPTIONS');
  res.headers.set('Access-Control-Allow-Headers',
      'Content-Type, Authorization');
  if (req.method == 'OPTIONS') {
    res.statusCode = HttpStatus.noContent;
    await res.close();
    return;
  }
  if (path == '/ws') return _handleWs(req);
  if (path.startsWith('/api/')) return _api(req);
  if (path == '/mnet.apk') return _apk(req);
  return _static(req);
}

/// Téléchargement de l'APK Android (build/app/outputs/flutter-apk/) depuis le
/// téléphone : http://<ip-du-pc>:<port>/mnet.apk
Future<void> _apk(HttpRequest req) async {
  final file = File('build/app/outputs/flutter-apk/app-release.apk');
  final res = req.response;
  if (!file.existsSync()) {
    res.statusCode = HttpStatus.notFound;
    res.write('APK absent : lancez `flutter build apk --release`.');
    await res.close();
    return;
  }
  res.headers.contentType =
      ContentType('application', 'vnd.android.package-archive');
  res.headers.set('Content-Disposition', 'attachment; filename="mnet.apk"');
  res.headers.contentLength = file.lengthSync();
  await res.addStream(file.openRead());
  await res.close();
}

Future<void> _api(HttpRequest req) async {
  final segs = req.uri.pathSegments; // ['api','v1',...]
  if (segs.length < 3) return _json(req, 404, {'error': 'not found'});
  switch (segs[2]) {
    case 'auth':
      return _auth(req, segs.length > 3 ? segs[3] : '');
    case 'users':
      return _users(req, segs);
    case 'products':
      return _products(req, segs);
    case 'orders':
      return _orders(req, segs);
    case 'feed':
      return _feed(req);
    case 'reviews':
      return _reviews(req);
    case 'notifications':
      return _notifications(req, segs);
    case 'chat':
      return _json(req, 200, {'messages': _recentMessages()});
    default:
      return _json(req, 404, {'error': 'unknown resource'});
  }
}

// ---------------------------------------------------------------------------
// Auth
// ---------------------------------------------------------------------------

Future<void> _auth(HttpRequest req, String action) async {
  final body = await _body(req);
  if (action == 'register') {
    final tel = (body['telephone'] ?? '').toString().trim();
    final pass = (body['password'] ?? '').toString();
    if (tel.isEmpty || pass.isEmpty) {
      return _json(req, 400, {'error': 'téléphone et mot de passe requis'});
    }
    if (_userByTel(tel) != null) {
      return _json(req, 409, {'error': 'Ce téléphone a déjà un compte'});
    }
    final salt = _newSalt();
    final id = _id('u');
    _db.execute(
      'INSERT INTO users (id, role, nom, telephone, email, localisation, '
      'adresse_texte, cultures, saisonnalite, note_moyenne, verifie, salt, '
      'password_hash) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)',
      [
        id,
        (body['role'] ?? 'acheteur').toString(),
        (body['nom'] ?? '').toString().trim(),
        tel,
        body['email'],
        _enc(body['localisation']),
        body['adresse_texte'],
        _enc((body['cultures'] as List?)?.map((e) => '$e').toList() ?? []),
        body['saisonnalite'],
        0,
        0,
        salt,
        _hash(pass, salt),
      ],
    );
    final user = _userById(id)!;
    return _json(req, 201,
        {'token': _issueJwt(id), 'user': _publicUser(user)});
  }
  if (action == 'login') {
    final tel = (body['telephone'] ?? '').toString().trim();
    final pass = (body['password'] ?? '').toString();
    final user = _userByTel(tel);
    if (user == null || user['password_hash'] != _hash(pass, user['salt'])) {
      return _json(req, 401, {'error': 'Identifiants invalides'});
    }
    return _json(req, 200,
        {'token': _issueJwt(user['id'] as String), 'user': _publicUser(user)});
  }
  return _json(req, 404, {'error': 'auth action inconnue'});
}

// ---------------------------------------------------------------------------
// Users
// ---------------------------------------------------------------------------

Future<void> _users(HttpRequest req, List<String> segs) async {
  final target = segs.length > 3 ? segs[3] : '';
  if (target == 'me') {
    final me = _authUser(req);
    if (me == null) return _json(req, 401, {'error': 'non authentifié'});
    if (req.method == 'GET') return _json(req, 200, _publicUser(me));
    if (req.method == 'PATCH') {
      final body = await _body(req);
      _db.execute(
        'UPDATE users SET nom=?, telephone=?, adresse_texte=?, saisonnalite=?, '
        'localisation=?, cultures=? WHERE id=?',
        [
          body['nom'] ?? me['nom'],
          body['telephone'] ?? me['telephone'],
          body.containsKey('adresse_texte')
              ? body['adresse_texte']
              : me['adresse_texte'],
          body.containsKey('saisonnalite')
              ? body['saisonnalite']
              : me['saisonnalite'],
          body.containsKey('localisation')
              ? _enc(body['localisation'])
              : _enc(me['localisation']),
          body['cultures'] is List
              ? _enc((body['cultures'] as List).map((e) => '$e').toList())
              : _enc(me['cultures']),
          me['id'],
        ],
      );
      return _json(req, 200, _publicUser(_userById(me['id'] as String)!));
    }
  }
  if (target.isNotEmpty) {
    final u = _userById(target);
    return u == null
        ? _json(req, 404, {'error': 'utilisateur introuvable'})
        : _json(req, 200, _publicUser(u));
  }
  return _json(req, 404, {'error': 'not found'});
}

// ---------------------------------------------------------------------------
// Products
// ---------------------------------------------------------------------------

Future<void> _products(HttpRequest req, List<String> segs) async {
  if (segs.length > 3) {
    final id = segs[3];
    if (req.method == 'DELETE') {
      final me = _authUser(req);
      if (me == null) return _json(req, 401, {'error': 'non authentifié'});
      _db.execute('DELETE FROM products WHERE id=? AND vendeur_id=?',
          [id, me['id']]);
      return _json(req, 200, {'ok': true});
    }
    final rows = _db.select('SELECT * FROM products WHERE id=?', [id]);
    return rows.isEmpty
        ? _json(req, 404, {'error': 'produit introuvable'})
        : _json(req, 200, _productRow(rows.first));
  }

  if (req.method == 'GET') {
    final q = req.uri.queryParameters;
    final where = <String>['actif = 1'];
    final args = <Object?>[];
    if (q['vendeur'] != null) {
      where.add('vendeur_id = ?');
      args.add(q['vendeur']);
    }
    if ((q['query'] ?? '').isNotEmpty) {
      where.add('(lower(titre) LIKE ? OR lower(type_culture) LIKE ?)');
      final like = '%${q['query']!.toLowerCase()}%';
      args..add(like)..add(like);
    }
    if ((q['type'] ?? '').isNotEmpty) {
      where.add('type_culture = ?');
      args.add(q['type']);
    }
    if (q['dispo'] == 'true') {
      where.add("disponibilite = 'disponible'");
    }
    final rows = _db.select(
      'SELECT * FROM products WHERE ${where.join(' AND ')} '
      'ORDER BY created_at DESC',
      args,
    );
    return _json(req, 200, {'products': rows.map(_productRow).toList()});
  }

  if (req.method == 'POST') {
    final me = _authUser(req);
    if (me == null) return _json(req, 401, {'error': 'non authentifié'});
    final body = await _body(req);
    final id = _id('p');
    _db.execute(
      'INSERT INTO products (id, vendeur_id, vendeur_nom, titre, type_culture, '
      'description, prix, unite, quantite_disponible, disponibilite, '
      'saisonnalite, localisation, photos, actif, created_at) '
      'VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,1,?)',
      [
        id,
        me['id'],
        me['nom'],
        (body['titre'] ?? '').toString(),
        (body['type_culture'] ?? '').toString(),
        body['description'] ?? '',
        (body['prix'] as num?) ?? 0,
        (body['unite'] ?? 'unite').toString(),
        (body['quantite_disponible'] as num?) ?? 0,
        (body['disponibilite'] ?? 'disponible').toString(),
        body['saisonnalite'],
        _enc(body['localisation'] ?? me['localisation']),
        _enc((body['photos'] as List?) ?? []),
        DateTime.now().toIso8601String(),
      ],
    );
    return _json(req, 201, _productRow(
        _db.select('SELECT * FROM products WHERE id=?', [id]).first));
  }
  return _json(req, 405, {'error': 'méthode non permise'});
}

// ---------------------------------------------------------------------------
// Orders
// ---------------------------------------------------------------------------

/// Transitions autorisées par rôle (statuts = noms de l'enum Dart OrderStatus).
const _sellerTransitions = {
  'enAttente': ['confirmee', 'annulee'],
  'confirmee': ['enLivraison', 'annulee'],
  'enLivraison': ['livree'],
};
const _buyerTransitions = {
  'enAttente': ['annulee'],
};

Future<void> _orders(HttpRequest req, List<String> segs) async {
  final me = _authUser(req);
  if (me == null) return _json(req, 401, {'error': 'non authentifié'});

  // PATCH /orders/:id/status  {statut}
  if (segs.length > 4 && segs[4] == 'status' && req.method == 'PATCH') {
    final rows = _db.select('SELECT * FROM orders WHERE id=?', [segs[3]]);
    if (rows.isEmpty) return _json(req, 404, {'error': 'commande introuvable'});
    final o = rows.first;
    final body = await _body(req);
    final next = (body['statut'] ?? '').toString();
    final current = _normStatus(o['statut'] as String?);
    final isSeller = o['vendeur_id'] == me['id'];
    final isBuyer = o['acheteur_id'] == me['id'];
    final allowed = isSeller
        ? (_sellerTransitions[current] ?? const [])
        : isBuyer
            ? (_buyerTransitions[current] ?? const [])
            : const <String>[];
    if (!allowed.contains(next)) {
      return _json(req, 403, {'error': 'Transition $current → $next refusée'});
    }
    _db.execute('UPDATE orders SET statut=? WHERE id=?', [next, o['id']]);

    final lignes = (_dec(o['lignes']) as List?) ?? const [];
    final first = lignes.isEmpty ? null : lignes.first as Map;
    final titre = first?['titre'] ?? 'commande';
    if (next == 'confirmee' && first != null) {
      // Le stock est réservé à la confirmation du vendeur.
      _db.execute(
        'UPDATE products SET quantite_disponible = max(0, quantite_disponible - ?) '
        'WHERE id=?',
        [first['quantite'] ?? 0, first['product_id']],
      );
      _db.execute(
        "UPDATE products SET disponibilite='epuise' "
        'WHERE id=? AND quantite_disponible <= 0',
        [first['product_id']],
      );
    }
    final buyerMsgs = {
      'confirmee': ['Commande confirmée', '${o['vendeur_nom']} a confirmé votre commande de $titre.'],
      'enLivraison': ['Commande en livraison', 'Votre commande de $titre est en route.'],
      'livree': ['Commande livrée', 'Votre commande de $titre a été livrée. Pensez à noter le vendeur !'],
      'annulee': ['Commande annulée', '${o['vendeur_nom']} a annulé la commande de $titre.'],
    };
    if (isSeller && buyerMsgs[next] != null) {
      _notify(o['acheteur_id'] as String, next == 'enLivraison' || next == 'livree' ? 'livraison' : 'commande',
          buyerMsgs[next]![0], buyerMsgs[next]![1]);
    } else if (isBuyer && next == 'annulee') {
      _notify(o['vendeur_id'] as String, 'commande', 'Commande annulée',
          '${me['nom']} a annulé sa commande de $titre.');
    }
    return _json(req, 200,
        _orderRow(_db.select('SELECT * FROM orders WHERE id=?', [o['id']]).first));
  }

  if (req.method == 'GET') {
    final rows = _db.select(
      'SELECT * FROM orders WHERE acheteur_id=? OR vendeur_id=? '
      'ORDER BY created_at DESC',
      [me['id'], me['id']],
    );
    return _json(req, 200, {'orders': rows.map(_orderRow).toList()});
  }
  if (req.method == 'POST') {
    final body = await _body(req);
    final prod = _db
        .select('SELECT * FROM products WHERE id=?', [body['product_id']]);
    if (prod.isEmpty) return _json(req, 404, {'error': 'produit introuvable'});
    final p = prod.first;
    if (p['vendeur_id'] == me['id']) {
      return _json(req, 400, {'error': 'Vous ne pouvez pas commander votre propre produit'});
    }
    final qte = (body['quantite'] as num?) ?? 1;
    if (qte <= 0) return _json(req, 400, {'error': 'quantité invalide'});
    final id = _id('o');
    final lignes = [
      {
        'product_id': p['id'],
        'titre': p['titre'],
        'quantite': qte,
        'unite': p['unite'],
        'prix_unitaire': p['prix'],
      }
    ];
    _db.execute(
      'INSERT INTO orders (id, acheteur_id, vendeur_id, vendeur_nom, lignes, '
      'statut, created_at) VALUES (?,?,?,?,?,?,?)',
      [
        id,
        me['id'],
        p['vendeur_id'],
        p['vendeur_nom'],
        _enc(lignes),
        'enAttente',
        DateTime.now().toIso8601String(),
      ],
    );
    _notify(
      p['vendeur_id'] as String,
      'commande',
      'Nouvelle commande',
      '${me['nom']} commande $qte ${p['unite']} de ${p['titre']}.',
    );
    return _json(req, 201,
        _orderRow(_db.select('SELECT * FROM orders WHERE id=?', [id]).first));
  }
  return _json(req, 405, {'error': 'méthode non permise'});
}

// ---------------------------------------------------------------------------
// Reviews
// ---------------------------------------------------------------------------

/// GET /reviews?user=<id>  ·  POST /reviews {cible_id, note, commentaire, order_id}
Future<void> _reviews(HttpRequest req) async {
  if (req.method == 'GET') {
    final target = req.uri.queryParameters['user'];
    if (target == null) return _json(req, 400, {'error': 'paramètre user requis'});
    final rows = _db.select(
        'SELECT * FROM reviews WHERE cible_id=? ORDER BY created_at DESC',
        [target]);
    return _json(req, 200, {'reviews': rows.map(_reviewRow).toList()});
  }
  if (req.method == 'POST') {
    final me = _authUser(req);
    if (me == null) return _json(req, 401, {'error': 'non authentifié'});
    final body = await _body(req);
    final cible = (body['cible_id'] ?? '').toString();
    final note = (body['note'] as num?)?.round() ?? 0;
    if (cible.isEmpty || note < 1 || note > 5) {
      return _json(req, 400, {'error': 'cible_id et note (1-5) requis'});
    }
    if (cible == me['id']) {
      return _json(req, 400, {'error': 'Impossible de se noter soi-même'});
    }
    final id = _id('r');
    _db.execute(
      'INSERT INTO reviews (id, auteur_id, auteur_nom, cible_id, order_id, '
      'note, commentaire, created_at) VALUES (?,?,?,?,?,?,?,?)',
      [
        id, me['id'], me['nom'], cible, body['order_id'], note,
        (body['commentaire'] ?? '').toString(), DateTime.now().toIso8601String(),
      ],
    );
    _recomputeRating(cible);
    _notify(cible, 'avis', 'Nouvel avis reçu',
        '${me['nom']} vous a attribué $note/5.');
    return _json(req, 201,
        _reviewRow(_db.select('SELECT * FROM reviews WHERE id=?', [id]).first));
  }
  return _json(req, 405, {'error': 'méthode non permise'});
}

void _recomputeRating(String userId) {
  final r = _db.select(
      'SELECT avg(note) a FROM reviews WHERE cible_id=?', [userId]).first;
  _db.execute('UPDATE users SET note_moyenne=? WHERE id=?',
      [(r['a'] as num?)?.toDouble() ?? 0, userId]);
}

// ---------------------------------------------------------------------------
// Notifications
// ---------------------------------------------------------------------------

/// GET /notifications  ·  POST /notifications/read (tout marquer lu)
Future<void> _notifications(HttpRequest req, List<String> segs) async {
  final me = _authUser(req);
  if (me == null) return _json(req, 401, {'error': 'non authentifié'});
  if (req.method == 'POST' && segs.length > 3 && segs[3] == 'read') {
    _db.execute('UPDATE notifications SET lu=1 WHERE user_id=?', [me['id']]);
    return _json(req, 200, {'ok': true});
  }
  if (req.method == 'GET') {
    final rows = _db.select(
      'SELECT * FROM notifications WHERE user_id=? '
      'ORDER BY created_at DESC LIMIT 50',
      [me['id']],
    );
    return _json(req, 200, {'notifications': rows.map(_notifRow).toList()});
  }
  return _json(req, 405, {'error': 'méthode non permise'});
}

void _notify(String userId, String type, String titre, String message) {
  _db.execute(
    'INSERT INTO notifications (id, user_id, type, titre, message, lu, '
    'created_at) VALUES (?,?,?,?,?,0,?)',
    [_id('n'), userId, type, titre, message, DateTime.now().toIso8601String()],
  );
}

/// Les anciennes lignes stockaient `en_attente` ; on aligne sur l'enum Dart.
String _normStatus(String? s) => s == 'en_attente' ? 'enAttente' : (s ?? 'enAttente');

// ---------------------------------------------------------------------------
// Feed
// ---------------------------------------------------------------------------

Future<void> _feed(HttpRequest req) async {
  if (req.method == 'GET') {
    final rows =
        _db.select('SELECT * FROM posts ORDER BY created_at DESC');
    return _json(req, 200, {'posts': rows.map(_postRow).toList()});
  }
  if (req.method == 'POST') {
    final me = _authUser(req);
    if (me == null) return _json(req, 401, {'error': 'non authentifié'});
    final body = await _body(req);
    final id = _id('post');
    _db.execute(
      'INSERT INTO posts (id, auteur_id, auteur_nom, lieu_libelle, '
      'localisation, contenu, product_id, photos, created_at) '
      'VALUES (?,?,?,?,?,?,?,?,?)',
      [
        id,
        me['id'],
        me['nom'],
        (body['lieu_libelle'] ?? me['adresse_texte'] ?? '').toString(),
        _enc(body['localisation'] ?? me['localisation']),
        (body['contenu'] ?? '').toString(),
        body['product_id'],
        _enc((body['photos'] as List?) ?? []),
        DateTime.now().toIso8601String(),
      ],
    );
    return _json(req, 201,
        _postRow(_db.select('SELECT * FROM posts WHERE id=?', [id]).first));
  }
  return _json(req, 405, {'error': 'méthode non permise'});
}

// ---------------------------------------------------------------------------
// Chat WebSocket (relais + persistance SQLite)
// ---------------------------------------------------------------------------

Future<void> _handleWs(HttpRequest req) async {
  if (!WebSocketTransformer.isUpgradeRequest(req)) {
    req.response.statusCode = HttpStatus.badRequest;
    await req.response.close();
    return;
  }
  final ws = await WebSocketTransformer.upgrade(req);
  _wsClients.add(ws);
  for (final m in _recentMessages()) {
    ws.add(jsonEncode(m));
  }
  ws.listen(
    (data) {
      if (data is! String) return;
      try {
        final m = jsonDecode(data) as Map<String, dynamic>;
        _db.execute(
          'INSERT OR REPLACE INTO messages (id, salon_id, auteur_id, '
          'auteur_nom, contenu, created_at) VALUES (?,?,?,?,?,?)',
          [
            m['id'],
            m['salon_id'],
            m['auteur_id'],
            m['auteur_nom'],
            m['contenu'],
            m['created_at'],
          ],
        );
        for (final c in _wsClients) {
          if (c.readyState == WebSocket.open) c.add(data);
        }
      } catch (_) {}
    },
    onDone: () => _wsClients.remove(ws),
    onError: (_) => _wsClients.remove(ws),
    cancelOnError: true,
  );
}

List<Map<String, dynamic>> _recentMessages() => _db
    .select('SELECT * FROM messages ORDER BY created_at ASC LIMIT 50')
    .map((r) => {
          'id': r['id'],
          'salon_id': r['salon_id'],
          'auteur_id': r['auteur_id'],
          'auteur_nom': r['auteur_nom'],
          'contenu': r['contenu'],
          'created_at': r['created_at'],
        })
    .toList();

// ---------------------------------------------------------------------------
// Static (build web)
// ---------------------------------------------------------------------------

Future<void> _static(HttpRequest req) async {
  var path = req.uri.path;
  if (path == '/' || path.isEmpty) path = '/index.html';
  var file = File('${_webDir.path}$path');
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

// ---------------------------------------------------------------------------
// Row → JSON (aligné sur les modèles Flutter)
// ---------------------------------------------------------------------------

Map<String, dynamic>? _userById(String id) {
  final rs = _db.select('SELECT * FROM users WHERE id=?', [id]);
  return rs.isEmpty ? null : _userMap(rs.first);
}

Map<String, dynamic>? _userByTel(String tel) {
  final rs = _db.select('SELECT * FROM users WHERE telephone=?', [tel]);
  return rs.isEmpty ? null : _userMap(rs.first);
}

Map<String, dynamic> _userMap(Row r) => {
      'id': r['id'],
      'role': r['role'],
      'nom': r['nom'],
      'telephone': r['telephone'],
      'email': r['email'],
      'localisation': _dec(r['localisation']),
      'adresse_texte': r['adresse_texte'],
      'cultures': _dec(r['cultures']) ?? <String>[],
      'saisonnalite': r['saisonnalite'],
      'note_moyenne': (r['note_moyenne'] as num?)?.toDouble() ?? 0,
      'verifie': (r['verifie'] as int? ?? 0) == 1,
      // champs internes (retirés par _publicUser avant envoi)
      'salt': r['salt'],
      'password_hash': r['password_hash'],
    };

Map<String, dynamic> _productRow(Row r) => {
      'id': r['id'],
      'vendeur_id': r['vendeur_id'],
      'vendeur_nom': r['vendeur_nom'],
      'titre': r['titre'],
      'type_culture': r['type_culture'],
      'description': r['description'] ?? '',
      'prix': (r['prix'] as num?) ?? 0,
      'unite': r['unite'],
      'quantite_disponible': (r['quantite_disponible'] as num?) ?? 0,
      'disponibilite': r['disponibilite'],
      'saisonnalite': r['saisonnalite'],
      'localisation': _dec(r['localisation']),
      'photos': _dec(r['photos']) ?? <String>[],
    };

Map<String, dynamic> _orderRow(Row r) => {
      'id': r['id'],
      'acheteur_id': r['acheteur_id'],
      'acheteur_nom': _userById(r['acheteur_id'] as String? ?? '')?['nom'],
      'vendeur_id': r['vendeur_id'],
      'vendeur_nom': r['vendeur_nom'],
      'lignes': _dec(r['lignes']) ?? [],
      'statut': _normStatus(r['statut'] as String?),
      'created_at': r['created_at'],
    };

Map<String, dynamic> _reviewRow(Row r) => {
      'id': r['id'],
      'auteur_id': r['auteur_id'],
      'auteur_nom': r['auteur_nom'],
      'cible_id': r['cible_id'],
      'order_id': r['order_id'],
      'note': r['note'],
      'commentaire': r['commentaire'] ?? '',
      'created_at': r['created_at'],
    };

Map<String, dynamic> _notifRow(Row r) => {
      'id': r['id'],
      'user_id': r['user_id'],
      'type': r['type'],
      'titre': r['titre'],
      'message': r['message'],
      'lu': (r['lu'] as int? ?? 0) == 1,
      'created_at': r['created_at'],
    };

Map<String, dynamic> _postRow(Row r) => {
      'id': r['id'],
      'auteur_id': r['auteur_id'],
      'auteur_nom': r['auteur_nom'],
      'lieu_libelle': r['lieu_libelle'],
      'localisation': _dec(r['localisation']),
      'contenu': r['contenu'],
      'product_id': r['product_id'],
      'photos': _dec(r['photos']) ?? <String>[],
      'created_at': r['created_at'],
    };

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

Future<Map<String, dynamic>> _body(HttpRequest req) async {
  final s = await utf8.decoder.bind(req).join();
  if (s.trim().isEmpty) return {};
  return jsonDecode(s) as Map<String, dynamic>;
}

Future<void> _json(HttpRequest req, int status, Object data) async {
  final res = req.response;
  res.statusCode = status;
  res.headers.contentType = ContentType('application', 'json', charset: 'utf-8');
  res.headers.set('Access-Control-Allow-Origin', '*');
  res.write(jsonEncode(data));
  await res.close();
}

Map<String, dynamic>? _authUser(HttpRequest req) {
  final h = req.headers.value('authorization');
  if (h == null || !h.startsWith('Bearer ')) return null;
  final payload = _verifyJwt(h.substring(7));
  if (payload == null) return null;
  final rs = _db.select('SELECT * FROM users WHERE id=?', [payload['sub']]);
  return rs.isEmpty ? null : _userMap(rs.first);
}

Map<String, dynamic> _publicUser(Map<String, dynamic> u) {
  final copy = Map<String, dynamic>.from(u)
    ..remove('password_hash')
    ..remove('salt');
  return copy;
}

String? _enc(Object? obj) => obj == null ? null : jsonEncode(obj);
Object? _dec(Object? txt) =>
    (txt == null || txt is! String) ? null : jsonDecode(txt);

String _id(String prefix) =>
    '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${_rng.nextInt(99999)}';
String _newSalt() =>
    base64Url.encode(List<int>.generate(16, (_) => _rng.nextInt(256)));
String _hash(String password, Object? salt) =>
    sha256.convert(utf8.encode('$salt$password')).toString();

String _b64(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');
List<int> _unb64(String s) =>
    base64Url.decode(s + '=' * ((4 - s.length % 4) % 4));
String _sign(String data) =>
    _b64(Hmac(sha256, utf8.encode(_secret)).convert(utf8.encode(data)).bytes);

String _issueJwt(String userId) {
  final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  final header = _b64(utf8.encode(jsonEncode({'alg': 'HS256', 'typ': 'JWT'})));
  final payload = _b64(utf8.encode(jsonEncode(
      {'sub': userId, 'iat': now, 'exp': now + 60 * 60 * 24 * 7})));
  return '$header.$payload.${_sign('$header.$payload')}';
}

Map<String, dynamic>? _verifyJwt(String token) {
  final parts = token.split('.');
  if (parts.length != 3) return null;
  if (_sign('${parts[0]}.${parts[1]}') != parts[2]) return null;
  try {
    final payload =
        jsonDecode(utf8.decode(_unb64(parts[1]))) as Map<String, dynamic>;
    final exp = payload['exp'] as int?;
    if (exp != null && DateTime.now().millisecondsSinceEpoch ~/ 1000 > exp) {
      return null;
    }
    return payload;
  } catch (_) {
    return null;
  }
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

// ---------------------------------------------------------------------------
// Seed de démonstration (versionné : ré-exécuté quand la version change,
// INSERT OR IGNORE → n'écrase jamais les comptes/produits créés à la main)
// ---------------------------------------------------------------------------

const _seedVersion = '2';

void _seedIfEmpty() {
  final row = _db.select("SELECT value FROM meta WHERE key='seed_version'");
  if (row.isNotEmpty && row.first['value'] == _seedVersion) return;
  _seedDemo();
  _db.execute(
      "INSERT OR REPLACE INTO meta (key, value) VALUES ('seed_version', ?)",
      [_seedVersion]);
  stdout.writeln('Seed de démonstration v$_seedVersion appliqué.');
}

void _seedDemo() {
  const cotonou = {'latitude': 6.3703, 'longitude': 2.3912, 'label': 'Cotonou'};
  const calavi = {'latitude': 6.4485, 'longitude': 2.3556, 'label': 'Abomey-Calavi'};
  const bohicon = {'latitude': 7.1782, 'longitude': 2.0667, 'label': 'Bohicon'};
  const porto = {'latitude': 6.4969, 'longitude': 2.6289, 'label': 'Porto-Novo'};
  const parakou = {'latitude': 9.3372, 'longitude': 2.6303, 'label': 'Parakou'};
  const lokossa = {'latitude': 6.6389, 'longitude': 1.7167, 'label': 'Lokossa'};
  const ketou = {'latitude': 7.3583, 'longitude': 2.6000, 'label': 'Kétou'};
  const nati = {'latitude': 10.3042, 'longitude': 1.3796, 'label': 'Natitingou'};
  final salt = _newSalt();
  final pass = _hash('1234', salt);
  final now = DateTime.now();
  String ago({int days = 0, int hours = 0}) =>
      now.subtract(Duration(days: days, hours: hours)).toIso8601String();

  void user(String id, String nom, String tel, String role,
      List<String> cultures, Map loc, String? saison, double note,
      {bool verifie = true}) {
    _db.execute(
      'INSERT OR IGNORE INTO users (id, role, nom, telephone, localisation, '
      'adresse_texte, cultures, saisonnalite, note_moyenne, verifie, salt, '
      'password_hash) VALUES (?,?,?,?,?,?,?,?,?,?,?,?)',
      [id, role, nom, tel, _enc(loc), loc['label'], _enc(cultures), saison,
        note, verifie ? 1 : 0, salt, pass],
    );
  }

  // --- Producteurs (mot de passe : 1234) ---
  user('u_seed_awa', 'Ferme Awa', '+22997000001', 'producteur',
      ['Tomate', 'Piment', 'Maïs'], bohicon, 'Nov - Mars', 4.6);
  user('u_seed_yovo', 'Coopérative Yovo', '+22997000003', 'producteur',
      ['Ananas', 'Manioc'], porto, 'Toute l\'année', 4.8);
  user('u_seed_sena', 'Sèna Maraîchage', '+22997000004', 'producteur',
      ['Oignon', 'Carotte', 'Gombo', 'Salade'], calavi, 'Toute l\'année', 4.3);
  user('u_seed_bio', 'Coop. Bio Zou', '+22997000005', 'producteur',
      ['Maïs', 'Soja', 'Haricot', 'Igname'], parakou, 'Sept - Janv', 4.5);
  user('u_seed_fruits', 'Les Vergers de Kétou', '+22997000006', 'producteur',
      ['Mangue', 'Orange', 'Papaye', 'Banane'], ketou, 'Mars - Juil', 4.1);
  user('u_seed_ferme', 'Ferme Avicole Gbèdo', '+22997000007', 'producteur',
      ['Poulet', 'Œufs', 'Miel'], lokossa, 'Toute l\'année', 4.7);
  user('u_seed_riz', 'Rizière Atacora', '+22997000008', 'producteur',
      ['Riz', 'Miel'], nati, 'Oct - Déc', 3.9, verifie: false);

  // --- Acheteurs (mot de passe : 1234) ---
  user('u_seed_baobab', 'Restaurant Le Baobab', '+22997000002', 'acheteur',
      [], cotonou, null, 4.2);
  user('u_seed_grossiste', 'Dantokpa Distribution', '+22997000009', 'acheteur',
      [], cotonou, null, 4.0);
  user('u_seed_hotel', 'Hôtel du Lac', '+22997000010', 'acheteur',
      [], porto, null, 0, verifie: false);

  void product(String id, String vid, String vnom, String titre,
      String culture, String desc, num prix, String unite, num stock,
      Map loc, {String dispo = 'disponible', String? saison, int days = 0}) {
    _db.execute(
      'INSERT OR IGNORE INTO products (id, vendeur_id, vendeur_nom, titre, '
      'type_culture, description, prix, unite, quantite_disponible, '
      'disponibilite, saisonnalite, localisation, photos, actif, created_at) '
      'VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,1,?)',
      [id, vid, vnom, titre, culture, desc, prix, unite, stock, dispo, saison,
        _enc(loc), _enc(<String>[]), ago(days: days, hours: days)],
    );
  }

  // Ferme Awa (Bohicon)
  product('p_seed_1', 'u_seed_awa', 'Ferme Awa', 'Tomates fraîches', 'Tomate',
      'Tomates récoltées le jour même, calibre moyen. Idéal restaurants.',
      700, 'kg', 120, bohicon, saison: 'Nov - Mars', days: 1);
  product('p_seed_2', 'u_seed_awa', 'Ferme Awa', 'Piment fort', 'Piment',
      'Piment rouge séché au soleil, très relevé.', 1500, 'kg', 30, bohicon,
      days: 2);
  product('p_seed_4', 'u_seed_awa', 'Ferme Awa', 'Maïs grain sec', 'Maïs',
      'Maïs blanc bien séché, sac de 100 kg.', 22000, 'sac', 40, bohicon,
      saison: 'Sept - Janv', days: 5);
  // Coopérative Yovo (Porto-Novo)
  product('p_seed_3', 'u_seed_yovo', 'Coopérative Yovo', 'Ananas pain de sucre',
      'Ananas', 'Ananas pain de sucre d\'Allada, sucré et peu acide.', 500,
      'unite', 200, porto, days: 1);
  product('p_seed_5', 'u_seed_yovo', 'Coopérative Yovo', 'Manioc frais',
      'Manioc', 'Tubercules de manioc, récolte sur commande (48 h).', 250,
      'kg', 0, porto, dispo: 'surCommande', days: 7);
  product('p_seed_6', 'u_seed_yovo', 'Coopérative Yovo', 'Gari', 'Manioc',
      'Gari fin, sac de 50 kg, conservation longue.', 15000, 'sac', 25, porto,
      days: 3);
  // Sèna Maraîchage (Abomey-Calavi)
  product('p_seed_7', 'u_seed_sena', 'Sèna Maraîchage', 'Oignons violets',
      'Oignon', 'Oignons violets de Malanville, sac de 25 kg.', 9000, 'sac',
      60, calavi, days: 1);
  product('p_seed_8', 'u_seed_sena', 'Sèna Maraîchage', 'Carottes', 'Carotte',
      'Carottes croquantes, lavées.', 800, 'kg', 45, calavi, days: 2);
  product('p_seed_9', 'u_seed_sena', 'Sèna Maraîchage', 'Gombo frais', 'Gombo',
      'Gombo vert tendre, cueilli le matin.', 600, 'kg', 0, calavi,
      dispo: 'epuise', days: 4);
  product('p_seed_10', 'u_seed_sena', 'Sèna Maraîchage', 'Salade laitue',
      'Salade', 'Laitue hydroponique, sans pesticide.', 300, 'unite', 80,
      calavi, days: 1);
  // Coop. Bio Zou (Parakou)
  product('p_seed_11', 'u_seed_bio', 'Coop. Bio Zou', 'Soja grain', 'Soja',
      'Soja certifié bio, sac de 100 kg.', 38000, 'sac', 15, parakou,
      saison: 'Oct - Déc', days: 6);
  product('p_seed_12', 'u_seed_bio', 'Coop. Bio Zou', 'Haricot niébé',
      'Haricot', 'Niébé blanc trié, sac de 100 kg.', 55000, 'sac', 12,
      parakou, days: 8);
  product('p_seed_13', 'u_seed_bio', 'Coop. Bio Zou', 'Igname Kokoro',
      'Igname', 'Igname Kokoro, idéale pour la pâte pilée.', 400, 'kg', 300,
      parakou, saison: 'Août - Déc', days: 2);
  // Vergers de Kétou
  product('p_seed_14', 'u_seed_fruits', 'Les Vergers de Kétou', 'Mangues Kent',
      'Mangue', 'Mangues Kent bien mûres, cagette de 10 kg.', 4500, 'unite',
      70, ketou, saison: 'Mars - Juil', days: 1);
  product('p_seed_15', 'u_seed_fruits', 'Les Vergers de Kétou', 'Bananes plantain',
      'Banane', 'Régimes de plantain, 20 à 25 kg.', 6000, 'regime', 35, ketou,
      days: 3);
  product('p_seed_16', 'u_seed_fruits', 'Les Vergers de Kétou', 'Oranges',
      'Orange', 'Oranges juteuses pour jus, sac de 50 kg.', 12000, 'sac', 20,
      ketou, days: 9);
  // Ferme Avicole Gbèdo (Lokossa)
  product('p_seed_17', 'u_seed_ferme', 'Ferme Avicole Gbèdo', 'Poulets bicyclette',
      'Poulet', 'Poulets locaux élevés en plein air, 1,5 à 2 kg.', 3500,
      'unite', 150, lokossa, days: 1);
  product('p_seed_18', 'u_seed_ferme', 'Ferme Avicole Gbèdo', 'Œufs frais',
      'Œufs', 'Plateau de 30 œufs, ponte du jour.', 2200, 'unite', 400,
      lokossa, days: 1);
  product('p_seed_19', 'u_seed_ferme', 'Ferme Avicole Gbèdo', 'Miel pur',
      'Miel', 'Miel de forêt non chauffé, bidon de 5 litres.', 4000, 'litre',
      25, lokossa, days: 12);
  // Rizière Atacora (Natitingou)
  product('p_seed_20', 'u_seed_riz', 'Rizière Atacora', 'Riz étuvé', 'Riz',
      'Riz étuvé local, sac de 50 kg.', 27000, 'sac', 50, nati,
      saison: 'Oct - Déc', days: 4);

  void post(String id, String aid, String anom, Map loc, String contenu,
      String? productId, int hoursAgo) {
    _db.execute(
      'INSERT OR IGNORE INTO posts (id, auteur_id, auteur_nom, lieu_libelle, '
      'localisation, contenu, product_id, photos, created_at) '
      'VALUES (?,?,?,?,?,?,?,?,?)',
      [id, aid, anom, loc['label'], _enc(loc), contenu, productId,
        _enc(<String>[]), ago(hours: hoursAgo)],
    );
  }

  post('post_seed_1', 'u_seed_awa', 'Ferme Awa', bohicon,
      'Nouvelle récolte de tomates disponible ! Prix négociable pour les grosses quantités.',
      'p_seed_1', 3);
  post('post_seed_2', 'u_seed_yovo', 'Coopérative Yovo', porto,
      'Ananas pain de sucre à prix grossiste cette semaine.', 'p_seed_3', 8);
  post('post_seed_3', 'u_seed_ferme', 'Ferme Avicole Gbèdo', lokossa,
      'Ponte du jour : 400 plateaux d\'œufs disponibles. Livraison Cotonou possible le samedi.',
      'p_seed_18', 14);
  post('post_seed_4', 'u_seed_sena', 'Sèna Maraîchage', calavi,
      'Le gombo est épuisé jusqu\'à jeudi, merci pour vos commandes ! Carottes et salades toujours dispo.',
      'p_seed_8', 26);
  post('post_seed_5', 'u_seed_fruits', 'Les Vergers de Kétou', ketou,
      'Pleine saison des mangues Kent 🥭 — cagettes de 10 kg, venez goûter au marché de Kétou.',
      'p_seed_14', 30);
  post('post_seed_6', 'u_seed_baobab', 'Restaurant Le Baobab', cotonou,
      'Recherche fournisseur régulier de poulet bicyclette (30/semaine) sur Cotonou. Contactez-moi ici.',
      null, 40);
  post('post_seed_7', 'u_seed_bio', 'Coop. Bio Zou', parakou,
      'Soja et niébé bio, sacs de 100 kg. Tarifs dégressifs à partir de 5 sacs.',
      'p_seed_11', 55);
  post('post_seed_8', 'u_seed_riz', 'Rizière Atacora', nati,
      'Riz étuvé de l\'Atacora, récolte d\'octobre. Transport groupé vers Parakou chaque vendredi.',
      'p_seed_20', 70);

  void msg(String id, String aid, String anom, String contenu, int minAgo) {
    _db.execute(
      'INSERT OR IGNORE INTO messages (id, salon_id, auteur_id, auteur_nom, '
      'contenu, created_at) VALUES (?,?,?,?,?,?)',
      [id, 'general', aid, anom, contenu,
        now.subtract(Duration(minutes: minAgo)).toIso8601String()],
    );
  }

  msg('m_seed_1', 'u_seed_yovo', 'Coopérative Yovo',
      'Bonjour à tous, qui cherche du manioc en gros ?', 180);
  msg('m_seed_2', 'u_seed_baobab', 'Restaurant Le Baobab',
      'Moi je cherche des tomates pour la semaine, 50 kg environ.', 170);
  msg('m_seed_3', 'u_seed_awa', 'Ferme Awa',
      'Le Baobab, j\'ai 120 kg dispo à Bohicon, 700 F le kilo. Je peux faire 650 pour 50 kg.', 160);
  msg('m_seed_4', 'u_seed_grossiste', 'Dantokpa Distribution',
      'Quelqu\'un a du soja bio en quantité ? Besoin de 20 sacs.', 95);
  msg('m_seed_5', 'u_seed_bio', 'Coop. Bio Zou',
      'Dantokpa, on a 15 sacs en stock, le reste la semaine prochaine. 38 000 F le sac.', 80);
  msg('m_seed_6', 'u_seed_ferme', 'Ferme Avicole Gbèdo',
      'Livraison groupée Lokossa → Cotonou samedi matin, il reste de la place dans le camion.', 45);
  msg('m_seed_7', 'u_seed_hotel', 'Hôtel du Lac',
      'Bonjour, premier jour sur Mnet 👋 On cherche des fruits frais pour le petit-déjeuner.', 20);
  msg('m_seed_8', 'u_seed_fruits', 'Les Vergers de Kétou',
      'Bienvenue Hôtel du Lac ! Mangues, papayes et oranges disponibles, regardez notre catalogue.', 12);

  void order(String id, String aid, String vid, String vnom, String pid,
      String titre, num qte, String unite, num pu, String statut, int days) {
    _db.execute(
      'INSERT OR IGNORE INTO orders (id, acheteur_id, vendeur_id, vendeur_nom, '
      'lignes, statut, created_at) VALUES (?,?,?,?,?,?,?)',
      [id, aid, vid, vnom,
        _enc([{'product_id': pid, 'titre': titre, 'quantite': qte,
              'unite': unite, 'prix_unitaire': pu}]),
        statut, ago(days: days)],
    );
  }

  order('o_seed_1', 'u_seed_baobab', 'u_seed_awa', 'Ferme Awa', 'p_seed_1',
      'Tomates fraîches', 50, 'kg', 700, 'enAttente', 0);
  order('o_seed_2', 'u_seed_baobab', 'u_seed_yovo', 'Coopérative Yovo',
      'p_seed_3', 'Ananas pain de sucre', 40, 'unite', 500, 'confirmee', 1);
  order('o_seed_3', 'u_seed_baobab', 'u_seed_ferme', 'Ferme Avicole Gbèdo',
      'p_seed_17', 'Poulets bicyclette', 30, 'unite', 3500, 'enLivraison', 2);
  order('o_seed_4', 'u_seed_baobab', 'u_seed_sena', 'Sèna Maraîchage',
      'p_seed_8', 'Carottes', 20, 'kg', 800, 'livree', 6);
  order('o_seed_5', 'u_seed_grossiste', 'u_seed_bio', 'Coop. Bio Zou',
      'p_seed_11', 'Soja grain', 10, 'sac', 38000, 'confirmee', 1);
  order('o_seed_6', 'u_seed_grossiste', 'u_seed_awa', 'Ferme Awa', 'p_seed_4',
      'Maïs grain sec', 15, 'sac', 22000, 'livree', 12);
  order('o_seed_7', 'u_seed_hotel', 'u_seed_fruits', 'Les Vergers de Kétou',
      'p_seed_14', 'Mangues Kent', 5, 'unite', 4500, 'enAttente', 0);
  order('o_seed_8', 'u_seed_grossiste', 'u_seed_riz', 'Rizière Atacora',
      'p_seed_20', 'Riz étuvé', 8, 'sac', 27000, 'annulee', 4);

  void review(String id, String aid, String anom, String cid, String? oid,
      int note, String com, int days) {
    _db.execute(
      'INSERT OR IGNORE INTO reviews (id, auteur_id, auteur_nom, cible_id, '
      'order_id, note, commentaire, created_at) VALUES (?,?,?,?,?,?,?,?)',
      [id, aid, anom, cid, oid, note, com, ago(days: days)],
    );
  }

  review('r_seed_1', 'u_seed_baobab', 'Restaurant Le Baobab', 'u_seed_awa',
      null, 5, 'Produits toujours frais, livraison à l\'heure.', 15);
  review('r_seed_2', 'u_seed_grossiste', 'Dantokpa Distribution', 'u_seed_awa',
      'o_seed_6', 4, 'Bon maïs, quelques sacs un peu humides.', 10);
  review('r_seed_3', 'u_seed_baobab', 'Restaurant Le Baobab', 'u_seed_sena',
      'o_seed_4', 4, 'Carottes correctes, un peu de retard sur la livraison.', 5);
  review('r_seed_4', 'u_seed_baobab', 'Restaurant Le Baobab', 'u_seed_yovo',
      null, 5, 'Les meilleurs ananas de la région !', 20);
  review('r_seed_5', 'u_seed_grossiste', 'Dantokpa Distribution', 'u_seed_yovo',
      null, 5, 'Coopérative sérieuse, quantités toujours au rendez-vous.', 30);
  review('r_seed_6', 'u_seed_hotel', 'Hôtel du Lac', 'u_seed_ferme', null, 5,
      'Œufs impeccables, on recommande.', 3);
  review('r_seed_7', 'u_seed_grossiste', 'Dantokpa Distribution', 'u_seed_riz',
      'o_seed_8', 3, 'Commande annulée au dernier moment, dommage.', 4);
  review('r_seed_8', 'u_seed_awa', 'Ferme Awa', 'u_seed_baobab', null, 4,
      'Client fiable, paiement rapide.', 14);
  for (final u in ['u_seed_awa', 'u_seed_yovo', 'u_seed_sena', 'u_seed_ferme',
      'u_seed_riz', 'u_seed_baobab']) {
    _recomputeRating(u);
  }

  void notif(String id, String uid, String type, String titre, String message,
      int hoursAgo, {bool lu = false}) {
    _db.execute(
      'INSERT OR IGNORE INTO notifications (id, user_id, type, titre, message, '
      'lu, created_at) VALUES (?,?,?,?,?,?,?)',
      [id, uid, type, titre, message, lu ? 1 : 0, ago(hours: hoursAgo)],
    );
  }

  // Acheteur Le Baobab
  notif('n_seed_1', 'u_seed_baobab', 'offre', 'Nouvelle offre près de vous',
      'Ferme Awa a publié des tomates fraîches à Bohicon.', 3);
  notif('n_seed_2', 'u_seed_baobab', 'livraison', 'Commande en livraison',
      'Vos 30 poulets bicyclette sont en route depuis Lokossa.', 20);
  notif('n_seed_3', 'u_seed_baobab', 'commande', 'Commande confirmée',
      'Coopérative Yovo a confirmé votre commande de 40 ananas.', 26);
  notif('n_seed_4', 'u_seed_baobab', 'livraison', 'Commande livrée',
      'Vos 20 kg de carottes ont été livrés. Pensez à noter le vendeur !', 140,
      lu: true);
  // Producteur Ferme Awa
  notif('n_seed_5', 'u_seed_awa', 'commande', 'Nouvelle commande',
      'Restaurant Le Baobab commande 50 kg de Tomates fraîches.', 1);
  notif('n_seed_6', 'u_seed_awa', 'avis', 'Nouvel avis reçu',
      'Dantokpa Distribution vous a attribué 4/5.', 240, lu: true);
  // Grossiste
  notif('n_seed_7', 'u_seed_grossiste', 'commande', 'Commande annulée',
      'Rizière Atacora a annulé la commande de Riz étuvé.', 96);
  notif('n_seed_8', 'u_seed_grossiste', 'commande', 'Commande confirmée',
      'Coop. Bio Zou a confirmé votre commande de 10 sacs de soja.', 22);
}

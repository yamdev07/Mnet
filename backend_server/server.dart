// Mnet — Backend réel (Dart) sur base de données SQLite.
//
// Vrai serveur REST + authentification JWT + base SQL (backend_server/mnet.db),
// partagée par TOUS les appareils du réseau. Sert aussi le build web et relaie
// le chat public (WebSocket /ws) sur le même port. Contrat d'API : voir
// docs/CONCEPTION_TECHNIQUE.md (§5).
//
// Lancement :  dart run backend_server/server.dart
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

const _port = 8080;
const _secret = 'mnet-dev-secret-change-me';
final Directory _webDir = Directory('build/web');
final Random _rng = Random.secure();

late final Database _db;
final Set<WebSocket> _wsClients = {};

Future<void> main() async {
  _openDatabase();
  _migrate();
  _seedIfEmpty();

  final server = await HttpServer.bind(InternetAddress.anyIPv4, _port);
  final users = _db.select('SELECT count(*) c FROM users').first['c'];
  final prods = _db.select('SELECT count(*) c FROM products').first['c'];
  stdout.writeln('Mnet backend (SQLite) → http://0.0.0.0:$_port'
      '  (API /api/v1, WS /ws, $users users, $prods produits)');

  await for (final req in server) {
    try {
      await _route(req);
    } catch (e) {
      await _json(req, HttpStatus.internalServerError, {'error': '$e'});
    }
  }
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
  ''');
}

// ---------------------------------------------------------------------------
// Routing
// ---------------------------------------------------------------------------

Future<void> _route(HttpRequest req) async {
  final path = req.uri.path;
  if (path == '/ws') return _handleWs(req);
  if (path.startsWith('/api/')) return _api(req);
  return _static(req);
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
      return _orders(req);
    case 'feed':
      return _feed(req);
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

Future<void> _orders(HttpRequest req) async {
  final me = _authUser(req);
  if (me == null) return _json(req, 401, {'error': 'non authentifié'});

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
    final qte = (body['quantite'] as num?) ?? 1;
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
        'en_attente',
        DateTime.now().toIso8601String(),
      ],
    );
    return _json(req, 201,
        _orderRow(_db.select('SELECT * FROM orders WHERE id=?', [id]).first));
  }
  return _json(req, 405, {'error': 'méthode non permise'});
}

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
      'vendeur_id': r['vendeur_id'],
      'vendeur_nom': r['vendeur_nom'],
      'lignes': _dec(r['lignes']) ?? [],
      'statut': r['statut'],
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
// Seed initial (données de démonstration si la base est vide)
// ---------------------------------------------------------------------------

void _seedIfEmpty() {
  final count = _db.select('SELECT count(*) c FROM users').first['c'] as int;
  if (count > 0) return;

  const bohicon = {'latitude': 7.1782, 'longitude': 2.0667, 'label': 'Bohicon'};
  const porto = {
    'latitude': 6.4969,
    'longitude': 2.6289,
    'label': 'Porto-Novo'
  };
  final salt = _newSalt();

  void addUser(String id, String nom, String tel, String role,
      List<String> cultures, Map loc, String adresse, double note) {
    _db.execute(
      'INSERT INTO users (id, role, nom, telephone, localisation, '
      'adresse_texte, cultures, saisonnalite, note_moyenne, verifie, salt, '
      'password_hash) VALUES (?,?,?,?,?,?,?,?,?,1,?,?)',
      [
        id, role, nom, tel, _enc(loc), adresse, _enc(cultures),
        'Nov - Mars', note, salt, _hash('1234', salt),
      ],
    );
  }

  addUser('u_seed_awa', 'Ferme Awa', '+22997000001', 'producteur',
      ['Tomate', 'Piment', 'Maïs'], bohicon, 'Bohicon', 4.6);
  addUser('u_seed_yovo', 'Coopérative Yovo', '+22997000003', 'producteur',
      ['Ananas', 'Manioc'], porto, 'Porto-Novo', 4.8);

  void addProduct(String id, String vid, String vnom, String titre,
      String culture, num prix, String unite, num stock, Map loc) {
    _db.execute(
      'INSERT INTO products (id, vendeur_id, vendeur_nom, titre, type_culture, '
      'description, prix, unite, quantite_disponible, disponibilite, '
      'localisation, photos, actif, created_at) '
      'VALUES (?,?,?,?,?,?,?,?,?,?,?,?,1,?)',
      [
        id, vid, vnom, titre, culture, '', prix, unite, stock, 'disponible',
        _enc(loc), _enc(<String>[]), DateTime.now().toIso8601String(),
      ],
    );
  }

  addProduct('p_seed_1', 'u_seed_awa', 'Ferme Awa', 'Tomates fraîches',
      'Tomate', 700, 'kg', 120, bohicon);
  addProduct('p_seed_2', 'u_seed_awa', 'Ferme Awa', 'Piment fort', 'Piment',
      1500, 'kg', 30, bohicon);
  addProduct('p_seed_3', 'u_seed_yovo', 'Coopérative Yovo',
      'Ananas pain de sucre', 'Ananas', 500, 'unite', 200, porto);

  void addPost(String id, String aid, String anom, String lieu, Map loc,
      String contenu, String productId, String date) {
    _db.execute(
      'INSERT INTO posts (id, auteur_id, auteur_nom, lieu_libelle, '
      'localisation, contenu, product_id, photos, created_at) '
      'VALUES (?,?,?,?,?,?,?,?,?)',
      [id, aid, anom, lieu, _enc(loc), contenu, productId, _enc(<String>[]),
        date],
    );
  }

  addPost('post_seed_1', 'u_seed_awa', 'Ferme Awa', 'Bohicon', bohicon,
      'Nouvelle récolte de tomates disponible ! Prix négociable pour les grosses quantités.',
      'p_seed_1', '2026-07-04T08:30:00.000');
  addPost('post_seed_2', 'u_seed_yovo', 'Coopérative Yovo', 'Porto-Novo',
      porto, 'Ananas pain de sucre à prix grossiste cette semaine.',
      'p_seed_3', '2026-07-03T17:00:00.000');
}

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/enums.dart';
import '../models/user.dart';
import 'mock/mock_data.dart';

/// Gère la session utilisateur. Expose l'utilisateur courant via un
/// [ValueNotifier] pour que l'UI se reconstruise à la connexion/déconnexion.
///
/// Le profil est persisté localement (survit à un rechargement de page) en
/// attendant l'API JWT du lot L1.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final ValueNotifier<User?> currentUser = ValueNotifier<User?>(null);
  static const _kUser = 'mnet_current_user';

  bool get isLoggedIn => currentUser.value != null;

  /// Recharge la session persistée (à appeler au démarrage).
  Future<void> restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kUser);
      if (raw != null) {
        currentUser.value =
            User.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }
    } catch (_) {
      // session illisible : on démarre déconnecté
    }
  }

  Future<void> _persist(User user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kUser, jsonEncode(user.toJson()));
    } catch (_) {}
  }

  /// Connexion simulée : renvoie un compte de démonstration selon le rôle.
  Future<User> login({
    required String telephone,
    required String password,
    required UserRole role,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final user = role == UserRole.producteur
        ? MockData.producteur
        : MockData.acheteur;
    currentUser.value = user;
    await _persist(user);
    return user;
  }

  /// Inscription simulée (téléphone + mot de passe + rôle).
  ///
  /// Pour un producteur, on collecte dès l'inscription ce qu'il produit et
  /// veut vendre ([cultures]), sa localisation et sa saisonnalité — conforme
  /// au cahier de charge (profil producteur).
  Future<User> register({
    required String nom,
    required String telephone,
    required String password,
    required UserRole role,
    List<String> cultures = const [],
    String? adresseTexte,
    String? saisonnalite,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final user = User(
      id: 'u_${DateTime.now().microsecondsSinceEpoch}',
      role: role,
      nom: nom,
      telephone: telephone,
      cultures: cultures,
      adresseTexte: adresseTexte,
      saisonnalite: saisonnalite,
    );
    currentUser.value = user;
    await _persist(user);
    return user;
  }

  /// Met à jour le profil de l'utilisateur connecté.
  Future<void> updateProfile({
    required String nom,
    required String telephone,
    String? adresseTexte,
    List<String>? cultures,
    String? saisonnalite,
  }) async {
    final current = currentUser.value;
    if (current == null) return;
    final updated = current.copyWith(
      nom: nom,
      telephone: telephone,
      adresseTexte: adresseTexte,
      cultures: cultures,
      saisonnalite: saisonnalite,
    );
    currentUser.value = updated;
    await _persist(updated);
  }

  Future<void> logout() async {
    currentUser.value = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kUser);
    } catch (_) {}
  }
}

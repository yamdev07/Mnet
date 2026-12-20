import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../models/enums.dart';
import '../models/user.dart';
import 'notification_service.dart';

/// Session utilisateur, branchée sur le backend réel (JWT).
/// Le jeton est persisté (localStorage sur web) pour rester connecté après un
/// rechargement.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final ValueNotifier<User?> currentUser = ValueNotifier<User?>(null);
  static const _kToken = 'mnet_token';

  bool get isLoggedIn => currentUser.value != null;

  /// Recharge la session : relit le jeton et récupère le profil depuis l'API.
  Future<void> restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(_kToken);
      if (token == null) return;
      ApiClient.instance.token = token;
      final res = await ApiClient.instance.dio.get(ApiEndpoints.me);
      currentUser.value =
          User.fromJson(res.data as Map<String, dynamic>);
      NotificationService.instance.start();
    } catch (_) {
      await logout();
    }
  }

  /// Recharge le profil depuis l'API (ex. après un avis reçu → note à jour).
  Future<void> refreshProfile() async {
    if (!isLoggedIn) return;
    try {
      final res = await ApiClient.instance.dio.get(ApiEndpoints.me);
      currentUser.value = User.fromJson(res.data as Map<String, dynamic>);
    } catch (_) {}
  }

  Future<User> login({
    required String telephone,
    required String password,
    UserRole? role,
  }) async {
    final res = await ApiClient.instance.dio.post(
      ApiEndpoints.login,
      data: {'telephone': telephone, 'password': password},
    );
    return _onAuth(res.data as Map<String, dynamic>);
  }

  Future<User> register({
    required String nom,
    required String telephone,
    required String password,
    required UserRole role,
    List<String> cultures = const [],
    String? adresseTexte,
    String? saisonnalite,
  }) async {
    final res = await ApiClient.instance.dio.post(
      ApiEndpoints.register,
      data: {
        'nom': nom,
        'telephone': telephone,
        'password': password,
        'role': role.api,
        'cultures': cultures,
        'adresse_texte': adresseTexte,
        'saisonnalite': saisonnalite,
      },
    );
    return _onAuth(res.data as Map<String, dynamic>);
  }

  Future<User> _onAuth(Map<String, dynamic> data) async {
    final token = data['token'] as String;
    ApiClient.instance.token = token;
    final user = User.fromJson(data['user'] as Map<String, dynamic>);
    currentUser.value = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, token);
    NotificationService.instance.start();
    return user;
  }

  Future<void> updateProfile({
    required String nom,
    required String telephone,
    String? adresseTexte,
    List<String>? cultures,
    String? saisonnalite,
  }) async {
    final res = await ApiClient.instance.dio.patch(
      ApiEndpoints.me,
      data: {
        'nom': nom,
        'telephone': telephone,
        'adresse_texte': adresseTexte,
        'saisonnalite': saisonnalite,
        if (cultures != null) 'cultures': cultures,
      },
    );
    currentUser.value = User.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> logout() async {
    NotificationService.instance.stop();
    currentUser.value = null;
    ApiClient.instance.token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
  }
}

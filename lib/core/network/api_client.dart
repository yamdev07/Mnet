import 'package:dio/dio.dart';

/// Client HTTP unique vers le backend Mnet.
///
/// L'URL de base est déduite de l'origine de la page (web) : l'app est servie
/// par le backend lui-même, donc l'API est sur le même hôte (`/api/v1`).
/// Le jeton JWT est ajouté automatiquement à chaque requête.
class ApiClient {
  ApiClient._() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  static final ApiClient instance = ApiClient._();

  /// Jeton JWT courant (défini par AuthService à la connexion).
  String? token;

  static String _baseUrl() {
    final b = Uri.base;
    final port = b.hasPort ? b.port : (b.scheme == 'https' ? 443 : 80);
    return '${b.scheme}://${b.host}:$port/api/v1';
  }

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: _baseUrl(),
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );

  Dio get dio => _dio;
}

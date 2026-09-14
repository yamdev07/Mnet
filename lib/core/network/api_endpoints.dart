/// Chemins de l'API custom Mnet, alignés sur docs/CONCEPTION_TECHNIQUE.md §5.
class ApiEndpoints {
  ApiEndpoints._();

  // Auth
  static const String register = '/auth/register';
  static const String verifyOtp = '/auth/verify-otp';
  static const String login = '/auth/login';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';

  // Utilisateurs
  static const String me = '/users/me';
  static const String nearby = '/users/nearby';
  static String user(String id) => '/users/$id';

  // Catalogue
  static const String products = '/products';
  static String product(String id) => '/products/$id';

  // Fil
  static const String feed = '/feed';

  // Commandes & paiement
  static const String orders = '/orders';
  static String orderStatus(String id) => '/orders/$id/status';
  static const String initiatePayment = '/payments/initiate';

  // Avis (GET /reviews?user=<id> · POST /reviews)
  static const String reviews = '/reviews';

  // Notifications
  static const String notifications = '/notifications';
  static const String notificationsRead = '/notifications/read';
}

import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../models/review.dart';

/// Avis et notation, branchés sur le backend réel (`/reviews`).
/// Le serveur recalcule la note moyenne de la cible à chaque nouvel avis.
class ReviewService {
  ReviewService._();
  static final ReviewService instance = ReviewService._();

  Future<List<Review>> forUser(String userId) async {
    final res = await ApiClient.instance.dio.get(
      ApiEndpoints.reviews,
      queryParameters: {'user': userId},
    );
    return (res.data['reviews'] as List)
        .map((e) => Review.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Review> add({
    required String cibleId,
    required int note,
    String commentaire = '',
    String? orderId,
  }) async {
    final res = await ApiClient.instance.dio.post(
      ApiEndpoints.reviews,
      data: {
        'cible_id': cibleId,
        'note': note,
        'commentaire': commentaire,
        'order_id': orderId,
      },
    );
    return Review.fromJson(res.data as Map<String, dynamic>);
  }
}

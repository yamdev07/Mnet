import '../models/review.dart';
import 'mock/mock_data.dart';

/// Avis et notation des vendeurs/acheteurs.
/// Branchera `POST /reviews` et `GET /users/:id/reviews` en lot L5.
class ReviewService {
  ReviewService._();
  static final ReviewService instance = ReviewService._();

  final List<Review> _reviews = [...MockData.reviews];

  Future<List<Review>> forUser(String userId) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return _reviews.where((r) => r.cibleId == userId).toList();
  }

  Future<double> averageFor(String userId) async {
    final list = await forUser(userId);
    if (list.isEmpty) return 0;
    final total = list.fold<int>(0, (sum, r) => sum + r.note);
    return total / list.length;
  }

  Future<Review> add(Review review) async {
    _reviews.insert(0, review);
    return review;
  }
}

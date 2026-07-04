import '../models/post.dart';
import 'mock/mock_data.dart';

/// Fil d'actualité. Les posts sont triés du plus récent au plus ancien ;
/// l'UI met le LIEU en tête de chaque post (règle métier du cahier de charge).
/// Branchera `GET/POST /feed` (+ WebSocket `feed:new`) en lot L3.
class FeedService {
  FeedService._();
  static final FeedService instance = FeedService._();

  final List<Post> _posts = [...MockData.posts];

  Future<List<Post>> feed() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final sorted = [..._posts]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sorted;
  }

  Future<Post> publish(Post post) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _posts.insert(0, post);
    return post;
  }
}

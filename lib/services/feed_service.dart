import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../models/post.dart';

/// Fil d'actualité, branché sur le backend réel (`/feed`).
/// Les posts sont triés côté serveur (plus récent d'abord) ; l'UI met le LIEU
/// en tête de chaque post (règle métier du cahier de charge).
class FeedService {
  FeedService._();
  static final FeedService instance = FeedService._();

  Future<List<Post>> feed() async {
    final res = await ApiClient.instance.dio.get(ApiEndpoints.feed);
    return (res.data['posts'] as List)
        .map((e) => Post.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Post> publish(Post post) async {
    final res = await ApiClient.instance.dio.post(
      ApiEndpoints.feed,
      data: {
        'contenu': post.contenu,
        'lieu_libelle': post.lieuLibelle,
        'localisation': post.localisation?.toJson(),
        'product_id': post.productId,
        'photos': post.photos,
      },
    );
    return Post.fromJson(res.data as Map<String, dynamic>);
  }
}

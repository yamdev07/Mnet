import 'package:flutter/material.dart';
import '../../models/post.dart';
import '../../services/feed_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/post_card.dart';

/// Fil d'actualité : liste des posts, chacun avec le LIEU mis en tête.
class FeedPage extends StatefulWidget {
  const FeedPage({super.key});

  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage> {
  late Future<List<Post>> _future;

  @override
  void initState() {
    super.initState();
    _future = FeedService.instance.feed();
  }

  Future<void> _refresh() async {
    setState(() => _future = FeedService.instance.feed());
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fil d\'actualité')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Post>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final posts = snapshot.data ?? [];
            if (posts.isEmpty) {
              return const EmptyState(
                icon: Icons.dynamic_feed,
                message: 'Aucune publication pour le moment.',
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: posts.length,
              itemBuilder: (context, i) => PostCard(post: posts[i]),
            );
          },
        ),
      ),
    );
  }
}

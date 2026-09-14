import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../models/post.dart';
import '../../services/feed_service.dart';
import '../../services/geo_service.dart';
import '../../services/product_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/mnet_logo.dart';
import '../../widgets/notification_bell.dart';
import '../../widgets/post_card.dart';
import '../market/product_detail_page.dart';

/// Fil d'actualité : liste des posts, chacun avec le LIEU mis en tête.
/// Header de marque : logo Mnet + localisation + cloche de notifications.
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

  Future<void> _openProduct(String id) async {
    try {
      final product = await ProductService.instance.byId(id);
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ProductDetailPage(product: product)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ce produit n\'est plus disponible.')),
      );
    }
  }

  String get _city {
    final label = GeoService.instance.currentPosition.label;
    return label.contains(',') ? label.split(',').last.trim() : label;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 16,
        title: MnetLogo(
          subtitle: Row(
            children: [
              const Icon(Icons.place, size: 13, color: AppColors.accent),
              const SizedBox(width: 2),
              Text(
                _city,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        actions: const [NotificationBell(), SizedBox(width: 4)],
      ),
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
              itemBuilder: (context, i) => PostCard(
                post: posts[i],
                onTap: posts[i].productId == null
                    ? null
                    : () => _openProduct(posts[i].productId!),
              ),
            );
          },
        ),
      ),
    );
  }
}

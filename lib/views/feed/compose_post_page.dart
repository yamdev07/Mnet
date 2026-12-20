import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../models/post.dart';
import '../../models/product.dart';
import '../../services/auth_service.dart';
import '../../services/feed_service.dart';
import '../../services/product_service.dart';
import '../../widgets/content_width.dart';
import '../../widgets/culture_visual.dart';

/// Rédaction d'une publication du fil.
///
/// ⭐ Le LIEU est demandé en premier : c'est lui qui est mis en tête du post
/// (règle métier du cahier de charge). Un producteur peut rattacher une de ses
/// offres à la publication pour que les lecteurs ouvrent la fiche produit.
class ComposePostPage extends StatefulWidget {
  const ComposePostPage({super.key});

  @override
  State<ComposePostPage> createState() => _ComposePostPageState();
}

class _ComposePostPageState extends State<ComposePostPage> {
  final _formKey = GlobalKey<FormState>();
  final _contenuCtrl = TextEditingController();
  late final _lieuCtrl = TextEditingController(
    text: AuthService.instance.currentUser.value?.adresseTexte ?? '',
  );

  List<Product> _mesProduits = [];
  Product? _produitLie;
  bool _envoi = false;

  @override
  void initState() {
    super.initState();
    _chargerMesProduits();
  }

  Future<void> _chargerMesProduits() async {
    final user = AuthService.instance.currentUser.value;
    if (user == null || !user.isProducteur) return;
    try {
      final produits = await ProductService.instance.byVendeur(user.id);
      if (mounted) setState(() => _mesProduits = produits);
    } catch (_) {
      // Sans catalogue, on publie simplement sans produit associé.
    }
  }

  @override
  void dispose() {
    _contenuCtrl.dispose();
    _lieuCtrl.dispose();
    super.dispose();
  }

  Future<void> _publier() async {
    if (!_formKey.currentState!.validate()) return;
    final user = AuthService.instance.currentUser.value;
    if (user == null) return;
    setState(() => _envoi = true);
    try {
      await FeedService.instance.publish(
        Post(
          id: '',
          auteurId: user.id,
          auteurNom: user.nom,
          lieuLibelle: _lieuCtrl.text.trim(),
          localisation: user.localisation,
          contenu: _contenuCtrl.text.trim(),
          productId: _produitLie?.id,
          createdAt: DateTime.now(),
        ),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _envoi = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Publication impossible, réessayez.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser.value;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nouvelle publication'),
        actions: [
          TextButton.icon(
            onPressed: _envoi ? null : _publier,
            icon: _envoi
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send, size: 18),
            label: const Text('Publier'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ContentWidth(
        child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // 1. Le lieu, mis en tête du post une fois publié.
            TextFormField(
              controller: _lieuCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Lieu',
                hintText: 'Bohicon, Marché Dantokpa…',
                prefixIcon: Icon(Icons.place_outlined),
                helperText: 'Affiché en tête de votre publication',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Indiquez le lieu' : null,
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _contenuCtrl,
              maxLines: 6,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Votre message',
                hintText: user?.isProducteur ?? false
                    ? 'Nouvelle récolte, prix, disponibilité…'
                    : 'Ce que vous recherchez, en quelle quantité…',
                alignLabelWithHint: true,
              ),
              validator: (v) => (v == null || v.trim().length < 5)
                  ? 'Écrivez au moins quelques mots'
                  : null,
            ),
            if (_mesProduits.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Associer une de mes offres (facultatif)',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              const Text(
                'Les lecteurs pourront ouvrir la fiche produit depuis le post.',
                style: TextStyle(
                    fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _mesProduits.map((p) {
                  final selected = _produitLie?.id == p.id;
                  return FilterChip(
                    label: Text(p.titre),
                    avatar: CultureVisual(culture: p.typeCulture, size: 22),
                    selected: selected,
                    showCheckmark: false,
                    selectedColor: AppColors.primaryLight,
                    onSelected: (v) =>
                        setState(() => _produitLie = v ? p : null),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../../widgets/content_width.dart';
import '../../core/theme/app_colors.dart';
import '../../models/user.dart';
import '../../services/auth_service.dart';

/// Édition du profil de l'utilisateur connecté.
/// Champs producteur (ce qu'il vend, saisonnalité) affichés seulement pour eux.
class EditProfilePage extends StatefulWidget {
  final User user;

  const EditProfilePage({super.key, required this.user});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final _nomCtrl = TextEditingController(text: widget.user.nom);
  late final _telCtrl = TextEditingController(text: widget.user.telephone);
  late final _lieuCtrl =
      TextEditingController(text: widget.user.adresseTexte ?? '');
  late final _saisonCtrl =
      TextEditingController(text: widget.user.saisonnalite ?? '');
  final _cultureCtrl = TextEditingController();
  late final List<String> _cultures = [...widget.user.cultures];

  bool get _isProducteur => widget.user.isProducteur;

  @override
  void dispose() {
    _nomCtrl.dispose();
    _telCtrl.dispose();
    _lieuCtrl.dispose();
    _saisonCtrl.dispose();
    _cultureCtrl.dispose();
    super.dispose();
  }

  void _addCulture([String? value]) {
    final v = (value ?? _cultureCtrl.text).trim();
    if (v.isEmpty) return;
    if (!_cultures.any((c) => c.toLowerCase() == v.toLowerCase())) {
      setState(() => _cultures.add(v));
    }
    _cultureCtrl.clear();
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (_nomCtrl.text.trim().isEmpty || _telCtrl.text.trim().isEmpty) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Le nom et le téléphone sont obligatoires.')));
      return;
    }
    await AuthService.instance.updateProfile(
      nom: _nomCtrl.text.trim(),
      telephone: _telCtrl.text.trim(),
      adresseTexte: _lieuCtrl.text.trim(),
      cultures: _isProducteur ? _cultures : null,
      saisonnalite: _isProducteur ? _saisonCtrl.text.trim() : null,
    );
    messenger.showSnackBar(
        const SnackBar(content: Text('Profil mis à jour')));
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Modifier le profil')),
      body: ContentWidth(
        maxWidth: 480,
        child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: CircleAvatar(
              radius: 40,
              backgroundColor: AppColors.primaryLight,
              child: Text(
                _initials(_nomCtrl.text),
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _nomCtrl,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Nom / Raison sociale',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _telCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Téléphone',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _lieuCtrl,
            decoration: const InputDecoration(
              labelText: 'Localisation (ville)',
              prefixIcon: Icon(Icons.place_outlined),
            ),
          ),
          if (_isProducteur) ...[
            const SizedBox(height: 24),
            const Text(
              'Ce que je vends',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            const SizedBox(height: 12),
            if (_cultures.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _cultures
                    .map((c) => Chip(
                          label: Text(c),
                          backgroundColor: AppColors.primaryLight,
                          side: BorderSide.none,
                          onDeleted: () =>
                              setState(() => _cultures.remove(c)),
                        ))
                    .toList(),
              ),
            if (_cultures.isNotEmpty) const SizedBox(height: 10),
            TextField(
              controller: _cultureCtrl,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _addCulture(),
              decoration: InputDecoration(
                hintText: 'Ajouter un produit…',
                prefixIcon: const Icon(Icons.eco_outlined),
                suffixIcon: IconButton(
                  icon:
                      const Icon(Icons.add_circle, color: AppColors.primary),
                  onPressed: _addCulture,
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _saisonCtrl,
              decoration: const InputDecoration(
                labelText: 'Saisonnalité (ex : Nov - Mars)',
                prefixIcon: Icon(Icons.calendar_today_outlined),
              ),
            ),
          ],
          const SizedBox(height: 28),
          ElevatedButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check),
            label: const Text('Enregistrer'),
          ),
        ],
      ),
      ),
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
}

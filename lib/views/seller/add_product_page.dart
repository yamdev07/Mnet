import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../models/enums.dart';
import '../../models/product.dart';
import '../../services/auth_service.dart';
import '../../services/product_service.dart';
import '../../widgets/content_width.dart';
import '../../widgets/culture_visual.dart';

/// Formulaire d'ajout d'un produit (photo à venir en lot L2).
///
/// Peut être pré-rempli depuis le back office (ajout rapide d'une culture de
/// la filière du producteur) via [initialCulture] / [initialUnit].
class AddProductPage extends StatefulWidget {
  final String? initialTitre;
  final String? initialCulture;
  final ProductUnit? initialUnit;

  const AddProductPage({
    super.key,
    this.initialTitre,
    this.initialCulture,
    this.initialUnit,
  });

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  final _formKey = GlobalKey<FormState>();
  late final _titreCtrl =
      TextEditingController(text: widget.initialTitre ?? widget.initialCulture);
  late final _cultureCtrl =
      TextEditingController(text: widget.initialCulture);
  final _prixCtrl = TextEditingController();
  final _stockCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  late final _saisonCtrl = TextEditingController(
    text: AuthService.instance.currentUser.value?.saisonnalite ?? '',
  );
  late ProductUnit _unite = widget.initialUnit ?? ProductUnit.kg;
  Availability _disponibilite = Availability.disponible;
  bool _envoi = false;

  @override
  void dispose() {
    _titreCtrl.dispose();
    _cultureCtrl.dispose();
    _prixCtrl.dispose();
    _stockCtrl.dispose();
    _descriptionCtrl.dispose();
    _saisonCtrl.dispose();
    super.dispose();
  }

  /// Nombre strictement positif attendu (prix, stock). Le stock peut être nul
  /// quand l'offre est « sur commande » ou « épuisée ».
  String? _validNombre(String? v, {required bool zeroAutorise}) {
    final n = double.tryParse((v ?? '').replaceAll(',', '.'));
    if (n == null) return 'Nombre attendu';
    if (n < 0) return 'Valeur négative';
    if (n == 0 && !zeroAutorise) return 'Doit être supérieur à 0';
    return null;
  }

  double _nombre(TextEditingController c) =>
      double.tryParse(c.text.replaceAll(',', '.')) ?? 0;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final user = AuthService.instance.currentUser.value;
    if (user == null) return;
    setState(() => _envoi = true);
    final saison = _saisonCtrl.text.trim();
    final product = Product(
      id: '',
      vendeurId: user.id,
      vendeurNom: user.nom,
      titre: _titreCtrl.text.trim(),
      typeCulture: _cultureCtrl.text.trim(),
      description: _descriptionCtrl.text.trim(),
      prix: _nombre(_prixCtrl),
      unite: _unite,
      quantiteDisponible: _nombre(_stockCtrl),
      disponibilite: _disponibilite,
      saisonnalite: saison.isEmpty ? null : saison,
      localisation: user.localisation,
    );
    try {
      await ProductService.instance.create(product);
      if (mounted) Navigator.pop(context, true);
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
    final culture = _cultureCtrl.text.trim();
    return Scaffold(
      appBar: AppBar(title: const Text('Nouveau produit')),
      body: ContentWidth(
        child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            Row(
              children: [
                CultureVisual(culture: culture, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    culture.isEmpty
                        ? 'Renseignez la culture pour voir sa vignette.'
                        : 'Vignette de votre offre « $culture ».',
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _titreCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Titre',
                hintText: 'Tomates fraîches',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Champ requis' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _cultureCtrl,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Type de culture',
                hintText: 'Tomate, Ananas, Poulet…',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Champ requis' : null,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _prixCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        const InputDecoration(labelText: 'Prix (FCFA)'),
                    validator: (v) => _validNombre(v, zeroAutorise: false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<ProductUnit>(
                    value: _unite,
                    decoration: const InputDecoration(labelText: 'Unité'),
                    items: ProductUnit.values
                        .map((u) => DropdownMenuItem(
                              value: u,
                              child: Text(u.label),
                            ))
                        .toList(),
                    onChanged: (u) => setState(() => _unite = u ?? _unite),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _stockCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Quantité disponible (${_unite.label})',
                helperText: _disponibilite == Availability.disponible
                    ? null
                    : 'Peut rester à 0 pour « ${_disponibilite.label} »',
              ),
              validator: (v) => _validNombre(
                v,
                zeroAutorise: _disponibilite != Availability.disponible,
              ),
            ),
            const SizedBox(height: 18),
            const Text('Disponibilité',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: Availability.values
                  .map((a) => ChoiceChip(
                        label: Text(a.label),
                        selected: _disponibilite == a,
                        showCheckmark: false,
                        selectedColor: AppColors.primaryLight,
                        onSelected: (_) =>
                            setState(() => _disponibilite = a),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _saisonCtrl,
              decoration: const InputDecoration(
                labelText: 'Saisonnalité (facultatif)',
                hintText: 'Nov - Mars, Toute l\'année…',
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descriptionCtrl,
              maxLines: 4,
              maxLength: 400,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Description (facultatif)',
                hintText: 'Qualité, calibre, conditionnement, livraison…',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: _envoi ? null : _save,
              icon: _envoi
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.publish),
              label: const Text('Publier'),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

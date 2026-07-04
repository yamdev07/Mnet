import 'package:flutter/material.dart';
import '../../models/enums.dart';
import '../../models/product.dart';
import '../../services/auth_service.dart';
import '../../services/product_service.dart';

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
  late ProductUnit _unite = widget.initialUnit ?? ProductUnit.kg;

  @override
  void dispose() {
    _titreCtrl.dispose();
    _cultureCtrl.dispose();
    _prixCtrl.dispose();
    _stockCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final user = AuthService.instance.currentUser.value;
    if (user == null) return;
    final product = Product(
      id: 'p_${DateTime.now().microsecondsSinceEpoch}',
      vendeurId: user.id,
      vendeurNom: user.nom,
      titre: _titreCtrl.text.trim(),
      typeCulture: _cultureCtrl.text.trim(),
      prix: double.tryParse(_prixCtrl.text) ?? 0,
      unite: _unite,
      quantiteDisponible: double.tryParse(_stockCtrl.text) ?? 0,
      localisation: user.localisation,
    );
    await ProductService.instance.create(product);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nouveau produit')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _titreCtrl,
              decoration: const InputDecoration(labelText: 'Titre'),
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Champ requis' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _cultureCtrl,
              decoration: const InputDecoration(labelText: 'Type de culture'),
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Champ requis' : null,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _prixCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Prix (FCFA)'),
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
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: 'Quantité disponible'),
            ),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: _save,
              child: const Text('Publier'),
            ),
          ],
        ),
      ),
    );
  }
}

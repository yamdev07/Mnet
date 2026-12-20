import 'package:flutter/material.dart';
import '../../widgets/content_width.dart';
import '../../core/theme/app_colors.dart';
import '../../models/enums.dart';
import '../../services/auth_service.dart';
import 'otp_page.dart';

/// Inscription : nom, téléphone, mot de passe, rôle.
/// Pour un **producteur**, on recueille dès l'inscription ce qu'il produit et
/// veut vendre (cultures), sa localisation et sa saisonnalité — ces données
/// définissent ensuite l'interface dédiée de son back office.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _nomCtrl = TextEditingController();
  final _telCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _cultureCtrl = TextEditingController();
  final _lieuCtrl = TextEditingController();
  final _saisonCtrl = TextEditingController();

  UserRole _role = UserRole.acheteur;
  final List<String> _cultures = [];

  static const _suggestions = [
    'Tomate', 'Piment', 'Oignon', 'Ananas', 'Mangue',
    'Maïs', 'Manioc', 'Riz', 'Igname',
  ];

  @override
  void dispose() {
    _nomCtrl.dispose();
    _telCtrl.dispose();
    _passCtrl.dispose();
    _cultureCtrl.dispose();
    _lieuCtrl.dispose();
    _saisonCtrl.dispose();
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

  Future<void> _submit() async {
    final messenger = ScaffoldMessenger.of(context);
    if (_nomCtrl.text.trim().isEmpty || _telCtrl.text.trim().isEmpty) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Renseignez votre nom et votre téléphone.')));
      return;
    }
    if (_role == UserRole.producteur && _cultures.isEmpty) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Indiquez au moins un produit que vous vendez.')));
      return;
    }

    final navigator = Navigator.of(context);
    final verified = await navigator.push<bool>(
      MaterialPageRoute(builder: (_) => const OtpPage()),
    );
    if (verified != true) return;

    try {
      await AuthService.instance.register(
        nom: _nomCtrl.text.trim(),
        telephone: _telCtrl.text.trim(),
        password: _passCtrl.text,
        role: _role,
        cultures: _cultures,
        adresseTexte:
            _lieuCtrl.text.trim().isEmpty ? null : _lieuCtrl.text.trim(),
        saisonnalite:
            _saisonCtrl.text.trim().isEmpty ? null : _saisonCtrl.text.trim(),
      );
    } catch (_) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Inscription impossible (téléphone déjà utilisé ?).')));
      return;
    }
    if (navigator.canPop()) navigator.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final isProducteur = _role == UserRole.producteur;
    return Scaffold(
      appBar: AppBar(title: const Text('Créer un compte')),
      body: ContentWidth(
        maxWidth: 480,
        child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          SegmentedButton<UserRole>(
            segments: const [
              ButtonSegment(value: UserRole.acheteur, label: Text('Acheteur')),
              ButtonSegment(
                  value: UserRole.producteur, label: Text('Producteur')),
            ],
            selected: {_role},
            onSelectionChanged: (s) => setState(() => _role = s.first),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _nomCtrl,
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
            controller: _passCtrl,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Mot de passe',
              prefixIcon: Icon(Icons.lock_outline),
            ),
          ),
          if (isProducteur) _buildProducteurSection(),
          const SizedBox(height: 28),
          ElevatedButton(
            onPressed: _submit,
            child: const Text('Continuer'),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildProducteurSection() {
    final remaining = _suggestions
        .where((s) =>
            !_cultures.any((c) => c.toLowerCase() == s.toLowerCase()))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 26),
        const Row(
          children: [
            Icon(Icons.agriculture, color: AppColors.primary, size: 20),
            SizedBox(width: 8),
            Text(
              'Votre activité agricole',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Que produisez-vous et vendez-vous ?',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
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
                      onDeleted: () => setState(() => _cultures.remove(c)),
                    ))
                .toList(),
          ),
        if (_cultures.isNotEmpty) const SizedBox(height: 10),
        TextField(
          controller: _cultureCtrl,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _addCulture(),
          decoration: InputDecoration(
            hintText: 'Ajouter un produit (ex : Tomate)…',
            prefixIcon: const Icon(Icons.eco_outlined),
            suffixIcon: IconButton(
              icon: const Icon(Icons.add_circle, color: AppColors.primary),
              onPressed: _addCulture,
            ),
          ),
        ),
        if (remaining.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: remaining
                .map((s) => ActionChip(
                      label: Text('+ $s'),
                      onPressed: () => _addCulture(s),
                    ))
                .toList(),
          ),
        ],
        const SizedBox(height: 16),
        TextField(
          controller: _lieuCtrl,
          decoration: const InputDecoration(
            labelText: 'Localisation (ville)',
            prefixIcon: Icon(Icons.place_outlined),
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
    );
  }
}

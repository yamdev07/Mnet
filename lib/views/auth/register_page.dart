import 'package:flutter/material.dart';
import '../../models/enums.dart';
import '../../services/auth_service.dart';
import 'otp_page.dart';

/// Inscription : nom, téléphone, mot de passe, rôle.
/// Le téléphone est l'identité principale (et le canal Mobile Money).
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _nomCtrl = TextEditingController();
  final _telCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  UserRole _role = UserRole.acheteur;

  @override
  void dispose() {
    _nomCtrl.dispose();
    _telCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // Le téléphone est vérifié par OTP avant de créer réellement le compte.
    final navigator = Navigator.of(context);
    final verified = await navigator.push<bool>(
      MaterialPageRoute(builder: (_) => const OtpPage()),
    );
    if (verified != true) return;
    await AuthService.instance.register(
      nom: _nomCtrl.text.trim(),
      telephone: _telCtrl.text.trim(),
      password: _passCtrl.text,
      role: _role,
    );
    // Compte créé et connecté : on referme l'inscription en signalant le succès.
    if (navigator.canPop()) navigator.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Créer un compte')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<UserRole>(
              segments: const [
                ButtonSegment(
                    value: UserRole.acheteur, label: Text('Acheteur')),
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
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _telCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Téléphone',
                prefixIcon: Icon(Icons.phone),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _passCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Mot de passe',
                prefixIcon: Icon(Icons.lock),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _submit,
              child: const Text('Continuer'),
            ),
          ],
        ),
      ),
    );
  }
}

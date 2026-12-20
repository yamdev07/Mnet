import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../models/enums.dart';
import '../../services/auth_service.dart';
import '../../widgets/content_width.dart';
import 'register_page.dart';

/// Connexion par téléphone + mot de passe, avec choix du rôle.
/// (Le rôle « fournisseur » du prototype devient « producteur ».)
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _telCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  UserRole _role = UserRole.acheteur;
  bool _loading = false;

  @override
  void dispose() {
    _telCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      await AuthService.instance.login(
        telephone: _telCtrl.text.trim(),
        password: _passCtrl.text,
        role: _role,
      );
      if (!mounted) return;
      // La connexion est un « portail » : on rend la main à l'écran appelant.
      if (Navigator.canPop(context)) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Identifiants invalides ou serveur indisponible.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ContentWidth(
          maxWidth: 440,
          child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              Center(
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Icon(Icons.agriculture,
                      size: 40, color: AppColors.primaryDark),
                ),
              ),
              const SizedBox(height: 14),
              const Center(
                child: Text(
                  'Mnet',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              const Center(
                child: Text(
                  'Producteurs & acheteurs, en direct',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
              const SizedBox(height: 32),
              SegmentedButton<UserRole>(
                segments: const [
                  ButtonSegment(
                    value: UserRole.acheteur,
                    label: Text('Acheteur'),
                    icon: Icon(Icons.shopping_basket),
                  ),
                  ButtonSegment(
                    value: UserRole.producteur,
                    label: Text('Producteur'),
                    icon: Icon(Icons.agriculture),
                  ),
                ],
                selected: {_role},
                onSelectionChanged: (s) => setState(() => _role = s.first),
              ),
              const SizedBox(height: 20),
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
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Se connecter'),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () async {
                  final navigator = Navigator.of(context);
                  final ok = await navigator.push<bool>(
                    MaterialPageRoute(builder: (_) => const RegisterPage()),
                  );
                  // Si l'inscription a réussi, on referme aussi la connexion.
                  if (ok == true && navigator.canPop()) navigator.pop(true);
                },
                child: const Text('Créer un compte'),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}

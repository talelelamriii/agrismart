import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import 'theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool inscription = true;
  final nom = TextEditingController();
  final email = TextEditingController();
  final mdp = TextEditingController();
  String gouvernorat = coordonneesGouvernorats.keys.first;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 24),
            const Icon(Icons.water_drop, size: 56, color: AgriColors.vert),
            const SizedBox(height: 8),
            Text('AgriSmart', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AgriColors.vert, fontWeight: FontWeight.bold)),
            const Text('Irriguez et fertilisez au bon moment.', textAlign: TextAlign.center),
            const SizedBox(height: 28),
            if (inscription) ...[
              TextField(controller: nom, decoration: const InputDecoration(labelText: 'Nom complet')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: gouvernorat,
                decoration: const InputDecoration(labelText: 'Gouvernorat'),
                items: [for (final g in coordonneesGouvernorats.keys) DropdownMenuItem(value: g, child: Text(g))],
                onChanged: (v) => setState(() => gouvernorat = v!),
              ),
              const SizedBox(height: 12),
            ],
            TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
            const SizedBox(height: 12),
            TextField(controller: mdp, obscureText: true, decoration: const InputDecoration(labelText: 'Mot de passe', helperText: '8 caractères minimum')),
            if (auth.erreur != null)
              Padding(padding: const EdgeInsets.only(top: 12), child: Text(auth.erreur!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600))),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: auth.chargement
                  ? null
                  : () => inscription
                      ? auth.inscrire(nom: nom.text, email: email.text, motDePasse: mdp.text, gouvernorat: gouvernorat)
                      : auth.connecter(email.text, mdp.text),
              child: Text(inscription ? 'Créer mon compte' : 'Se connecter'),
            ),
            TextButton(
              onPressed: () => setState(() => inscription = !inscription),
              child: Text(inscription ? 'Déjà un compte ? Se connecter' : 'Pas encore de compte ? Créer un compte'),
            ),
          ],
        ),
      ),
    );
  }
}

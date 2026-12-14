// Authentifie le visiteur par e-mail et mot de passe et propose l’inscription.

import 'package:flutter/material.dart';
import '../api.dart';
import '../forum_controller.dart';
import '../widgets.dart';
import 'compte_page.dart';

// Renvoie true si le compte actif peut écrire, après connexion si nécessaire.
Future<bool> demanderConnexion(
  BuildContext context,
  ForumController controller,
) async {
  if (controller.peutEcrire) return true;
  final connecte = await Navigator.push<bool>(
    context,
    MaterialPageRoute(builder: (_) => ConnexionPage(controller: controller)),
  );
  return connecte == true;
}

// Le formulaire conserve son état local pendant la requête (saisie, attente, erreur).
class ConnexionPage extends StatefulWidget {
  const ConnexionPage({super.key, required this.controller});
  final ForumController controller;
  @override
  State<ConnexionPage> createState() => _ConnexionPageState();
}

class _ConnexionPageState extends State<ConnexionPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _chargement = false;
  String? _erreur;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  // L’inscription renvoie l’e-mail à cette page pour préremplir le formulaire de connexion.
  Future<void> _inscrire() async {
    final email = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => ComptePage(controller: widget.controller),
      ),
    );
    if (!mounted || email == null) return;
    _email.text = email;
    _password.clear();
    setState(() => _erreur = null);
    informer(context, 'Compte créé. Vous pouvez maintenant vous connecter.');
  }

  // Le bouton et la touche de validation du clavier appellent cette méthode.
  // Le formulaire valide les champs, attend la session puis se ferme en cas de succès.
  Future<void> _connecter() async {
    if (_chargement || !_form.currentState!.validate()) return;
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      await widget.controller.connecterApi(_email.text, _password.text);
      _password.clear();
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      // Après l’attente réseau, mounted vérifie que la page existe encore avant d’afficher
      // l’erreur.
      if (mounted) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_chargement,
    child: Scaffold(
      appBar: AppBar(title: const Text('Connexion')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Retrouver le forum',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            const Text(
              'Connectez-vous avec votre compte existant pour publier un message.',
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _email,
              enabled: !_chargement,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'E-mail'),
              validator: (v) => v == null || !v.trim().contains('@')
                  ? 'Saisissez votre e-mail.'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _password,
              enabled: !_chargement,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _connecter(),
              decoration: const InputDecoration(labelText: 'Mot de passe'),
              validator: (v) => v == null || v.isEmpty
                  ? 'Saisissez votre mot de passe.'
                  : null,
            ),
            if (_erreur != null) ...[
              const SizedBox(height: 16),
              Text(
                _erreur!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _chargement ? null : _connecter,
              child: Text(_chargement ? 'Connexion…' : 'Se connecter'),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _chargement ? null : _inscrire,
              child: const Text('Créer un compte'),
            ),
          ],
        ),
      ),
    ),
  );
}

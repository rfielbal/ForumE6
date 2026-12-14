// Valide le titre et le contenu avant de publier une discussion sur le forum.

import 'package:flutter/material.dart';
import '../api.dart';
import '../forum_controller.dart';
import '../widgets.dart';
import 'connexion_page.dart';

class RedactionPage extends StatefulWidget {
  const RedactionPage({super.key, required this.controller});
  final ForumController controller;
  @override
  State<RedactionPage> createState() => _RedactionPageState();
}

class _RedactionPageState extends State<RedactionPage> {
  final _form = GlobalKey<FormState>();
  final _titre = TextEditingController();
  final _contenu = TextEditingController();
  bool _sortieAutorisee = false;
  bool _envoi = false;
  bool get _modifie => _titre.text.isNotEmpty || _contenu.text.isNotEmpty;

  @override
  void dispose() {
    _titre.dispose();
    _contenu.dispose();
    super.dispose();
  }

  Future<void> _quitter() async {
    if (_envoi) return;
    if (_modifie &&
        !await confirmer(
          context,
          'Abandonner la saisie ?',
          'Le texte non enregistré sera perdu.',
          action: 'Abandonner',
        )) {
      return;
    }
    if (!mounted) return;
    setState(() => _sortieAutorisee = true);
    // Attendre que PopScope reçoive la nouvelle valeur avant de fermer la route.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  Future<void> _enregistrer() async {
    if (_envoi || !_form.currentState!.validate()) return;
    setState(() => _envoi = true);
    try {
      if (!await demanderConnexion(context, widget.controller)) return;
      await widget.controller.publierSurApi(_titre.text, _contenu.text);
      if (!mounted) return;
      setState(() => _sortieAutorisee = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Ce true est le résultat de la route, attendu par la page qui a ouvert le formulaire.
        if (mounted) Navigator.pop(context, true);
      });
    } on ApiException catch (e) {
      if (mounted) informer(context, e.message);
    } on StateError catch (e) {
      if (mounted) informer(context, e.message);
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _sortieAutorisee,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) _quitter();
    },
    child: Scaffold(
      appBar: AppBar(title: const Text('Nouveau message')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _titre,
              enabled: !_envoi,
              maxLength: 160,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Titre du message'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Ajoutez un titre.' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _contenu,
              enabled: !_envoi,
              minLines: 7,
              maxLines: 14,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Votre message',
                alignLabelWithHint: true,
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Écrivez un message.' : null,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _envoi ? null : _enregistrer,
              child: Text(_envoi ? 'Envoi…' : 'Publier le message'),
            ),
          ],
        ),
      ),
    ),
  );
}

// Conserve le fil et la session en mémoire et prévient les écrans de leurs changements.

import 'package:flutter/foundation.dart';
import 'api.dart';
import 'models.dart';

class ForumController extends ChangeNotifier {
  ForumController({ApiService? api}) : _api = api ?? ApiService();

  final ApiService _api;
  List<Message> _messages = [];
  Session? _session;
  bool chargement = false;
  String? erreur;
  bool _ferme = false;

  // La session n’existe qu’après réception du jeton et du profil.
  Utilisateur? get utilisateur => _session?.utilisateur;
  bool get peutEcrire => _session != null;

  // Renvoie les discussions principales, de la plus récente à la plus ancienne.
  // Le filtre « Mes messages » compare l’identifiant de l’auteur à celui du compte connecté.
  List<Message> discussions({bool seulementLesMiens = false}) {
    final liste = _messages
        .where(
          (m) =>
              m.parentId == null &&
              (!seulementLesMiens || m.auteur.id == utilisateur?.id),
        )
        .toList();
    liste.sort(
      (a, b) => (b.date ?? DateTime(1970)).compareTo(a.date ?? DateTime(1970)),
    );
    return liste;
  }

  // Renvoie les réponses directes du message, dans l’ordre chronologique, depuis la liste en
  // mémoire.
  List<Message> reponses(Message parent) =>
      _messages.where((m) => m.parentId == parent.id).toList()..sort(
        (a, b) =>
            (a.date ?? DateTime(1970)).compareTo(b.date ?? DateTime(1970)),
      );

  // L’accueil utilise chargement pour la roue et erreur pour le bouton « Réessayer ».
  Future<void> chargerMessages() async {
    if (chargement) return;
    chargement = true;
    erreur = null;
    notifyListeners();
    try {
      // La nouvelle liste remplace l’ancienne une fois toutes les pages reçues.
      _messages = await _api.lireMessages();
    } on ApiException catch (e) {
      erreur = e.message;
    } catch (_) {
      erreur = 'Impossible de lire les messages du forum.';
    } finally {
      chargement = false;
      if (!_ferme) notifyListeners();
    }
  }

  Future<void> inscrireApi(
    String prenom,
    String nom,
    String email,
    String password,
  ) => _api.inscrire(prenom, nom, email, password);

  // Le service renvoie une Session. Le contrôleur la conserve et signale le changement aux
  // écrans.
  Future<void> connecterApi(String email, String password) async {
    final session = await _api.connecter(email, password);
    if (_ferme) return;
    _session = session;
    notifyListeners();
  }

  Future<void> modifierProfilApi(
    String prenom,
    String nom,
    String email,
  ) async {
    final session = _session;
    if (session == null) {
      throw StateError('Connectez-vous pour modifier votre profil.');
    }
    try {
      final compte = await _api.modifierProfil(prenom, nom, email, session);
      if (_ferme) return;
      // Un changement d’e-mail nécessite une connexion avec le nouvel identifiant.
      if (compte.email != session.utilisateur.email) {
        _session = null;
      } else {
        _session = Session(token: session.token, utilisateur: compte);
      }
      notifyListeners();
    } on ApiException catch (e) {
      if (e.statusCode == 401 && !_ferme) {
        _session = null;
        notifyListeners();
      }
      rethrow;
    }
  }

  Future<void> publierSurApi(String titre, String contenu) async {
    final session = _session;
    if (session == null) {
      throw StateError('Connectez-vous pour publier.');
    }
    try {
      final message = await _api.publier(titre, contenu, session);
      if (_ferme) return;
      // Le fil affiche le message renvoyé par le POST réussi, sans relire toute la collection.
      _messages.add(message);
      erreur = null;
      notifyListeners();
    } on ApiException catch (e) {
      if (e.statusCode == 401 && !_ferme) {
        _session = null;
        notifyListeners();
      }
      rethrow;
    }
  }

  // Se déconnecter efface le compte et le jeton, tout en conservant le fil public.
  void deconnecter() {
    _session = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _ferme = true;
    _api.close();
    super.dispose();
  }
}

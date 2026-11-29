// Gère les messages et les sessions en mémoire, applique les règles de la démo et prévient les
// écrans des changements.

import 'package:flutter/foundation.dart';
import 'api.dart';
import 'donnees_demo.dart';
import 'models.dart';

// Les pages partagent ce contrôleur. Une notification leur permet de relire les messages et la
// session.
class ForumController extends ChangeNotifier {
  ForumController({ApiService? api}) : _api = api ?? ApiService() {
    utilisateurs = creerUtilisateursDemo();
    _messagesDemo = creerMessagesDemo(utilisateurs);
  }

  final ApiService _api;
  List<Message> _messagesApi = [];
  late final List<Message> _messagesDemo;
  late final List<Utilisateur> utilisateurs;
  Utilisateur? _sessionDemo;
  // La session API (compte et token) est perdue à l’arrêt de l’application.
  Session? _sessionApi;
  bool demonstration = false;
  bool chargement = false;
  String? erreur;
  bool _ferme = false;
  int _numero = 100;

  // Le mode détermine le compte affiché. Une valeur nulle correspond à un visiteur.
  Utilisateur? get utilisateur =>
      demonstration ? _sessionDemo : _sessionApi?.utilisateur;
  bool get estAdmin => demonstration && utilisateur?.admin == true;
  bool get peutEcrire => utilisateur != null && !utilisateur!.suspendu;
  List<Message> get messages =>
      List.unmodifiable(demonstration ? _messagesDemo : _messagesApi);

  // Renvoie les discussions principales, de la plus récente à la plus ancienne.
  // Le filtre « Mes messages » compare l’identifiant de l’auteur à celui du compte connecté.
  List<Message> discussions({bool seulementLesMiens = false}) {
    final liste = messages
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
      messages.where((m) => m.parentId == parent.id).toList()..sort(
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
      _messagesApi = await _api.lireMessages();
    } on ApiException catch (e) {
      erreur = e.message;
    } catch (_) {
      erreur = 'Impossible de lire les messages du forum.';
    } finally {
      chargement = false;
      if (!_ferme) notifyListeners();
    }
  }

  void choisirMode(bool demo) {
    demonstration = demo;
    notifyListeners();
  }

  void connecter(Utilisateur compte) {
    if (!demonstration || !utilisateurs.contains(compte)) {
      throw StateError('Choisissez un compte de démonstration.');
    }
    _sessionDemo = compte;
    notifyListeners();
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
    _sessionApi = session;
    notifyListeners();
  }

  Future<void> modifierProfilApi(
    String prenom,
    String nom,
    String email,
  ) async {
    final session = _sessionApi;
    if (demonstration || session == null) {
      throw StateError('Connectez-vous pour modifier votre profil.');
    }
    try {
      final compte = await _api.modifierProfil(prenom, nom, email, session);
      if (_ferme) return;
      // Un changement d’e-mail nécessite une connexion avec le nouvel identifiant.
      if (compte.email != session.utilisateur.email) {
        _sessionApi = null;
      } else {
        _sessionApi = Session(token: session.token, utilisateur: compte);
      }
      notifyListeners();
    } on ApiException catch (e) {
      if (e.statusCode == 401 && !_ferme) {
        _sessionApi = null;
        notifyListeners();
      }
      rethrow;
    }
  }

  Future<void> publierSurApi(String titre, String contenu) async {
    final session = _sessionApi;
    if (demonstration || session == null) {
      throw StateError('Connectez-vous pour publier.');
    }
    try {
      final message = await _api.publier(titre, contenu, session);
      if (_ferme) return;
      // Le fil affiche le message renvoyé par le POST réussi, sans relire toute la collection.
      _messagesApi.add(message);
      erreur = null;
      notifyListeners();
    } on ApiException catch (e) {
      if (e.statusCode == 401 && !_ferme) {
        _sessionApi = null;
        notifyListeners();
      }
      rethrow;
    }
  }

  // Efface les deux sessions en mémoire. Les discussions chargées restent consultables.
  void deconnecter() {
    _sessionApi = null;
    _sessionDemo = null;
    notifyListeners();
  }

  // En démo, l’auteur peut modifier son message. L’administrateur peut aussi supprimer ceux des
  // autres.
  bool peutModifier(Message message) =>
      peutEcrire &&
      _messagesDemo.contains(message) &&
      message.auteur.id == utilisateur!.id;
  bool peutSupprimer(Message message) =>
      peutEcrire &&
      _messagesDemo.contains(message) &&
      (estAdmin || message.auteur.id == utilisateur!.id);

  // Crée un message de démo en mémoire et le renvoie. Le paramètre parent en fait une réponse.
  Message publier(String titre, String contenu, {Message? parent}) {
    _verifierEcriture();
    if (titre.trim().isEmpty || contenu.trim().isEmpty) {
      throw StateError('Complétez le titre et le message.');
    }
    if (parent != null && !_messagesDemo.contains(parent)) {
      throw StateError('Cette discussion n’existe plus.');
    }
    final message = Message(
      id: 'demo-${_numero++}',
      titre: titre.trim(),
      contenu: contenu.trim(),
      auteur: utilisateur!,
      date: DateTime.now(),
      parentId: parent?.id,
    );
    _messagesDemo.add(message);
    notifyListeners();
    return message;
  }

  void modifier(Message message, String titre, String contenu) {
    if (!peutModifier(message)) {
      throw StateError('Vous ne pouvez pas modifier ce message.');
    }
    if (titre.trim().isEmpty || contenu.trim().isEmpty) {
      throw StateError('Complétez les champs.');
    }
    message.titre = titre.trim();
    message.contenu = contenu.trim();
    notifyListeners();
  }

  void supprimer(Message message) {
    if (!peutSupprimer(message)) throw StateError('Suppression non autorisée.');
    // Chaque passage ajoute les descendants des messages déjà sélectionnés.
    final ids = <String>{message.id};
    bool ajout;
    do {
      ajout = false;
      for (final m in _messagesDemo) {
        if (ids.contains(m.parentId) && ids.add(m.id)) ajout = true;
      }
    } while (ajout);
    _messagesDemo.removeWhere((m) => ids.contains(m.id));
    notifyListeners();
  }

  // Crée ou modifie un compte de démo. Une inscription sélectionne aussitôt ce compte.
  Utilisateur enregistrerCompte(
    String prenom,
    String nom,
    String email, {
    Utilisateur? compte,
    bool inscription = false,
  }) {
    if (!demonstration) {
      throw StateError('Cette action appartient à la démo locale.');
    }
    if (inscription && compte != null) {
      throw StateError('Inscription invalide.');
    }
    if (!inscription) {
      _verifierEcriture();
      if (!estAdmin && compte != utilisateur) {
        throw StateError('Action non autorisée.');
      }
    }
    final adresse = email.trim().toLowerCase();
    if (prenom.trim().isEmpty || nom.trim().isEmpty || !adresse.contains('@')) {
      throw StateError('Complétez les informations du compte.');
    }
    if (utilisateurs.any(
      (u) => u != compte && u.email.toLowerCase() == adresse,
    )) {
      throw StateError('Cette adresse est déjà utilisée dans la démo.');
    }
    final resultat =
        compte ??
        Utilisateur(id: 'demo-user-${_numero++}', prenom: '', nom: '');
    resultat.prenom = prenom.trim();
    resultat.nom = nom.trim();
    resultat.email = adresse;
    if (compte == null) utilisateurs.add(resultat);
    if (inscription) _sessionDemo = resultat;
    notifyListeners();
    return resultat;
  }

  void suspendre(Utilisateur compte) {
    _verifierAdministration(compte);
    compte.suspendu = !compte.suspendu;
    notifyListeners();
  }

  void supprimerCompte(Utilisateur compte) {
    _verifierAdministration(compte);
    utilisateurs.remove(compte);
    // Les cartes gardent ce même objet comme auteur et afficheront « Compte supprimé ».
    compte.prenom = 'Compte';
    compte.nom = 'supprimé';
    compte.email = '';
    notifyListeners();
  }

  void _verifierEcriture() {
    if (!demonstration || !peutEcrire) {
      throw StateError('Connectez-vous avec un compte de démo actif.');
    }
  }

  void _verifierAdministration(Utilisateur compte) {
    _verifierEcriture();
    if (!estAdmin || compte == utilisateur || !utilisateurs.contains(compte)) {
      throw StateError('Cette action n’est pas autorisée sur ce compte.');
    }
  }

  @override
  void dispose() {
    _ferme = true;
    _api.close();
    super.dispose();
  }
}

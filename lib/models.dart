// Définit les classes Utilisateur, Message et Session utilisées par le contrôleur et les
// écrans.

class Utilisateur {
  Utilisateur({
    required this.id,
    required this.prenom,
    required this.nom,
    this.email = '',
    this.admin = false,
    this.suspendu = false,
  });

  final String id;
  String prenom;
  String nom;
  String email;
  final bool admin;
  bool suspendu;

  String get nomComplet => '$prenom $nom'.trim();
  // L’avatar utilise la première lettre de chaque partie non vide du nom.
  String get initiales => [
    prenom,
    nom,
  ].where((s) => s.isNotEmpty).map((s) => s[0]).join().toUpperCase();

  // Construit le compte à partir du JSON. Les champs admin et suspendu gardent ici leur valeur
  // par défaut.
  factory Utilisateur.fromJson(Map<String, dynamic> json) => Utilisateur(
    id: json['@id']?.toString() ?? '',
    email: json['email']?.toString() ?? '',
    prenom: json['prenom']?.toString() ?? '',
    nom: json['nom']?.toString() ?? 'Auteur inconnu',
  );
}

class Message {
  Message({
    required this.id,
    required this.titre,
    required this.contenu,
    required this.auteur,
    required this.date,
    this.parentId,
  });

  final String id;
  String titre;
  String contenu;
  final Utilisateur auteur;
  final DateTime? date;
  // Une discussion a un parent nul. Une réponse référence le message auquel elle se rattache.
  final String? parentId;

  // Convertit une entrée JSON du fil en Message avec son auteur, sa date locale et son parent
  // éventuel.
  factory Message.fromJson(Map<String, dynamic> json) {
    final parent = json['parent'];
    final user = json['user'];
    return Message(
      id: json['@id']?.toString() ?? '/forum/api/messages/${json['id']}',
      titre: json['titre']?.toString() ?? 'Sans titre',
      contenu: json['contenu']?.toString() ?? '',
      auteur: Utilisateur.fromJson(user is Map<String, dynamic> ? user : {}),
      date: DateTime.tryParse(json['datePoste']?.toString() ?? '')?.toLocal(),
      // L'API peut fournir le parent sous forme d'objet ou d'adresse (IRI).
      parentId: parent is Map ? parent['@id']?.toString() : parent as String?,
    );
  }
}

// Associe le token utilisé pour les requêtes authentifiées au compte affiché dans le profil.
class Session {
  const Session({required this.token, required this.utilisateur});
  final String token;
  final Utilisateur utilisateur;
}

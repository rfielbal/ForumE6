# Forum — Documentation technique

**BTS SIO · Option SLAM · Épreuve E6 · Situation 2**

**Projet en équipe · Gestion des comptes utilisateurs · 14 décembre 2026**

Forum est une application mobile qui permet de lire des discussions et de publier des messages. Ma contribution couvre l’inscription, la connexion, la consultation et la modification de son propre profil, puis la déconnexion. Elle correspond aux points **2, 3, 7 et 8** du cahier des charges.

| Accès | Adresse |
| --- | --- |
| Application Flutter | [ForumE6 · gestion-utilisateurs](https://github.com/rfielbal/ForumE6/tree/gestion-utilisateurs) |
| API Symfony | [ForumAPIE6 · gestion-utilisateurs](https://github.com/rfielbal/ForumAPIE6/tree/gestion-utilisateurs) |
| API hébergée et catalogue interactif | [https://4719.s3.nuage-peda.fr/forum/api](https://4719.s3.nuage-peda.fr/forum/api) |
| Essai du profil | [Installation et compte de présentation](#8-installation-et-exécution) |

Les évolutions présentées se trouvent sur la branche `gestion-utilisateurs` de chaque dépôt. La 4719 utilise cette branche de l’API depuis le 14 décembre 2026. Flutter appelle les routes sous le préfixe `/forum/api`.

## Sommaire

- [1. Périmètre fonctionnel](#1-périmètre-fonctionnel)
- [2. Connexion, token et droits](#2-connexion-token-et-droits)
- [3. Organisation du code](#3-organisation-du-code)
- [4. Modèles et relations entre les données](#4-modèles-et-relations-entre-les-données)
- [5. Échanges avec l’API](#5-échanges-avec-lapi)
- [6. Fonctionnement des principaux parcours](#6-fonctionnement-des-principaux-parcours)
- [7. Validation des saisies et gestion des erreurs](#7-validation-des-saisies-et-gestion-des-erreurs)
- [8. Installation et exécution](#8-installation-et-exécution)
- [9. Vérifications et limites](#9-vérifications-et-limites)
- [10. Travaux restants](#10-travaux-restants)

## 1. Périmètre fonctionnel

Deux modes sont disponibles dans l’application.

- **Messages API** utilise les données du vrai serveur.
- **Démo locale** permet d’essayer les fonctions restantes avec des comptes et messages fictifs. Ces essais disparaissent au redémarrage.

> **Lecture des statuts :** « API » indique un appel au serveur implémenté dans le code. « Local » désigne une opération effectuée dans l’application. « Démonstration » désigne une fonction utilisant des données fictives. Les validations réalisées et leurs limites sont détaillées en section 9.

| Point du cahier des charges | Fonction | État actuel |
| --- | --- | --- |
| 1 | Lire les messages | **API** — Messages et réponses affichés, pagination prise en charge. |
| 2 | Se connecter | **API** — Relié au serveur avec e-mail et mot de passe. |
| 3 | Se déconnecter | **Local** — Efface la session et le token en mémoire. |
| 4 | Poster un message | **API** — Relié au serveur. Le message apparaît après confirmation du serveur. |
| 5 | Supprimer un message | **Démonstration** — Fonction locale uniquement. |
| 6 | Modifier un message | **Démonstration** — Fonction locale uniquement. |
| 7 | Voir et modifier son profil | **API** — Relié au serveur pour le prénom, le nom et l’e-mail. |
| 8 | S’inscrire | **API** — Relié au serveur avec prénom, nom, e-mail et mot de passe. |
| 9 | Administrer la liste des utilisateurs | **Démonstration** — Écran de gestion local uniquement. |
| 10 | Suspendre un utilisateur | **Démonstration** — Fonction locale uniquement. |
| 11 | Ajouter, modifier et supprimer des utilisateurs | **Démonstration** — Administration locale uniquement. |
| — | Répondre à un message | **Démonstration** — Publication locale uniquement. |
| — | Ajouter des réactions | **Non réalisé.** |
| — | Conserver les données hors connexion | **Non réalisé** — Aucun stockage persistant des messages ou de la session. |

L’inscription réelle crée un compte, puis ramène à la connexion avec l’e-mail prérempli. Elle ne connecte pas automatiquement l’utilisateur.

La modification du profil est accessible depuis **Profil → Mes informations**. Elle envoie uniquement les champs modifiés avec `PATCH /forum/api/users/{id}`. Après confirmation du serveur, les informations sont mises à jour. Si l’e-mail change, l’application demande une reconnexion avec la nouvelle adresse.

## 2. Connexion, token et droits

Le fonctionnement actuel est le suivant :

1. Le formulaire envoie l’e-mail et le mot de passe à l’API.
2. Le service attend une réponse HTTP `200`, un jeton JWT non vide et l’identifiant numérique `data.id`.
3. Elle charge directement le profil par `GET /forum/api/users/{id}`, puis conserve le jeton et l’utilisateur dans une `Session`.
4. L’accueil utilise des conditions simples : `utilisateur == null` pour un visiteur, `utilisateur != null` pour un utilisateur connecté.
5. Le token est envoyé avec les requêtes authentifiées dans l’en-tête `Authorization: Bearer …`.

Le token reste **uniquement en mémoire**. Le mot de passe n’est pas enregistré. Une fermeture complète de l’application nécessite une nouvelle connexion. Lors de la déconnexion, l’application oublie le token. Elle ne le révoque pas sur le serveur. Un refus `401` pendant la publication ou la modification du profil efface la session réelle.

Symfony renvoie aussi `data.roles`. Le client mobile utilise `data.id` pour charger le compte. Le contrôle `estAdmin` reste limité à la démonstration locale.

Les conditions d’affichage restent dans les pages, et les règles communes dans le contrôleur. Il n’est pas nécessaire de répéter la vérification du token sur chaque écran. Les autorisations effectives doivent également être contrôlées par l’API.

Référence utilisée pour l’authentification : [EducLecomte/flutter_api_connect](https://github.com/EducLecomte/flutter_api_connect), pour le principe formulaire → requête POST → récupération du token.

## 3. Organisation du code

Tous les fichiers ci-dessous se trouvent dans le dossier du projet Flutter.

| Fichier | Rôle |
| --- | --- |
| `lib/main.dart` | Démarrage de l’application. |
| `lib/api.dart` | Requêtes HTTP, lecture du JSON et erreurs réseau. |
| `lib/models.dart` | Objets `Message`, `Utilisateur` et `Session`. |
| `lib/forum_controller.dart` | Session, messages, règles et mise à jour des écrans. |
| `lib/pages/` | Écrans : accueil, connexion, compte, rédaction, discussion, profil et gestion. |
| `lib/widgets.dart` | Éléments réutilisés : cartes, avatars, messages et confirmations. |
| `lib/theme.dart` | Couleurs et styles de l’application. |
| `lib/donnees_demo.dart` | Comptes et messages fictifs. |

### Ressource utilisateur dans Symfony

| Fichier de la branche API | Rôle |
| --- | --- |
| `src/Entity/User.php` | Définit les données, la validation, les champs autorisés et le droit de modifier son profil. |
| `src/State/UserStateProcessor.php` | Hache le mot de passe à la création avant l’enregistrement par Doctrine. |
| `src/EventListener/AuthenticationSuccessListener.php` | Ajoute les données du membre, dont `data.id`, à la réponse de connexion. |
| `src/Entity/Message.php` | Associe un message à un auteur obligatoire et, pour une réponse, au message parent. |
| `migrations/` | Crée les tables et leurs contraintes, dont l’unicité de l’e-mail et le parent facultatif. |

### Sérialisation des données du compte

Dans [User.php](https://github.com/rfielbal/ForumAPIE6/blob/gestion-utilisateurs/src/Entity/User.php), les attributs `#[Groups]` associent chaque propriété à un ou plusieurs groupes. Chaque opération choisit les groupes à utiliser pour recevoir et renvoyer les données.

| Opération | Du JSON vers l’objet User · désérialisation | De l’objet User vers le JSON-LD · sérialisation |
| --- | --- | --- |
| Inscription par POST | `user:write` accepte `prenom`, `nom`, `email` et `password`. | `user:item` renvoie `id`, `prenom`, `nom` et `email`. |
| Lecture du profil par GET | Aucun corps de requête. | `user:item` renvoie les quatre données du profil. |
| Modification par PATCH | `user:profile` accepte uniquement `prenom`, `nom` et `email`. | `user:item` renvoie le profil à jour. |

Le groupe de lecture existait déjà pour le GET. Je l’ai réutilisé pour le POST et le PATCH afin que le mot de passe haché reste hors de ces réponses. Le JSON-LD contient aussi des métadonnées, dont `@id`, l’adresse de la ressource.

Pour le PATCH, `security` vérifie que le demandeur est le titulaire ou un administrateur. Le groupe sélectionné par `denormalizationContext` détermine ensuite les propriétés modifiables. Après enregistrement par Doctrine, `normalizationContext` détermine les données du profil que Flutter reçoit.

### Mise à jour des écrans

Les formulaires sont réutilisés. `setState` gère les petits changements d’un écran, par exemple le bouton en cours d’envoi. `ForumController` hérite de `ChangeNotifier` : lorsqu’il appelle `notifyListeners()`, les écrans abonnés avec `ListenableBuilder` se reconstruisent. La bibliothèque `http` réalise les appels réseau.

L’application utilise une séparation simple : **pages → contrôleur → service API → serveur**. Les modèles représentent les données échangées. Il n’y a pas de framework de gestion d’état supplémentaire.

Au démarrage, la méthode `initState()` de l’état de `ForumApp` initialise le contrôleur partagé et appelle `chargerMessages()`. Ce contrôleur est passé aux pages par leur constructeur. Les pages s’ouvrent avec `Navigator.push` et se ferment avec `Navigator.pop`, parfois en renvoyant un résultat au précédent écran.

Les appels réseau utilisent `Future` et `async` / `await` : le code attend la réponse sans bloquer l’interface. Les contrôleurs de champs et le client HTTP sont libérés avec `dispose()` / `close()`.

### Principales méthodes

| Fonctionnement | Fichier et méthode |
| --- | --- |
| Charger et actualiser le fil | `forum_controller.dart` → `chargerMessages()` → `api.dart` → `lireMessages()` |
| Gérer la pagination | `api.dart` → `_lireCollection()` |
| Se connecter | `connexion_page.dart` → `_connecter()` → contrôleur → `connecterApi()` → API → `connecter()` |
| S’inscrire | `compte_page.dart` → `_enregistrer()` → contrôleur → `inscrireApi()` → API → `inscrire()` |
| Publier un message | `redaction_page.dart` → `_enregistrer()` → contrôleur → `publierSurApi()` → API → `publier()` |
| Modifier son profil | `compte_page.dart` → `_enregistrer()` → contrôleur → `modifierProfilApi()` → API → `modifierProfil()` |
| Se déconnecter | `forum_controller.dart` → `deconnecter()` |
| Vérifier une réponse HTTP | `api.dart` → `_lireReponse()` |

Les noms commençant par `_` désignent des éléments privés à leur bibliothèque Dart. Les références de ce tableau sont recherchables directement dans l’éditeur.

## 4. Modèles et relations entre les données

![MCD de Forum. La gestion des comptes apparaît en rouge, les messages et leurs associations en noir.](MCDForum.png)

**Mon périmètre en rouge** correspond à l’entité `Utilisateur` (`User` dans Symfony). L’e-mail est unique. L’attribut `motDePasse` désigne le mot de passe haché. Les rôles appartiennent au compte. La suspension de la démo ne correspond à aucun champ de cette base.

Un utilisateur peut écrire de zéro à plusieurs messages. Chaque message a exactement un auteur. Un sujet n’a pas de parent et une réponse en a un seul. Chaque message peut recevoir plusieurs réponses. La session et son jeton existent en mémoire dans Flutter.

### Objets Dart

Les trois classes se trouvent dans `lib/models.dart`.

| Classe | Principaux attributs | Utilisation |
| --- | --- | --- |
| `Utilisateur` | `id`, `prenom`, `nom`, `email`, `admin`, `suspendu` | Auteur d’un message ou compte connecté. `admin` et `suspendu` servent actuellement aux comptes de démo. Ils ne sont pas récupérés depuis l’API. |
| `Message` | `id`, `titre`, `contenu`, `auteur`, `date`, `parentId` | Discussion ou réponse. `auteur` contient un `Utilisateur`. |
| `Session` | `token`, `utilisateur` | Associe le token au compte réel connecté, uniquement en mémoire. |

Dans Flutter, `parentId == null` identifie un sujet. `discussions()` sélectionne les messages principaux, tandis que `reponses(parent)` sélectionne les réponses directes.

Les identifiants utilisés par Flutter sont des chaînes de caractères contenant les adresses de ressources JSON-LD, par exemple `/forum/api/users/42`. Cette adresse, appelée **IRI**, sert notamment à désigner l’auteur lors de la publication. Ce n’est pas simplement le nombre `42`.

Les méthodes `fromJson()` convertissent les réponses de l’API en objets Dart. `Message.fromJson()` lit notamment l’auteur imbriqué, convertit la date en heure locale et accepte un parent fourni comme objet ou comme IRI.

## 5. Échanges avec l’API

**Origine :** `https://4719.s3.nuage-peda.fr`. Les chemins ci-dessous incluent le préfixe `/forum`.

| Action du client | Méthode et chemin | Données envoyées | Succès attendu |
| --- | --- | --- | --- |
| Lire les messages | `GET /forum/api/messages` | Aucune donnée dans le corps. Page suivante indiquée par l’API. | `200` |
| Se connecter | `POST /forum/api/authentication_token` | `email`, `password` en JSON. | `200` avec `token` et `data.id` |
| Charger le profil | `GET /forum/api/users/{id}` | Identifiant dans l’URL, jeton dans l’en-tête. | `200` |
| S’inscrire | `POST /forum/api/users` | `prenom`, `nom`, `email`, `password`. | `201` |
| Publier | `POST /forum/api/messages` | `titre`, `contenu`, `datePoste`, `user`. Jeton dans l’en-tête. | `201` |
| Modifier son profil | `PATCH /forum/api/users/{id}` | Seulement les champs modifiés parmi `prenom`, `nom`, `email`. Jeton dans l’en-tête. | `200` |

La déconnexion efface la session en mémoire sans requête HTTP.

### Formats utilisés

- Authentification : `Content-Type: application/json`.
- Création de compte et de message : `Content-Type: application/ld+json`.
- Modification partielle du profil : `Content-Type: application/merge-patch+json`.
- Appels authentifiés : `Authorization: Bearer <token>`.

`jsonEncode()` transforme les données Dart en corps JSON. `_lireReponse()` vérifie le statut attendu, décode les octets en UTF-8 puis appelle `jsonDecode()`.

**Exemple de requête :** si seul le prénom change, le corps du `PATCH` est :

```json
{
  "prenom": "Alex"
}
```

Le code utilise l’IRI du compte de la session pour choisir la ressource à modifier. Il n’envoie ni mot de passe ni rôle dans cette requête. Si aucun champ n’a changé, il n’envoie pas de requête.

### Pagination

Une réponse de collection contient une liste `member` et éventuellement un lien `view.next`. `_lireCollection()` suit ces liens jusqu’à la dernière page. Elle accepte aussi les anciennes clés `hydra:member` et `hydra:view`. La boucle mémorise les pages déjà lues et refuse un lien vers une autre origine.

Cette pagination concerne le fil des messages. La connexion réussie demande toujours deux requêtes, quel que soit le nombre de membres.

## 6. Fonctionnement des principaux parcours

### Inscription

Depuis **Se connecter → Créer un compte**, `ComptePage` transmet les quatre champs à `inscrireApi()`. Après le POST et la confirmation HTTP `201`, l’application revient à la connexion avec l’e-mail prérempli. Le visiteur saisit son mot de passe pour ouvrir une session.

### Connexion puis affichage de l’accueil

1. `_ConnexionApiState._connecter()` valide les champs et désactive le bouton pendant l’appel.
2. `ForumController.connecterApi()` appelle `ApiService.connecter()`.
3. Le service envoie les identifiants, attend HTTP `200`, puis vérifie que le token n’est pas vide.
4. Il extrait `data.id`, charge le profil avec le jeton et renvoie une `Session`. Sans identifiant, la connexion s’arrête avec un message d’erreur.
5. Le contrôleur affecte `_sessionApi` et appelle `notifyListeners()`.
6. Le formulaire se ferme. L’accueil et le profil utilisent le compte connecté.

Un token non vide n’est pas une preuve de validité permanente : le serveur peut ensuite le refuser. Le client ne décode pas actuellement les rôles ni la date d’expiration du JWT.

### Publication d’un message

1. Le bouton **+ Message** appelle `demanderConnexion()` si nécessaire, puis ouvre `RedactionPage`.
2. `_enregistrer()` valide le titre et le contenu, puis appelle `publierSurApi()` en mode réel.
3. Le contrôleur fournit la session à `ApiService.publier()`.
4. Le service transmet le titre, le contenu, la date UTC et l’IRI de l’auteur, avec le token.
5. Après HTTP `201`, le contrôleur ajoute le message renvoyé à `_messagesApi` et actualise les écrans.

Le message est ajouté au fil uniquement après confirmation du serveur. Le bouton reste désactivé pendant l’envoi et le texte saisi est conservé si l’appel échoue.

### Modification du profil

1. **Profil → Mes informations** ouvre `ComptePage` avec les champs préremplis.
2. Le formulaire appelle `modifierProfilApi()`, qui utilise uniquement la session réelle courante.
3. `ApiService.modifierProfil()` compare les valeurs et envoie les changements par `PATCH`.
4. Après HTTP `200`, les informations renvoyées remplacent celles de la session.
5. Si l’e-mail a changé, le contrôleur efface la session et l’interface demande de se reconnecter avec la nouvelle adresse.

Ce parcours réutilise le formulaire d’inscription et de comptes de démo. Le champ mot de passe est affiché uniquement pour une inscription réelle, pas pour modifier le profil.

## 7. Validation des saisies et gestion des erreurs

Les formulaires utilisent `Form`, une clé de formulaire et les fonctions `validator` des champs. Les champs obligatoires sont contrôlés avant l’envoi. À l’inscription, la règle de mot de passe reprend celle documentée par l’API : au moins 12 caractères, avec majuscule, minuscule, chiffre et caractère spécial.

Ces contrôles servent au retour utilisateur. Ils ne remplacent pas les validations et autorisations du serveur.

| Situation | Réaction prévue dans le code |
| --- | --- |
| Champ obligatoire vide ou e-mail invalide dans le formulaire de compte | Message sous le champ. Aucun envoi. |
| Réponse HTTP `401` à la connexion | Affichage d’une erreur d’identifiants. |
| Réponse HTTP `401` à la publication ou à la modification du profil | Suppression de la session réelle et indication de reconnexion. |
| Réponse HTTP `403` | Message indiquant que l’action n’est pas autorisée. |
| Réponse HTTP `422` avec violations | Affichage des messages de validation renvoyés par l’API. |
| Autre réponse HTTP non attendue | Exception `ApiException` et message d’erreur pour l’écran. |
| Requête dépassant 20 secondes, erreur réseau ou JSON illisible | Message explicatif sans nouvelle tentative automatique. |

Pour une publication dont la réponse est perdue, le message peut avoir été reçu par le serveur. L’interface invite donc à vérifier le fil avant de republier.

Les erreurs des formulaires de compte et de connexion sont affichées dans l’écran. La rédaction utilise un message temporaire (`SnackBar`). Le chargement du fil possède un état d’erreur avec possibilité de réessayer.

## 8. Installation et exécution

**Prérequis :** Flutter installé et accessible dans le terminal, SDK Dart compatible avec `^3.12.2`, ainsi que macOS et Xcode pour l’exécution sur simulateur iOS. Une connexion Internet est nécessaire pour utiliser l’API.

Pour lancer la version présentée, démarrer un simulateur ou connecter un appareil puis exécuter les commandes suivantes. Le serveur est déjà hébergé sur la 4719.

```sh
git clone --branch gestion-utilisateurs https://github.com/rfielbal/ForumE6.git
cd ForumE6
flutter pub get
flutter devices
flutter run
```

La commande `flutter devices` permet de vérifier les appareils disponibles. Si `flutter` n’est pas reconnu, ajouter le dossier `bin` du SDK Flutter au `PATH`.

### Compte de connexion

Les identifiants de présentation figurent dans la fiche de situation n° 2 remise au jury. Ouvrir **Messages API → Se connecter** pour les utiliser.

Pour consulter le compte, ouvrir **Profil → Mes informations**. Pour essayer une modification, créer un compte distinct depuis **Se connecter → Créer un compte**. Après un changement d’e-mail, se reconnecter avec la nouvelle adresse. Le bouton **Se déconnecter** se trouve dans **Profil**.

### Commandes de vérification

```sh
flutter analyze
flutter test test/gestion_utilisateurs_test.dart
flutter test
```

## 9. Vérifications et limites

Le 14 décembre 2026, l’analyse statique n’a relevé aucune anomalie. **Les 19 tests Flutter ont réussi, dont les 8 tests unitaires consacrés aux comptes.**

| Fichier | Tests | Vérifications |
| --- | ---: | --- |
| `test/gestion_utilisateurs_test.dart` | 8 | Inscription, refus HTTP 401, identifiant absent, accès direct au profil, absence de modification, prénom modifié, changement d’e-mail, déconnexion. |
| `test/api_test.dart` | 4 | Lecture paginée, réponses, collection vide et erreurs de lecture. |
| `test/forum_controller_test.dart` | 4 | Séparation des modes, droits et règles des comptes fictifs. |
| `test/widget_test.dart` | 3 | Affichage du fil, publication et réponse locales, petit écran. |

Les tests unitaires des comptes utilisent `MockClient`. Par exemple, après modification du prénom, le test vérifie qu’un seul PATCH part, que le corps contient uniquement `prenom` et que le profil affiche la nouvelle valeur.

### Vérifications avec le client Flutter et des échanges HTTP réels

| Environnement | Opérations effectuées | Résultat observé |
| --- | --- | --- |
| API de la 4719 | Connexion avec le compte de présentation, lecture du profil et déconnexion locale. | Le POST et le GET renvoient `200`. L’adresse du profil correspond au compte fourni. |
| API Symfony de la branche sur une base MariaDB isolée | Inscription, connexion, modification du prénom et du nom, changement d’e-mail et reconnexion. | Création en `201`, modifications en `200`. Le membre retrouve les nouvelles valeurs et le même identifiant. |

Ces deux contrôles ont utilisé le service HTTP et le contrôleur Dart. Seules les adresses de l’API ont été adaptées pour la copie locale. Le 14 décembre, après le déploiement de la branche Symfony, j’ai contrôlé les schémas du POST et du PATCH dans Swagger. La connexion et la lecture du profil ont de nouveau renvoyé HTTP 200 sur la 4719. Les écritures ont été testées en local.

## 10. Travaux restants

**Vérification complémentaire sur la 4719.** Contrôler la création et la modification d’un compte d’essai distinct, puis relire les changements après reconnexion. Les essais d’écriture déjà réalisés utilisent la base locale.

**Suite du projet collectif.** L’envoi de réponses, la modification et la suppression de messages ainsi que l’administration des autres comptes restent limités à la démo. La suspension nécessiterait de définir son stockage dans l’API. Ces fonctions sont hors du périmètre individuel présenté.

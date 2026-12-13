import 'dart:convert';

import 'package:flutter_api/api.dart';
import 'package:flutter_api/forum_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const email = 'maya@example.test';
const motDePasse = 'ExempleForum!42';
const compte = {
  '@id': '/forum/api/users/2',
  'prenom': 'Maya',
  'nom': 'Laurent',
  'email': email,
};

void main() {
  test(
    'Inscription : le POST contient les quatre champs du formulaire',
    () async {
      var nombreAppels = 0;
      final client = MockClient((requete) async {
        nombreAppels++;
        expect(requete.method, 'POST');
        expect(requete.url.path, '/forum/api/users');
        expect(jsonDecode(requete.body), {
          'prenom': 'Maya',
          'nom': 'Laurent',
          'email': email,
          'password': motDePasse,
        });
        return http.Response(jsonEncode(compte), 201);
      });
      final api = ApiService(client: client);
      addTearDown(api.close);

      await api.inscrire(' Maya ', 'Laurent', email, motDePasse);
      expect(nombreAppels, 1);
    },
  );

  test(
    'Un refus HTTP 401 à la connexion laisse le visiteur déconnecté',
    () async {
      final client = MockClient((requete) async {
        expect(requete.url.path, '/forum/api/authentication_token');
        return http.Response('{}', 401);
      });
      final forum = ForumController(api: ApiService(client: client));
      addTearDown(forum.dispose);

      await expectLater(
        forum.connecterApi(email, 'incorrect'),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'code HTTP', 401),
        ),
      );
      expect(forum.utilisateur, isNull);
      expect(forum.peutEcrire, isFalse);
    },
  );

  test('Sans identifiant de compte, la connexion reste incomplète', () async {
    final client = MockClient((requete) async {
      expect(requete.method, 'POST');
      return http.Response('{"token":"jeton-test"}', 200);
    });
    final forum = ForumController(api: ApiService(client: client));
    addTearDown(forum.dispose);

    await expectLater(
      forum.connecterApi(email, motDePasse),
      throwsA(isA<ApiException>()),
    );
    expect(forum.utilisateur, isNull);
    expect(forum.peutEcrire, isFalse);
  });

  group('Compte connecté', () {
    late ForumController forum;
    late List<http.Request> appels;

    setUp(() {
      appels = [];
      final client = MockClient((requete) async {
        appels.add(requete);
        final chemin = requete.url.path;
        if (chemin == '/forum/api/authentication_token') {
          expect(requete.method, 'POST');
          expect(jsonDecode(requete.body), {
            'email': email,
            'password': motDePasse,
          });
          return http.Response('{"token":"jeton-test","data":{"id":2}}', 200);
        }

        expect(requete.headers['Authorization'], 'Bearer jeton-test');
        if (requete.method == 'PATCH') {
          expect(chemin, compte['@id']);
          final changements = jsonDecode(requete.body) as Map<String, dynamic>;
          return http.Response(jsonEncode({...compte, ...changements}), 200);
        }
        expect(requete.method, 'GET');
        expect(chemin, compte['@id']);
        return http.Response(jsonEncode(compte), 200);
      });
      forum = ForumController(api: ApiService(client: client));
      addTearDown(forum.dispose);
    });

    test(
      'La connexion charge directement le profil indiqué par data.id',
      () async {
        await forum.connecterApi(email, motDePasse);

        expect(appels.map((r) => r.url.path), [
          '/forum/api/authentication_token',
          '/forum/api/users/2',
        ]);
        expect(forum.utilisateur?.id, compte['@id']);
        expect(forum.utilisateur?.nomComplet, 'Maya Laurent');
        expect(forum.peutEcrire, isTrue);
      },
    );

    test('Un profil inchangé ne déclenche aucune requête', () async {
      await forum.connecterApi(email, motDePasse);
      appels.clear();

      await forum.modifierProfilApi('Maya', 'Laurent', email);

      expect(appels, isEmpty);
      expect(forum.utilisateur?.email, email);
    });

    test(
      'Le PATCH envoie uniquement le prénom et actualise le profil',
      () async {
        await forum.connecterApi(email, motDePasse);
        appels.clear();

        await forum.modifierProfilApi('Lina', 'Laurent', email);

        final requete = appels.single;
        expect(requete.method, 'PATCH');
        expect(requete.headers['Content-Type'], 'application/merge-patch+json');
        expect(jsonDecode(requete.body), {'prenom': 'Lina'});
        expect(forum.utilisateur?.nomComplet, 'Lina Laurent');
      },
    );

    test('Changer l’adresse e-mail ferme la session', () async {
      await forum.connecterApi(email, motDePasse);
      appels.clear();

      await forum.modifierProfilApi('Maya', 'Laurent', 'lina@example.test');

      expect(appels.single.method, 'PATCH');
      expect(jsonDecode(appels.single.body), {'email': 'lina@example.test'});
      expect(forum.utilisateur, isNull);
      expect(forum.peutEcrire, isFalse);
    });

    test('La déconnexion efface la session sans requête', () async {
      await forum.connecterApi(email, motDePasse);
      appels.clear();

      forum.deconnecter();

      expect(forum.utilisateur, isNull);
      expect(forum.peutEcrire, isFalse);
      expect(appels, isEmpty);
    });
  });
}

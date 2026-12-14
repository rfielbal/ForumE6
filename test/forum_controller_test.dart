import 'dart:convert';

import 'package:flutter_api/api.dart';
import 'package:flutter_api/forum_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'Le fil trie les discussions et rattache les réponses à leur parent',
    () async {
      final client = MockClient(
        (r) async => http.Response(
          jsonEncode({
            'member': [
              {'@id': 'a', 'datePoste': '2026-01-02'},
              {'@id': 'b', 'datePoste': '2026-02-01'},
              {'@id': 'c', 'parent': 'a', 'datePoste': '2026-01-05'},
              {'@id': 'd', 'parent': 'a', 'datePoste': '2026-01-03'},
            ],
          }),
          200,
        ),
      );
      final forum = ForumController(api: ApiService(client: client));
      addTearDown(forum.dispose);
      await forum.chargerMessages();
      final fil = forum.discussions();
      expect(fil.map((m) => m.id), ['b', 'a']);
      expect(forum.reponses(fil.last).map((m) => m.id), ['d', 'c']);
    },
  );

  test('Un visiteur ne peut pas publier', () async {
    final client = MockClient((r) async => fail('Aucun appel HTTP attendu'));
    final forum = ForumController(api: ApiService(client: client));
    addTearDown(forum.dispose);
    await expectLater(
      forum.publierSurApi('Titre', 'Contenu'),
      throwsStateError,
    );
    expect(forum.discussions(), isEmpty);
  });

  group('Publication après connexion', () {
    late ForumController forum;
    late int statut;

    setUp(() async {
      final client = MockClient((r) async {
        if (r.url.path.endsWith('/authentication_token')) {
          return http.Response('{"token":"jeton","data":{"id":7}}', 200);
        }
        if (r.url.path.endsWith('/users/7')) {
          return http.Response(
            '{"@id":"/forum/api/users/7","prenom":"Alex","nom":"Test"}',
            200,
          );
        }
        expect(r.url.path, '/forum/api/messages');
        expect(r.method, 'POST');
        expect(r.headers['Authorization'], 'Bearer jeton');
        final body = jsonDecode(r.body);
        expect(body['user'], '/forum/api/users/7');
        expect(body['titre'], 'Titre');
        return http.Response(
          jsonEncode({...body, '@id': '/forum/api/messages/5'}),
          statut,
        );
      });
      forum = ForumController(api: ApiService(client: client));
      await forum.connecterApi('membre@example.test', 'secret');
    });
    tearDown(() => forum.dispose());

    test('Un POST accepté ajoute la discussion dans Mes messages', () async {
      statut = 201;
      await forum.publierSurApi('Titre', 'Contenu');
      final message = forum.discussions(seulementLesMiens: true).single;
      expect(message.id, '/forum/api/messages/5');
      expect(message.auteur.id, forum.utilisateur!.id);
    });

    test('Un refus 401 ferme la session et ne crée aucun message', () async {
      statut = 401;
      await expectLater(
        forum.publierSurApi('Titre', 'Contenu'),
        throwsA(isA<ApiException>()),
      );
      expect(forum.utilisateur, isNull);
      expect(forum.discussions(), isEmpty);
    });
  });
}

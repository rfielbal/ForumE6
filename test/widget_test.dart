import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_api/api.dart';
import 'package:flutter_api/forum_controller.dart';
import 'package:flutter_api/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late ForumController c;

  setUp(() {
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
      if (r.method == 'POST') {
        return http.Response(r.body, 201);
      }
      return http.Response(
        jsonEncode({
          'member': [
            {
              '@id': '/forum/api/messages/1',
              'titre': 'Question',
              'contenu': 'Quel horaire ?',
            },
            {
              '@id': '/forum/api/messages/2',
              'parent': '/forum/api/messages/1',
              'contenu': 'Lundi matin',
            },
          ],
        }),
        200,
      );
    });
    c = ForumController(api: ApiService(client: client));
  });
  tearDown(() => c.dispose());

  testWidgets('Un visiteur ouvre une discussion et lit sa réponse', (t) async {
    await t.pumpWidget(ForumApp(controller: c));
    await t.pumpAndSettle();
    expect(find.text('Lundi matin'), findsNothing);
    await t.tap(find.text('Question'));
    await t.pumpAndSettle();
    expect(find.text('Lundi matin'), findsOneWidget);
  });

  testWidgets(
    'Le bouton Message demande la connexion puis ouvre la rédaction',
    (t) async {
      t.view.physicalSize = const Size(402, 874);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(ForumApp(controller: c));
      await t.pumpAndSettle();
      await t.tap(find.text('Message'));
      await t.pumpAndSettle();
      expect(find.text('Connexion'), findsOneWidget);
      await t.enterText(
        find.byType(TextFormField).first,
        'membre@example.test',
      );
      await t.enterText(find.byType(TextFormField).last, 'secret');
      await t.tap(find.text('Se connecter'));
      await t.pumpAndSettle();
      expect(find.text('Nouveau message'), findsOneWidget);
      await t.enterText(find.byType(TextFormField).first, 'Rendez-vous');
      await t.enterText(find.byType(TextFormField).last, 'Au gymnase');
      await t.ensureVisible(find.text('Publier le message'));
      await t.tap(find.text('Publier le message'));
      await t.pumpAndSettle();
      expect(find.text('Rendez-vous'), findsOneWidget);
    },
  );

  testWidgets('Petit écran et texte agrandi sans débordement du fil', (
    t,
  ) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    t.view.physicalSize = const Size(320, 700);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await c.connecterApi('membre@example.test', 'secret');
    await t.pumpWidget(ForumApp(controller: c));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.tap(find.text('Profil'));
    await t.pumpAndSettle();
    expect(find.text('Mes informations'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}

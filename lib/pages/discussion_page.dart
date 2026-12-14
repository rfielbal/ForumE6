// Affiche le message choisi et ses réponses directes, sans nouvelle requête.

import 'package:flutter/material.dart';
import '../models.dart';
import '../widgets.dart';

class DiscussionPage extends StatelessWidget {
  const DiscussionPage({
    super.key,
    required this.message,
    required this.reponses,
  });
  final Message message;
  final List<Message> reponses;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Discussion')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        CarteMessage(message: message, complet: true),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 4),
          child: Text(
            'RÉPONSES · ${reponses.length}',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
        if (reponses.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('Aucune réponse pour le moment.'),
            ),
          ),
        for (final reponse in reponses)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: CarteMessage(message: reponse, complet: true),
          ),
      ],
    ),
  );
}

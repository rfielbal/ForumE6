// Démarre Forum, initialise le contrôleur partagé et ouvre la page d’accueil.

import 'package:flutter/material.dart';
import 'forum_controller.dart';
import 'pages/accueil_page.dart';
import 'theme.dart';

void main() => runApp(const ForumApp());

class ForumApp extends StatefulWidget {
  const ForumApp({super.key, this.controller});
  // En test, ce paramètre permet de fournir un contrôleur avec un client HTTP simulé.
  final ForumController? controller;
  @override
  State<ForumApp> createState() => _ForumAppState();
}

class _ForumAppState extends State<ForumApp> {
  late final ForumController controller;
  @override
  void initState() {
    super.initState();
    controller = widget.controller ?? ForumController();
    // Charge le fil public au démarrage. Ouvrir une discussion réutilise cette liste.
    controller.chargerMessages();
  }

  @override
  void dispose() {
    // Seul le contrôleur créé par cette page lui appartient et doit être libéré ici.
    if (widget.controller == null) controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Forum',
    debugShowCheckedModeBanner: false,
    theme: creerTheme(),
    home: AccueilPage(controller: controller),
  );
}

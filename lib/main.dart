import 'package:flutter/material.dart';

import 'ecran_aujourdhui.dart';
import 'ecran_ajouter.dart';
import 'ecran_historique.dart';
import 'ecran_explorer.dart';
import 'ecran_quiz.dart';
import 'ecran_reglages.dart';
import 'rappel.dart';
import 'import_dico.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await ImportDico.verifier();
  } catch (e) {
    debugPrint('Dictionnaire : $e');
  }
  try {
    await Rappel.initialiser();
    await Rappel.rafraichir();
  } catch (e) {
    debugPrint('Rappel : $e');
  }
  runApp(const MonApp());
}

class MonApp extends StatelessWidget {
  const MonApp({super.key});

  @override
  Widget build(BuildContext context) {
    const couleur = Color(0xFF2457D6);
    return MaterialApp(
      title: 'Mes mots',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: couleur, useMaterial3: true),
      darkTheme: ThemeData(
        colorSchemeSeed: couleur,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: const Accueil(),
    );
  }
}

class Accueil extends StatefulWidget {
  const Accueil({super.key});

  @override
  State<Accueil> createState() => _EtatAccueil();
}

class _EtatAccueil extends State<Accueil> {
  int index = 0;

  static const titres = [
    "Aujourd'hui",
    'Quiz',
    'Ajouter',
    'Historique',
    'Explorer',
  ];

  static const pages = <Widget>[
    EcranAujourdhui(),
    EcranQuiz(),
    EcranAjouter(),
    EcranHistorique(),
    EcranExplorer(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(titres[index]),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Réglages',
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const EcranReglages())),
          ),
        ],
      ),
      body: pages[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'Accueil',
          ),
          NavigationDestination(icon: Icon(Icons.quiz_outlined), label: 'Quiz'),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            label: 'Ajouter',
          ),
          NavigationDestination(icon: Icon(Icons.history), label: 'Historique'),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            label: 'Explorer',
          ),
        ],
      ),
    );
  }
}

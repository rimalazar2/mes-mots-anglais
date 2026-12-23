import 'package:flutter/material.dart';

import 'db.dart';
import 'revision.dart';

class EcranQuiz extends StatefulWidget {
  const EcranQuiz({super.key});

  @override
  State<EcranQuiz> createState() => _EtatQuiz();
}

class _EtatQuiz extends State<EcranQuiz> {
  Map<String, int> stats = {};
  List<Question> questions = [];
  int i = 0;
  int bonnes = 0;
  String? choisi;
  bool test = false;
  String phase = 'accueil'; // accueil, question, fin

  @override
  void initState() {
    super.initState();
    chargerStats();
  }

  Future<void> chargerStats() async {
    final s = await Revision.stats(langueParDefaut);
    if (!mounted) return;
    setState(() => stats = s);
  }

  Future<void> demarrer(bool modeTest) async {
    final q = await Revision.preparer(langueParDefaut, test: modeTest);
    if (!mounted) return;
    if (q.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Aucun mot à réviser.')));
      return;
    }
    setState(() {
      questions = q;
      i = 0;
      bonnes = 0;
      choisi = null;
      test = modeTest;
      phase = 'question';
    });
  }

  Future<void> repondre(String reponse) async {
    if (choisi != null) return;
    final q = questions[i];
    final juste = reponse == q.bonne;
    setState(() {
      choisi = reponse;
      if (juste) bonnes++;
    });
    if (!test) {
      await Revision.enregistrer(langueParDefaut, q.simple, juste);
    }
  }

  Future<void> suivant() async {
    if (i + 1 < questions.length) {
      setState(() {
        i++;
        choisi = null;
      });
    } else {
      await chargerStats();
      if (!mounted) return;
      setState(() => phase = 'fin');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (phase == 'question') return vueQuestion();
    if (phase == 'fin') return vueFin();
    return vueAccueil();
  }

  Widget vueAccueil() {
    final aRevoir = stats['a_revoir'] ?? 0;
    final total = stats['total'] ?? 0;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "À réviser aujourd'hui : $aRevoir",
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text('Mots appris : $total'),
                Text('Maîtrisés : ${stats['maitrises'] ?? 0}'),
                Text('Difficiles : ${stats['difficiles'] ?? 0}'),
                const SizedBox(height: 8),
                const Text('Chaque mot revient après 1, 3, 7 puis 30 jours.'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (aRevoir == 0 && total > 0)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text("Rien à réviser aujourd'hui. Reviens demain !"),
          ),
        FilledButton(
          onPressed: aRevoir > 0 ? () => demarrer(false) : null,
          child: const Text('Commencer la révision'),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: total > 0 ? () => demarrer(true) : null,
          child: const Text('Mode test : tous mes mots (sans compter)'),
        ),
      ],
    );
  }

  Widget vueQuestion() {
    final q = questions[i];
    final repondu = choisi != null;
    final juste = choisi == q.bonne;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (test) const Text("Mode test : rien n'est compté"),
        Text('Question ${i + 1} sur ${questions.length}'),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: (i + 1) / questions.length,
          minHeight: 8,
        ),
        const SizedBox(height: 24),
        const Text('Que veut dire :', style: TextStyle(fontSize: 16)),
        Text(
          q.mot,
          style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),
        for (final c in q.choix) bouton(c, q),
        if (repondu) ...[
          const SizedBox(height: 8),
          Text(
            juste ? 'Bravo ✓' : 'Raté. La bonne réponse : ${q.bonne}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: suivant,
            child: Text(i + 1 < questions.length ? 'Suivant' : 'Terminer'),
          ),
        ],
      ],
    );
  }

  Widget bouton(String texte, Question q) {
    Color? fond;
    Color? couleurTexte;
    if (choisi != null) {
      if (texte == q.bonne) {
        fond = Colors.green.shade200;
        couleurTexte = Colors.black87;
      } else if (texte == choisi) {
        fond = Colors.red.shade200;
        couleurTexte = Colors.black87;
      }
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(56),
            backgroundColor: fond,
            foregroundColor: couleurTexte,
            alignment: Alignment.centerLeft,
          ),
          onPressed: () => repondre(texte),
          child: Text(texte, style: const TextStyle(fontSize: 18)),
        ),
      ),
    );
  }

  Widget vueFin() {
    final reste = stats['a_revoir'] ?? 0;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SizedBox(height: 24),
        Text(
          'Score : $bonnes sur ${questions.length}',
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 24),
        if (!test && reste > 0) ...[
          FilledButton(
            onPressed: () => demarrer(false),
            child: Text('Encore des mots ($reste restants)'),
          ),
          const SizedBox(height: 12),
        ],
        OutlinedButton(
          onPressed: () => setState(() => phase = 'accueil'),
          child: const Text('Terminer'),
        ),
      ],
    );
  }
}

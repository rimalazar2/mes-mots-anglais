import 'package:flutter/material.dart';

import 'db.dart';

class EcranAjouter extends StatefulWidget {
  const EcranAjouter({super.key});

  @override
  State<EcranAjouter> createState() => _EtatAjouter();
}

class _EtatAjouter extends State<EcranAjouter> {
  final champ = TextEditingController();
  final champTraduction = TextEditingController();
  String etat = 'rien'; // rien, deja, nouveau, introuvable
  String motSaisi = '';
  String simple = '';
  String texte = '';

  @override
  void dispose() {
    champ.dispose();
    champTraduction.dispose();
    super.dispose();
  }

  Future<void> verifier() async {
    final saisi = champ.text.trim();
    if (saisi.isEmpty) return;
    final s = simplifier(saisi, langueParDefaut);
    final deja = await Db.dejaAppris(langueParDefaut, s);
    String nouvelEtat;
    String nouveauTexte = '';
    if (deja != null) {
      nouvelEtat = 'deja';
      nouveauTexte = afficherDate(deja['date_appris'] as String);
    } else {
      final d = await Db.chercherDico(langueParDefaut, s);
      if (d != null) {
        nouvelEtat = 'nouveau';
        nouveauTexte = d['traduction'] as String;
      } else {
        nouvelEtat = 'introuvable';
      }
    }
    if (!mounted) return;
    setState(() {
      etat = nouvelEtat;
      motSaisi = saisi;
      simple = s;
      texte = nouveauTexte;
      champTraduction.clear();
    });
  }

  Future<void> enregistrer() async {
    if (etat == 'nouveau') {
      await Db.marquerAppris(langueParDefaut, simple);
    } else if (etat == 'introuvable') {
      final t = champTraduction.text.trim();
      if (t.isEmpty) return;
      await Db.ajouterAppris(langueParDefaut, motSaisi, t, null);
    } else {
      return;
    }
    if (!mounted) return;
    setState(() {
      etat = 'rien';
      champ.clear();
      champTraduction.clear();
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Mot enregistré ✓')));
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: champ,
          decoration: const InputDecoration(
            labelText: 'Mot anglais',
            border: OutlineInputBorder(),
          ),
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => verifier(),
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: verifier, child: const Text('Vérifier')),
        const SizedBox(height: 16),
        resultat(),
      ],
    );
  }

  Widget resultat() {
    if (etat == 'deja') {
      return carte(Colors.red.shade100, [
        const Text(
          'Déjà appris',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          '$motSaisi, appris le $texte',
          style: const TextStyle(fontSize: 18),
        ),
      ]);
    }
    if (etat == 'nouveau') {
      return carte(Colors.green.shade100, [
        const Text(
          'Nouveau mot !',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          motSaisi,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
        Text(texte, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 12),
        FilledButton(onPressed: enregistrer, child: const Text('Enregistrer')),
      ]);
    }
    if (etat == 'introuvable') {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Mot introuvable dans le dictionnaire',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: champTraduction,
                decoration: const InputDecoration(
                  labelText: 'Ta traduction en français',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: enregistrer,
                child: const Text('Enregistrer'),
              ),
            ],
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget carte(Color fond, List<Widget> enfants) {
    return Card(
      color: fond,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: Colors.black87),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: enfants,
          ),
        ),
      ),
    );
  }
}

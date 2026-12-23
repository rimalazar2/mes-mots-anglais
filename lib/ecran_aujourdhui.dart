import 'package:flutter/material.dart';
import 'db.dart';
import 'rappel.dart';

class EcranAujourdhui extends StatefulWidget {
  const EcranAujourdhui({super.key});

  @override
  State<EcranAujourdhui> createState() => _EtatAujourdhui();
}

class _EtatAujourdhui extends State<EcranAujourdhui> {
  List<Map<String, Object?>> mots = [];
  bool chargement = true;

  @override
  void initState() {
    super.initState();
    charger();
  }

  Future<void> charger() async {
    final r = await Db.motsDuJour(langueParDefaut);
    if (!mounted) return;
    setState(() {
      mots = r;
      chargement = false;
    });
  }

   Future<void> apprendre(String simple) async {
    await Db.marquerAppris(langueParDefaut, simple);
    await charger();
    await Rappel.rafraichir();
  }

  @override
  Widget build(BuildContext context) {
    if (chargement) {
      return const Center(child: CircularProgressIndicator());
    }
    if (mots.isEmpty) {
      return const Center(child: Text('Plus de mots à proposer.'));
    }
    final faits = mots.where((m) => m['appris'] == 1).length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('$faits sur ${mots.length} appris',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: faits / mots.length, minHeight: 8),
        const SizedBox(height: 16),
        for (final m in mots) carte(m),
      ],
    );
  }

  Widget carte(Map<String, Object?> m) {
    final fait = m['appris'] == 1;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m['mot'] as String,
                      style: const TextStyle(
                          fontSize: 26, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(m['traduction'] as String,
                      style: const TextStyle(fontSize: 18)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            fait
                ? const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle, color: Colors.green),
                      SizedBox(width: 4),
                      Text('Appris'),
                    ],
                  )
                : FilledButton(
                    onPressed: () => apprendre(m['mot_simple'] as String),
                    child: const Text("J'ai appris"),
                  ),
          ],
        ),
      ),
    );
  }
}
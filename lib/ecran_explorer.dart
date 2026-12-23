import 'package:flutter/material.dart';

import 'db.dart';
import 'requetes.dart';

class EcranExplorer extends StatefulWidget {
  const EcranExplorer({super.key});

  @override
  State<EcranExplorer> createState() => _EtatExplorer();
}

class _EtatExplorer extends State<EcranExplorer> {
  final champ = TextEditingController();
  List<Map<String, Object?>> resultats = [];
  Map<String, Object?>? hasard;
  bool plusDeMots = false;

  @override
  void dispose() {
    champ.dispose();
    super.dispose();
  }

  Future<void> chercher() async {
    final r = await Requetes.explorer(langueParDefaut, champ.text);
    if (!mounted) return;
    setState(() {
      resultats = r;
      hasard = null;
      plusDeMots = false;
    });
  }

  Future<void> tirer() async {
    final m = await Requetes.auHasard(langueParDefaut);
    if (!mounted) return;
    setState(() {
      hasard = m;
      plusDeMots = m == null;
      resultats = [];
      champ.clear();
    });
  }

  Future<void> apprendre(String simple) async {
    await Db.marquerAppris(langueParDefaut, simple);
    if (!mounted) return;
    setState(() => hasard = null);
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
          onChanged: (_) => chercher(),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Chercher dans le dictionnaire…',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: tirer,
          icon: const Icon(Icons.casino_outlined),
          label: const Text('Un mot au hasard'),
        ),
        const SizedBox(height: 16),
        if (plusDeMots)
          const Text('Tu as appris tous les mots du dictionnaire !'),
        if (hasard != null) carteHasard(hasard!),
        for (final m in resultats) ligne(m),
      ],
    );
  }

  Widget carteHasard(Map<String, Object?> m) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              m['mot'] as String,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              m['traduction'] as String,
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                FilledButton(
                  onPressed: () => apprendre(m['mot_simple'] as String),
                  child: const Text("J'ai appris"),
                ),
                const SizedBox(width: 12),
                OutlinedButton(onPressed: tirer, child: const Text('Un autre')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget ligne(Map<String, Object?> m) {
    final fait = m['appris'] == 1;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        m['mot'] as String,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      subtitle: Text(m['traduction'] as String),
      trailing: fait
          ? const Chip(label: Text('Appris ✓'))
          : const Chip(label: Text('À apprendre')),
    );
  }
}

import 'package:flutter/material.dart';

import 'db.dart';
import 'requetes.dart';

class EcranHistorique extends StatefulWidget {
  const EcranHistorique({super.key});

  @override
  State<EcranHistorique> createState() => _EtatHistorique();
}

class _EtatHistorique extends State<EcranHistorique> {
  final champ = TextEditingController();
  List<Map<String, Object?>> liste = [];
  int total = 0;

  @override
  void initState() {
    super.initState();
    charger();
  }

  @override
  void dispose() {
    champ.dispose();
    super.dispose();
  }

  Future<void> charger() async {
    final t = await Requetes.total(langueParDefaut);
    final l = await Requetes.historique(langueParDefaut, champ.text);
    if (!mounted) return;
    setState(() {
      total = t;
      liste = l;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: champ,
            onChanged: (_) => charger(),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Rechercher un mot…',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '$total mots appris',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
        Expanded(
          child: liste.isEmpty
              ? const Center(child: Text('Aucun mot pour le moment.'))
              : ListView.separated(
                  itemCount: liste.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final m = liste[i];
                    return ListTile(
                      title: Text(
                        m['mot'] as String,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(m['traduction'] as String),
                      trailing: Text(afficherDate(m['date_appris'] as String)),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

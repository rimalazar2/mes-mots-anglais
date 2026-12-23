import 'package:flutter/material.dart';

import 'rappel.dart';

class EcranReglages extends StatefulWidget {
  const EcranReglages({super.key});

  @override
  State<EcranReglages> createState() => _EtatReglages();
}

class _EtatReglages extends State<EcranReglages> {
  bool actif = true;
  int minutes = 19 * 60;

  @override
  void initState() {
    super.initState();
    charger();
  }

  Future<void> charger() async {
    final a = await Rappel.estActif();
    final m = await Rappel.minutes();
    if (!mounted) return;
    setState(() {
      actif = a;
      minutes = m;
    });
  }

  String heure(int m) {
    final h = (m ~/ 60).toString().padLeft(2, '0');
    final mm = (m % 60).toString().padLeft(2, '0');
    return '$h:$mm';
  }

  void message(String texte) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texte)));
  }

  Future<void> basculer(bool v) async {
    if (v) {
      final ok = await Rappel.demanderPermission();
      if (!mounted) return;
      if (!ok) {
        message(
          'Notifications refusées. Autorise-les dans les paramètres du téléphone.',
        );
        return;
      }
    }
    await Rappel.definirActif(v);
    await Rappel.rafraichir();
    if (!mounted) return;
    setState(() => actif = v);
  }

  Future<void> choisirHeure() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t == null) return;
    final m = t.hour * 60 + t.minute;
    await Rappel.definirMinutes(m);
    await Rappel.rafraichir();
    if (!mounted) return;
    setState(() => minutes = m);
    message('Rappel réglé à ${heure(m)}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Réglages')),
      body: ListView(
        padding: const EdgeInsets.all(8),
        children: [
          SwitchListTile(
            title: const Text('Rappel quotidien'),
            subtitle: const Text('Une notification pour penser à tes mots'),
            value: actif,
            onChanged: basculer,
          ),
          ListTile(
            enabled: actif,
            title: const Text('Heure du rappel'),
            trailing: Text(
              heure(minutes),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            onTap: actif ? choisirHeure : null,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              "Si tu n'as pas fini tes mots du jour, un 2e rappel arrive 2 heures plus tard.",
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: OutlinedButton(
              onPressed: Rappel.tester,
              child: const Text('Tester une notification maintenant'),
            ),
          ),
        ],
      ),
    );
  }
}

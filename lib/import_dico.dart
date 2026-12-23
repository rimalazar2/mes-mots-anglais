import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import 'db.dart';

// Augmente ce nombre si tu changes le fichier du dictionnaire.
const versionDicoEn = 1;

class ImportDico {
  static Future<void> verifier() async {
    final p = await SharedPreferences.getInstance();
    if ((p.getInt('dico_en_version') ?? 0) >= versionDicoEn) return;

    final texte = await rootBundle.loadString('assets/dico_en.tsv');
    final lignes = texte.split('\n');
    final db = await Db.ouvrir();

    await db.transaction((txn) async {
      await txn.delete('dictionnaire', where: 'langue = ?', whereArgs: ['en']);
      await txn.delete('du_jour', where: 'langue = ?', whereArgs: ['en']);
      var lot = txn.batch();
      var n = 0;
      for (final brute in lignes) {
        final ligne = brute.replaceAll('\r', '');
        final c = ligne.split('\t');
        if (c.length < 2 || c[0].isEmpty || c[1].isEmpty) continue;
        final pron = (c.length > 2 && c[2].isNotEmpty) ? c[2] : null;
        lot.insert('dictionnaire', {
          'langue': 'en',
          'mot': c[0],
          'mot_simple': simplifier(c[0], 'en'),
          'traduction': c[1],
          'prononciation': pron,
        });
        n++;
        if (n % 500 == 0) {
          await lot.commit(noResult: true);
          lot = txn.batch();
        }
      }
      await lot.commit(noResult: true);
    });

    await p.setInt('dico_en_version', versionDicoEn);
  }
}

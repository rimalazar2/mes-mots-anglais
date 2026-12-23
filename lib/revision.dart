import 'db.dart';

// Paliers de révision, en jours : 1, 3, 7 puis 30.
const intervalles = [1, 3, 7, 30];

class Question {
  final String mot;
  final String simple;
  final String bonne;
  final List<String> choix;
  Question(this.mot, this.simple, this.bonne, this.choix);
}

class Revision {
  static Future<Map<String, int>> stats(String langue) async {
    final db = await Db.ouvrir();
    final r = await db.rawQuery(
      '''
      SELECT COUNT(*) AS total,
        SUM(CASE WHEN prochaine_revision <= ? THEN 1 ELSE 0 END) AS a_revoir,
        SUM(CASE WHEN palier >= 4 THEN 1 ELSE 0 END) AS maitrises,
        SUM(CASE WHEN echecs >= 2 THEN 1 ELSE 0 END) AS difficiles
      FROM appris WHERE langue = ?''',
      [aujourdhui(), langue],
    );
    final l = r.first;
    return {
      'total': (l['total'] as int?) ?? 0,
      'a_revoir': (l['a_revoir'] as int?) ?? 0,
      'maitrises': (l['maitrises'] as int?) ?? 0,
      'difficiles': (l['difficiles'] as int?) ?? 0,
    };
  }

  static Future<List<Question>> preparer(
    String langue, {
    bool test = false,
    int nb = 5,
  }) async {
    final db = await Db.ouvrir();
    final mots = await db.query(
      'appris',
      where: test ? 'langue = ?' : 'langue = ? AND prochaine_revision <= ?',
      whereArgs: test ? [langue] : [langue, aujourdhui()],
      orderBy: test ? 'RANDOM()' : 'prochaine_revision ASC, id ASC',
      limit: nb,
    );
    final questions = <Question>[];
    for (final m in mots) {
      final bonne = m['traduction'] as String;
      final simple = m['mot_simple'] as String;
      final autres = await db.rawQuery(
        '''
        SELECT traduction FROM (
          SELECT traduction FROM dictionnaire
          WHERE langue = ? AND mot_simple != ? AND traduction != ?
          ORDER BY ABS(LENGTH(traduction) - ?) LIMIT 40
        ) ORDER BY RANDOM() LIMIT 8''',
        [langue, simple, bonne, bonne.length],
      );
      final vus = <String>{bonne};
      for (final a in autres) {
        if (vus.length < 4) vus.add(a['traduction'] as String);
      }
      final choix = vus.toList()..shuffle();
      questions.add(Question(m['mot'] as String, simple, bonne, choix));
    }
    return questions;
  }

  static Future<void> enregistrer(
    String langue,
    String simple,
    bool juste,
  ) async {
    final db = await Db.ouvrir();
    final r = await db.query(
      'appris',
      where: 'langue = ? AND mot_simple = ?',
      whereArgs: [langue, simple],
      limit: 1,
    );
    if (r.isEmpty) return;
    final palier = r.first['palier'] as int;
    final echecs = r.first['echecs'] as int;
    int nouveauPalier;
    String prochaine;
    int nouveauxEchecs = echecs;
    if (juste) {
      nouveauPalier = palier + 1;
      prochaine = nouveauPalier >= intervalles.length
          ? '9999-12-31'
          : dansJours(intervalles[nouveauPalier]);
    } else {
      nouveauPalier = 0;
      prochaine = dansJours(1);
      nouveauxEchecs = echecs + 1;
    }
    await db.update(
      'appris',
      {
        'palier': nouveauPalier,
        'prochaine_revision': prochaine,
        'echecs': nouveauxEchecs,
      },
      where: 'langue = ? AND mot_simple = ?',
      whereArgs: [langue, simple],
    );
  }
}

import 'db.dart';

class Requetes {
  static Future<int> total(String langue) async {
    final db = await Db.ouvrir();
    final r = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM appris WHERE langue = ?',
      [langue],
    );
    return (r.first['n'] as int?) ?? 0;
  }

  static Future<List<Map<String, Object?>>> historique(
    String langue,
    String recherche,
  ) async {
    final db = await Db.ouvrir();
    final s = simplifier(recherche, langue);
    return db.query(
      'appris',
      where: 'langue = ? AND (mot_simple LIKE ? OR traduction LIKE ?)',
      whereArgs: [langue, '%$s%', '%${recherche.trim()}%'],
      orderBy: 'date_appris DESC, id DESC',
      limit: 200,
    );
  }

  static Future<List<Map<String, Object?>>> explorer(
    String langue,
    String recherche,
  ) async {
    final s = simplifier(recherche, langue);
    if (s.isEmpty) return [];
    final db = await Db.ouvrir();
    return db.rawQuery(
      '''
      SELECT d.mot, d.mot_simple, d.traduction,
        EXISTS (SELECT 1 FROM appris a
                WHERE a.langue = d.langue
                  AND a.mot_simple = d.mot_simple) AS appris
      FROM dictionnaire d
      WHERE d.langue = ? AND d.mot_simple LIKE ?
      ORDER BY d.mot_simple LIMIT 50''',
      [langue, '$s%'],
    );
  }

  static Future<Map<String, Object?>?> auHasard(String langue) async {
    final db = await Db.ouvrir();
    final r = await db.rawQuery(
      '''
      SELECT d.mot, d.mot_simple, d.traduction
      FROM dictionnaire d
      WHERE d.langue = ?
        AND d.mot_simple NOT IN
            (SELECT mot_simple FROM appris WHERE langue = ?)
      ORDER BY RANDOM() LIMIT 1''',
      [langue, langue],
    );
    return r.isEmpty ? null : r.first;
  }
}

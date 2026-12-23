import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'mots_exemple.dart';

const langueParDefaut = 'en';

String formater(DateTime d) {
  final m = d.month.toString().padLeft(2, '0');
  final j = d.day.toString().padLeft(2, '0');
  return '${d.year}-$m-$j';
}

String aujourdhui() => formater(DateTime.now());

String dansJours(int n) => formater(DateTime.now().add(Duration(days: n)));

String afficherDate(String iso) {
  final p = iso.split('-');
  if (p.length != 3) return iso;
  return '${p[2]}/${p[1]}/${p[0]}';
}

// Règle de comparaison des mots (une règle par langue, plus tard).
String simplifier(String mot, String langue) {
  return mot.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
}

class Db {
  static Database? _base;

  static Future<Database> ouvrir() async {
    if (_base != null) return _base!;
    final chemin = join(await getDatabasesPath(), 'mots.db');
    _base = await openDatabase(
      chemin,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE dictionnaire (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            langue TEXT NOT NULL,
            mot TEXT NOT NULL,
            mot_simple TEXT NOT NULL,
            traduction TEXT NOT NULL,
            prononciation TEXT
          )''');
        await db.execute(
          'CREATE INDEX idx_dico ON dictionnaire (langue, mot_simple)',
        );
        await db.execute('''
          CREATE TABLE appris (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            langue TEXT NOT NULL,
            mot TEXT NOT NULL,
            mot_simple TEXT NOT NULL,
            traduction TEXT NOT NULL,
            prononciation TEXT,
            date_appris TEXT NOT NULL,
            palier INTEGER NOT NULL DEFAULT 0,
            prochaine_revision TEXT NOT NULL,
            echecs INTEGER NOT NULL DEFAULT 0,
            UNIQUE (langue, mot_simple)
          )''');
        await db.execute('''
          CREATE TABLE du_jour (
            date TEXT NOT NULL,
            langue TEXT NOT NULL,
            mot_simple TEXT NOT NULL
          )''');
        final lot = db.batch();
        for (final m in motsExemple) {
          lot.insert('dictionnaire', {
            'langue': 'en',
            'mot': m[0],
            'mot_simple': simplifier(m[0], 'en'),
            'traduction': m[1],
          });
        }
        await lot.commit(noResult: true);
      },
    );
    return _base!;
  }

  static Future<Map<String, Object?>?> dejaAppris(
    String langue,
    String simple,
  ) async {
    final db = await ouvrir();
    final r = await db.query(
      'appris',
      where: 'langue = ? AND mot_simple = ?',
      whereArgs: [langue, simple],
      limit: 1,
    );
    return r.isEmpty ? null : r.first;
  }

  static Future<Map<String, Object?>?> chercherDico(
    String langue,
    String simple,
  ) async {
    final db = await ouvrir();
    final r = await db.query(
      'dictionnaire',
      where: 'langue = ? AND mot_simple = ?',
      whereArgs: [langue, simple],
      limit: 1,
    );
    return r.isEmpty ? null : r.first;
  }

  static Future<void> ajouterAppris(
    String langue,
    String mot,
    String traduction,
    String? prononciation,
  ) async {
    final db = await ouvrir();
    await db.insert('appris', {
      'langue': langue,
      'mot': mot,
      'mot_simple': simplifier(mot, langue),
      'traduction': traduction,
      'prononciation': prononciation,
      'date_appris': aujourdhui(),
      'palier': 0,
      'prochaine_revision': dansJours(1),
      'echecs': 0,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  static Future<void> marquerAppris(String langue, String simple) async {
    final d = await chercherDico(langue, simple);
    if (d == null) return;
    await ajouterAppris(
      langue,
      d['mot'] as String,
      d['traduction'] as String,
      d['prononciation'] as String?,
    );
  }

  // Les 3 mots du jour : choisis une fois, puis les mêmes toute la journée.
  static Future<List<Map<String, Object?>>> motsDuJour(
    String langue, {
    int nb = 3,
  }) async {
    final db = await ouvrir();
    final date = aujourdhui();
    final deja = await db.query(
      'du_jour',
      where: 'date = ? AND langue = ?',
      whereArgs: [date, langue],
    );
    if (deja.isEmpty) {
      final nouveaux = await db.rawQuery(
        '''
        SELECT d.mot_simple FROM dictionnaire d
        WHERE d.langue = ?
          AND d.mot_simple NOT IN
              (SELECT mot_simple FROM appris WHERE langue = ?)
        ORDER BY RANDOM() LIMIT ?''',
        [langue, langue, nb],
      );
      for (final n in nouveaux) {
        await db.insert('du_jour', {
          'date': date,
          'langue': langue,
          'mot_simple': n['mot_simple'],
        });
      }
    }
    return db.rawQuery(
      '''
      SELECT d.mot, d.mot_simple, d.traduction, d.prononciation,
        EXISTS (SELECT 1 FROM appris a
                WHERE a.langue = j.langue
                  AND a.mot_simple = j.mot_simple) AS appris
      FROM du_jour j
      JOIN dictionnaire d
        ON d.langue = j.langue AND d.mot_simple = j.mot_simple
      WHERE j.date = ? AND j.langue = ?''',
      [date, langue],
    );
  }
}

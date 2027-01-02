import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/quran_models.dart';

class QuranDatabase {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  static Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'nur_qalbu_quran.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE surahs (
            number INTEGER PRIMARY KEY,
            name_arabic TEXT NOT NULL,
            name_latin TEXT NOT NULL,
            translation_id TEXT NOT NULL,
            ayah_count INTEGER NOT NULL,
            revelation_type TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE ayahs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            surah_number INTEGER NOT NULL,
            ayah_number INTEGER NOT NULL,
            juz INTEGER NOT NULL,
            text_arabic TEXT NOT NULL,
            translation_id TEXT NOT NULL
          )
        ''');

        await db.execute(
          'CREATE INDEX idx_ayahs_surah ON ayahs (surah_number, ayah_number)',
        );

        await db.execute('''
          CREATE TABLE bookmarks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            surah_number INTEGER NOT NULL,
            ayah_number INTEGER NOT NULL,
            UNIQUE(surah_number, ayah_number)
          )
        ''');

        await _seedFromAsset(db);
      },
    );
  }

  static Future<void> _seedFromAsset(Database db) async {
    try {
      final raw = await rootBundle.loadString('assets/data/quran_id.json');
      final List<dynamic> surahList = jsonDecode(raw) as List<dynamic>;

      final batch = db.batch();
      for (final item in surahList) {
        final map = item as Map<String, dynamic>;
        final surahNum = map['number'] as int;
        final ayahs = (map['ayahs'] as List<dynamic>? ?? []);

        batch.insert(
          'surahs',
          {
            'number': surahNum,
            'name_arabic': map['nameArabic'] ?? '',
            'name_latin': map['nameLatin'] ?? '',
            'translation_id': map['translationId'] ?? '',
            'ayah_count': map['ayahCount'] ?? ayahs.length,
            'revelation_type': map['revelationType'] ?? '',
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );

        for (final a in ayahs) {
          final aMap = a as Map<String, dynamic>;
          batch.insert('ayahs', {
            'surah_number': surahNum,
            'ayah_number': aMap['ayah'] ?? 0,
            'juz': aMap['juz'] ?? 1,
            'text_arabic': aMap['ar'] ?? '',
            'translation_id': aMap['id'] ?? '',
          });
        }
      }
      await batch.commit(noResult: true);
    } catch (_) {
      // Jika file aset belum tersedia saat pengujian awal, aplikasi tetap bisa dibuka.
    }
  }

  static Future<List<SurahModel>> getAllSurahs() async {
    final db = await database;
    final rows = await db.query('surahs', orderBy: 'number ASC');
    return rows
        .map(
          (r) => SurahModel(
            number: r['number'] as int,
            nameArabic: r['name_arabic'] as String,
            nameLatin: r['name_latin'] as String,
            translationId: r['translation_id'] as String,
            ayahCount: r['ayah_count'] as int,
            revelationType: r['revelation_type'] as String,
          ),
        )
        .toList();
  }

  static Future<List<AyahModel>> getAyahsBySurah(int surahNumber) async {
    final db = await database;
    final rows = await db.query(
      'ayahs',
      where: 'surah_number = ?',
      whereArgs: [surahNumber],
      orderBy: 'ayah_number ASC',
    );
    return rows.map(AyahModel.fromMap).toList();
  }

  static Future<List<AyahModel>> searchAyahs(String query) async {
    final db = await database;
    final q = '%${query.trim()}%';
    final rows = await db.query(
      'ayahs',
      where: 'translation_id LIKE ? OR text_arabic LIKE ?',
      whereArgs: [q, q],
      limit: 50,
    );
    return rows.map(AyahModel.fromMap).toList();
  }

  static Future<void> toggleBookmark(
    int surahNumber,
    int ayahNumber,
  ) async {
    final db = await database;
    final existing = await db.query(
      'bookmarks',
      where: 'surah_number = ? AND ayah_number = ?',
      whereArgs: [surahNumber, ayahNumber],
    );
    if (existing.isNotEmpty) {
      await db.delete(
        'bookmarks',
        where: 'surah_number = ? AND ayah_number = ?',
        whereArgs: [surahNumber, ayahNumber],
      );
    } else {
      await db.insert('bookmarks', {
        'surah_number': surahNumber,
        'ayah_number': ayahNumber,
      });
    }
  }

  static Future<Set<String>> getBookmarkKeys() async {
    final db = await database;
    final rows = await db.query('bookmarks');
    return rows
        .map((r) => '${r['surah_number']}:${r['ayah_number']}')
        .toSet();
  }
}

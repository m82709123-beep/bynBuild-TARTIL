import 'dart:convert';

import 'package:flutter/services.dart';

class QuranVerse {
  const QuranVerse({required this.surah, required this.number, required this.text});

  final int surah;
  final int number;
  final String text;
}

class QuranSurah {
  const QuranSurah({required this.number, required this.name, required this.verses});

  final int number;
  final String name;
  final List<QuranVerse> verses;

  int get verseCount => verses.length;
}

class QuranRepository {
  QuranRepository._(this.surahs);

  final List<QuranSurah> surahs;

  static Future<QuranRepository> load() async {
    final raw = await rootBundle.loadString('assets/quran.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final source = decoded['suras'] as List<dynamic>;
    final surahs = source.map((item) {
      final map = item as Map<String, dynamic>;
      final number = map['number'] as int;
      final verses = (map['verses'] as List<dynamic>).map((verse) {
        final v = verse as Map<String, dynamic>;
        return QuranVerse(
          surah: number,
          number: v['number'] as int,
          text: v['text'] as String,
        );
      }).toList(growable: false);
      return QuranSurah(
        number: number,
        name: map['name'] as String,
        verses: verses,
      );
    }).toList(growable: false);

    final totalVerses = surahs.fold<int>(0, (sum, surah) => sum + surah.verseCount);
    if (surahs.length != 114 || totalVerses != 6236) {
      throw const FormatException('ملف القرآن غير مكتمل أو غير صالح.');
    }
    return QuranRepository._(surahs);
  }

  QuranSurah byNumber(int number) => surahs[number - 1];

  QuranVerse? verse(int surah, int ayah) {
    if (surah < 1 || surah > surahs.length) return null;
    final verses = surahs[surah - 1].verses;
    if (ayah < 1 || ayah > verses.length) return null;
    return verses[ayah - 1];
  }

  List<QuranVerse> get allVerses => [for (final surah in surahs) ...surah.verses];

  List<QuranVerse> search(String query, {int limit = 100}) {
    final q = normalizeArabic(query.trim());
    if (q.isEmpty) return const [];
    final results = <QuranVerse>[];
    for (final surah in surahs) {
      for (final verse in surah.verses) {
        if (normalizeArabic(verse.text).contains(q)) {
          results.add(verse);
          if (results.length >= limit) return results;
        }
      }
    }
    return results;
  }
}

String normalizeArabic(String value) {
  return value
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]'), '')
      .replaceAll('ـ', '')
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ٱ', 'ا')
      .replaceAll('ى', 'ي');
}

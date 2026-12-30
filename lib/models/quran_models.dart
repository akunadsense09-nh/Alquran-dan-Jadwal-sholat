class SurahModel {
  final int number;
  final String nameArabic;
  final String nameLatin;
  final String translationId;
  final int ayahCount;
  final String revelationType;

  const SurahModel({
    required this.number,
    required this.nameArabic,
    required this.nameLatin,
    required this.translationId,
    required this.ayahCount,
    required this.revelationType,
  });

  factory SurahModel.fromJson(Map<String, dynamic> json) {
    return SurahModel(
      number: json['number'] as int,
      nameArabic: json['nameArabic'] as String? ?? '',
      nameLatin: json['nameLatin'] as String? ?? '',
      translationId: json['translationId'] as String? ?? '',
      ayahCount: json['ayahCount'] as int? ?? 0,
      revelationType: json['revelationType'] as String? ?? '',
    );
  }
}

class AyahModel {
  final int id;
  final int surahNumber;
  final int ayahNumber;
  final int juz;
  final String textArabic;
  final String translationId;

  const AyahModel({
    required this.id,
    required this.surahNumber,
    required this.ayahNumber,
    required this.juz,
    required this.textArabic,
    required this.translationId,
  });

  factory AyahModel.fromMap(Map<String, dynamic> map) {
    return AyahModel(
      id: map['id'] as int,
      surahNumber: map['surah_number'] as int,
      ayahNumber: map['ayah_number'] as int,
      juz: map['juz'] as int? ?? 1,
      textArabic: map['text_arabic'] as String? ?? '',
      translationId: map['translation_id'] as String? ?? '',
    );
  }
}

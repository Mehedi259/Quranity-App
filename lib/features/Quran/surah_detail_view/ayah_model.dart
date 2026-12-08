// ============================================================================
// AYAH MODEL
// Location: lib/features/Quran/models/ayah_model.dart
// ============================================================================

class Ayah {
  final int number;
  final int numberInSurah;
  final int juz;
  final int manzil;
  final int page;
  final int ruku;
  final int hizbQuarter;
  final String textArabic;
  final String translationEnglish;
  final String transliteration;
  final bool isSajdah;

  Ayah({
    required this.number,
    required this.numberInSurah,
    required this.juz,
    required this.manzil,
    required this.page,
    required this.ruku,
    required this.hizbQuarter,
    required this.textArabic,
    required this.translationEnglish,
    required this.transliteration,
    this.isSajdah = false,
  });

  factory Ayah.fromJson(Map<String, dynamic> json) {
    return Ayah(
      number: json['number'] ?? 0,
      numberInSurah: json['numberInSurah'] ?? 0,
      juz: json['juz'] ?? 0,
      manzil: json['manzil'] ?? 0,
      page: json['page'] ?? 0,
      ruku: json['ruku'] ?? 0,
      hizbQuarter: json['hizbQuarter'] ?? 0,
      textArabic: json['text'] ?? json['textArabic'] ?? '',
      translationEnglish: json['translation'] ?? json['translationEnglish'] ?? '',
      transliteration: json['transliteration'] ?? '',
      isSajdah: json['sajda'] is bool ? json['sajda'] : (json['isSajdah'] ?? false),
    );
  }

  /// Merge 3 editions from Al-Quran Cloud API into a single Ayah.
  /// [arabicAyah] = ayah from quran-uthmani edition
  /// [englishAyah] = ayah from en.sahih edition
  /// [translitAyah] = ayah from en.transliteration edition
  factory Ayah.fromAlQuranCloud({
    required Map<String, dynamic> arabicAyah,
    required Map<String, dynamic> englishAyah,
    required Map<String, dynamic> translitAyah,
  }) {
    final sajda = arabicAyah['sajda'];
    return Ayah(
      number: arabicAyah['number'] ?? 0,
      numberInSurah: arabicAyah['numberInSurah'] ?? 0,
      juz: arabicAyah['juz'] ?? 0,
      manzil: arabicAyah['manzil'] ?? 0,
      page: arabicAyah['page'] ?? 0,
      ruku: arabicAyah['ruku'] ?? 0,
      hizbQuarter: arabicAyah['hizbQuarter'] ?? 0,
      textArabic: arabicAyah['text'] ?? '',
      translationEnglish: englishAyah['text'] ?? '',
      transliteration: translitAyah['text'] ?? '',
      isSajdah: sajda is bool ? sajda : (sajda is Map ? true : false),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'number': number,
      'numberInSurah': numberInSurah,
      'juz': juz,
      'manzil': manzil,
      'page': page,
      'ruku': ruku,
      'hizbQuarter': hizbQuarter,
      'text': textArabic,
      'translation': translationEnglish,
      'transliteration': transliteration,
      'sajda': isSajdah,
    };
  }

  Ayah copyWith({
    int? number,
    int? numberInSurah,
    int? juz,
    int? manzil,
    int? page,
    int? ruku,
    int? hizbQuarter,
    String? textArabic,
    String? translationEnglish,
    String? transliteration,
    bool? isSajdah,
  }) {
    return Ayah(
      number: number ?? this.number,
      numberInSurah: numberInSurah ?? this.numberInSurah,
      juz: juz ?? this.juz,
      manzil: manzil ?? this.manzil,
      page: page ?? this.page,
      ruku: ruku ?? this.ruku,
      hizbQuarter: hizbQuarter ?? this.hizbQuarter,
      textArabic: textArabic ?? this.textArabic,
      translationEnglish: translationEnglish ?? this.translationEnglish,
      transliteration: transliteration ?? this.transliteration,
      isSajdah: isSajdah ?? this.isSajdah,
    );
  }

  @override
  String toString() {
    return 'Ayah(number: $number, numberInSurah: $numberInSurah, page: $page)';
  }
}
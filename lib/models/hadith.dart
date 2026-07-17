import 'package:flutter/foundation.dart';

/// Çocuklar için kısa, sahih hadis — boşluk doldurma dersleri için.
@immutable
class Hadith {
  const Hadith({
    required this.id,
    required this.text,
    required this.source,
    required this.meaning,
    required this.blankIndices,
    this.arabic = '',
    this.emoji = '📜',
  });

  final String id;

  /// Türkçe hadis metni (kelimeler boşlukla ayrılır).
  final String text;

  /// Kısa Arapça metin (varsa).
  final String arabic;

  /// Kaynak (ör. Buhârî, Müslim).
  final String source;

  /// Çocuk diliyle kısa açıklama.
  final String meaning;

  /// Boşluk bırakılacak kelime index'leri (ders egzersizleri sırayla üretilir).
  final List<int> blankIndices;

  /// Ders düğümünde gösterilen emoji.
  final String emoji;

  List<String> get words => text.split(' ');

  /// [blankIndex] kelimesi gizlenmiş metin.
  String maskedText(int blankIndex) {
    final w = List<String>.from(words);
    if (blankIndex >= 0 && blankIndex < w.length) {
      w[blankIndex] = '______';
    }
    return w.join(' ');
  }
}

/// Yol üzerindeki bir hadis ders düğümü (yeni hadis veya tekrar).
@immutable
class HadithLessonNode {
  const HadithLessonNode({
    required this.index,
    required this.hadith,
    required this.isReview,
    this.reviewLabel,
  });

  final int index;
  final Hadith hadith;

  /// true ise önceki hadislere dayalı "Tekrar Zamanı" dersi.
  final bool isReview;
  final String? reviewLabel;

  String get title =>
      isReview ? (reviewLabel ?? 'Tekrar Zamanı') : hadith.source;

  String get emoji => isReview ? '🔄' : hadith.emoji;
}

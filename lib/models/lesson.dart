import 'package:flutter/material.dart';

import 'letter.dart';
import 'vowel.dart';

/// Ders içi egzersiz türleri (Duolingo tarzı).
enum ExerciseKind {
  /// Sesi dinle → doğru Arapça harfi seç.
  audioToLetter,

  /// Arapça harfi gör → Latin adını seç.
  letterToName,

  /// Latin adı gör → Arapça harfi seç.
  nameToLetter,

  /// Harf + hareke → doğru birleşik glifi seç.
  syllablePick,

  /// Ra + hareke → ince mi kalın mı?
  raRule,

  /// Arapça ↔ Latin çiftlerini eşleştir.
  matchPairs,
}

/// Tek bir egzersiz sorusu.
@immutable
class Exercise {
  const Exercise({
    required this.kind,
    required this.prompt,
    this.letter,
    this.vowel,
    this.options = const [],
    this.correctIndex = 0,
    this.pairs = const [],
  });

  final ExerciseKind kind;
  final String prompt;
  final Letter? letter;
  final Vowel? vowel;

  /// Seçenek metinleri (Arapça glif veya Latin ad).
  final List<String> options;
  final int correctIndex;

  /// matchPairs için: (arapça, latin) çiftleri.
  final List<(String, String)> pairs;
}

/// Yol üzerindeki bir ders düğümü.
@immutable
class Lesson {
  const Lesson({
    required this.index,
    required this.unitIndex,
    required this.title,
    required this.icon,
    required this.letters,
  });

  final int index;
  final int unitIndex;
  final String title;
  final IconData icon;
  final List<Letter> letters;
}

/// Ünite başlığı bilgisi.
@immutable
class LearnUnit {
  const LearnUnit({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  final int index;
  final String title;
  final String subtitle;
  final Color color;
}

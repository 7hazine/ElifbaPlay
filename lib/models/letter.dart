import 'package:flutter/material.dart';

import 'letter_category.dart';
import 'vowel.dart';

/// Elifba harfi — kimlik, dil etiketleri, kategori, renk ve ses yolu.
@immutable
class Letter {
  const Letter({
    required this.id,
    required this.arabic,
    required this.latin,
    required this.category,
    required this.defaultColor,
    required this.audioPath,
    this.audioPathInce,
    this.audioPathKalin,
    this.orderIndex = 0,
  });

  final String id;
  final String arabic;
  final String latin;
  final LetterCategory category;
  final Color defaultColor;

  /// Varsayılan (nötr / ince) telaffuz.
  final String audioPath;

  /// Dinamik Ra için ince / kalın varyantlar.
  final String? audioPathInce;
  final String? audioPathKalin;
  final int orderIndex;

  bool get isDynamicRa => category == LetterCategory.dinamik && id == 'ra';

  /// Harf + hareke birleşik görsel metin.
  String withVowelGlyph(Vowel vowel) => '$arabic${vowel.diacritic}';

  Letter copyWith({
    String? id,
    String? arabic,
    String? latin,
    LetterCategory? category,
    Color? defaultColor,
    String? audioPath,
    String? audioPathInce,
    String? audioPathKalin,
    int? orderIndex,
  }) {
    return Letter(
      id: id ?? this.id,
      arabic: arabic ?? this.arabic,
      latin: latin ?? this.latin,
      category: category ?? this.category,
      defaultColor: defaultColor ?? this.defaultColor,
      audioPath: audioPath ?? this.audioPath,
      audioPathInce: audioPathInce ?? this.audioPathInce,
      audioPathKalin: audioPathKalin ?? this.audioPathKalin,
      orderIndex: orderIndex ?? this.orderIndex,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Letter && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

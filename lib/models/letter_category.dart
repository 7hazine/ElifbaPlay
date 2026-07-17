/// Harf kategorisi: ince / kalın / dinamik (Ra).
enum LetterCategory {
  ince,
  kalin,
  dinamik,
}

extension LetterCategoryX on LetterCategory {
  String get labelTr {
    switch (this) {
      case LetterCategory.ince:
        return 'İnce Harfler';
      case LetterCategory.kalin:
        return 'Kalın Harfler';
      case LetterCategory.dinamik:
        return 'Özel Harfler';
    }
  }

  String get emoji {
    switch (this) {
      case LetterCategory.ince:
        return '🌊';
      case LetterCategory.kalin:
        return '☀️';
      case LetterCategory.dinamik:
        return '✨';
    }
  }
}

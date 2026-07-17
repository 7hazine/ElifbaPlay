import 'package:flutter/material.dart';

/// Hareke türü — ses ve görsel kural tetikleyicileri.
enum VowelType {
  ustun,
  esre,
  otre,
  cezm,
  sedde,
}

/// Hareke (vowel mark) modeli.
@immutable
class Vowel {
  const Vowel({
    required this.type,
    required this.nameTr,
    required this.nameAr,
    required this.diacritic,
    required this.soundModifier,
    required this.visualRule,
    required this.color,
    this.audioHintPath,
  });

  final VowelType type;
  final String nameTr;
  final String nameAr;

  /// Unicode hareke karakteri (örn. َ ِ ُ).
  final String diacritic;

  /// Ses değiştirici kural: 'fatha' | 'kasra' | 'damma' | 'sukun' | 'shadda'
  final String soundModifier;

  /// Görsel/tema kural tetikleyicisi.
  /// Ra için: 'force_ince' | 'force_kalin' | 'neutral'
  final String visualRule;

  final Color color;
  final String? audioHintPath;

  bool get forcesInce => visualRule == 'force_ince';
  bool get forcesKalin => visualRule == 'force_kalin';
}

/// Sabit hareke kataloğu.
abstract final class VowelCatalog {
  static const ustun = Vowel(
    type: VowelType.ustun,
    nameTr: 'Üstün',
    nameAr: 'فتحة',
    diacritic: '\u064E', // َ
    soundModifier: 'fatha',
    visualRule: 'force_kalin', // Ra + üstün → kalın
    color: Color(0xFFF4A261),
    audioHintPath: 'assets/audio/sfx/hint_ustun.mp3',
  );

  static const esre = Vowel(
    type: VowelType.esre,
    nameTr: 'Esre',
    nameAr: 'كسرة',
    diacritic: '\u0650', // ِ
    soundModifier: 'kasra',
    visualRule: 'force_ince', // Ra + esre → ince
    color: Color(0xFF5BA3D9),
    audioHintPath: 'assets/audio/sfx/hint_esre.mp3',
  );

  static const otre = Vowel(
    type: VowelType.otre,
    nameTr: 'Ötre',
    nameAr: 'ضمة',
    diacritic: '\u064F', // ُ
    soundModifier: 'damma',
    visualRule: 'force_kalin', // Ra + ötre → kalın
    color: Color(0xFFE07A3A),
    audioHintPath: 'assets/audio/sfx/hint_otre.mp3',
  );

  static const cezm = Vowel(
    type: VowelType.cezm,
    nameTr: 'Cezm',
    nameAr: 'سكون',
    diacritic: '\u0652', // ْ
    soundModifier: 'sukun',
    visualRule: 'neutral',
    color: Color(0xFF9B7EBD),
    audioHintPath: 'assets/audio/sfx/hint_cezm.mp3',
  );

  static const sedde = Vowel(
    type: VowelType.sedde,
    nameTr: 'Şedde',
    nameAr: 'شدة',
    diacritic: '\u0651', // ّ
    soundModifier: 'shadda',
    visualRule: 'neutral',
    color: Color(0xFF6BCB77),
    audioHintPath: 'assets/audio/sfx/hint_sedde.mp3',
  );

  static const List<Vowel> all = [ustun, esre, otre, cezm, sedde];

  /// Sepet oyunu için ana üç hareke.
  static const List<Vowel> basketVowels = [ustun, esre, otre];

  static Vowel byType(VowelType type) {
    return all.firstWhere((v) => v.type == type);
  }
}

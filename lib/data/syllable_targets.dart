import '../models/letter.dart';
import '../models/vowel.dart';
import 'letter_database.dart';

/// Hece hedefi: harf + hareke (örn. بَ) veya harf + elif (با).
class SyllableTarget {
  const SyllableTarget({
    required this.id,
    required this.display,
    required this.latinHint,
    required this.steps,
  });

  final String id;
  final String display;
  final String latinHint;

  /// Toplanacak adımlar: önce harf, sonra hareke/elif.
  final List<CollectToken> steps;
}

enum TokenKind { letter, vowel, madd }

class CollectToken {
  const CollectToken.letter(this.letter)
      : kind = TokenKind.letter,
        vowel = null,
        maddArabic = null;

  const CollectToken.vowel(this.vowel)
      : kind = TokenKind.vowel,
        letter = null,
        maddArabic = null;

  const CollectToken.madd(this.maddArabic)
      : kind = TokenKind.madd,
        letter = null,
        vowel = null;

  final TokenKind kind;
  final Letter? letter;
  final Vowel? vowel;
  final String? maddArabic;

  String get label {
    switch (kind) {
      case TokenKind.letter:
        return letter!.arabic;
      case TokenKind.vowel:
        return vowel!.diacritic;
      case TokenKind.madd:
        return maddArabic!;
    }
  }

  String get hint {
    switch (kind) {
      case TokenKind.letter:
        return letter!.latin;
      case TokenKind.vowel:
        return vowel!.nameTr;
      case TokenKind.madd:
        return 'Elif (uzatma)';
    }
  }

  bool matches(CollectToken other) {
    if (kind != other.kind) return false;
    switch (kind) {
      case TokenKind.letter:
        return letter!.id == other.letter!.id;
      case TokenKind.vowel:
        return vowel!.type == other.vowel!.type;
      case TokenKind.madd:
        return maddArabic == other.maddArabic;
    }
  }
}

/// Çocuk dostu hece hedefleri kataloğu.
abstract final class SyllableTargets {
  static Letter _letter(String id) =>
      LetterDatabase.all.firstWhere((l) => l.id == id);

  static List<SyllableTarget> get all => [
        SyllableTarget(
          id: 'ba_ustun',
          display: 'بَ',
          latinHint: 'Be + Üstün',
          steps: [
            CollectToken.letter(_letter('be')),
            CollectToken.vowel(VowelCatalog.ustun),
          ],
        ),
        SyllableTarget(
          id: 'bi_esre',
          display: 'بِ',
          latinHint: 'Be + Esre',
          steps: [
            CollectToken.letter(_letter('be')),
            CollectToken.vowel(VowelCatalog.esre),
          ],
        ),
        SyllableTarget(
          id: 'bu_otre',
          display: 'بُ',
          latinHint: 'Be + Ötre',
          steps: [
            CollectToken.letter(_letter('be')),
            CollectToken.vowel(VowelCatalog.otre),
          ],
        ),
        SyllableTarget(
          id: 'ba_madd',
          display: 'با',
          latinHint: 'Be + Elif',
          steps: [
            CollectToken.letter(_letter('be')),
            CollectToken.madd('ا'),
          ],
        ),
        SyllableTarget(
          id: 'ta_ustun',
          display: 'تَ',
          latinHint: 'Te + Üstün',
          steps: [
            CollectToken.letter(_letter('te')),
            CollectToken.vowel(VowelCatalog.ustun),
          ],
        ),
        SyllableTarget(
          id: 'ti_esre',
          display: 'تِ',
          latinHint: 'Te + Esre',
          steps: [
            CollectToken.letter(_letter('te')),
            CollectToken.vowel(VowelCatalog.esre),
          ],
        ),
        SyllableTarget(
          id: 'mim_ustun',
          display: 'مَ',
          latinHint: 'Mim + Üstün',
          steps: [
            CollectToken.letter(_letter('mim')),
            CollectToken.vowel(VowelCatalog.ustun),
          ],
        ),
        SyllableTarget(
          id: 'nun_otre',
          display: 'نُ',
          latinHint: 'Nun + Ötre',
          steps: [
            CollectToken.letter(_letter('nun')),
            CollectToken.vowel(VowelCatalog.otre),
          ],
        ),
        SyllableTarget(
          id: 'lam_esre',
          display: 'لِ',
          latinHint: 'Lam + Esre',
          steps: [
            CollectToken.letter(_letter('lam')),
            CollectToken.vowel(VowelCatalog.esre),
          ],
        ),
        SyllableTarget(
          id: 'sin_ustun',
          display: 'سَ',
          latinHint: 'Sin + Üstün',
          steps: [
            CollectToken.letter(_letter('sin')),
            CollectToken.vowel(VowelCatalog.ustun),
          ],
        ),
        SyllableTarget(
          id: 'kaf_otre',
          display: 'قُ',
          latinHint: 'Kaf + Ötre',
          steps: [
            CollectToken.letter(_letter('kaf')),
            CollectToken.vowel(VowelCatalog.otre),
          ],
        ),
        SyllableTarget(
          id: 'dal_madd',
          display: 'دا',
          latinHint: 'Dal + Elif',
          steps: [
            CollectToken.letter(_letter('dal')),
            CollectToken.madd('ا'),
          ],
        ),
      ];
}

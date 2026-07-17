import 'package:flutter/foundation.dart';

/// Bir ayet: Arapça metin + Türkçe okunuş + kısa meal.
@immutable
class SurahAyah {
  const SurahAyah({
    required this.number,
    required this.arabic,
    required this.transliteration,
    required this.meaning,
  });

  final int number;
  final String arabic;

  /// Türkçe okunuş (transliterasyon).
  final String transliteration;

  /// Kısa Türkçe meal.
  final String meaning;
}

/// Kısa bir sure.
@immutable
class Surah {
  const Surah({
    required this.id,
    required this.name,
    required this.arabicName,
    required this.emoji,
    required this.subtitle,
    required this.ayat,
  });

  final String id;
  final String name;
  final String arabicName;
  final String emoji;

  /// Çocuk dostu kısa açıklama.
  final String subtitle;

  final List<SurahAyah> ayat;

  int get ayahCount => ayat.length;
}

/// 5 kısa surenin veritabanı — kilit açma sırasıyla.
abstract final class SurahDatabase {
  static const List<Surah> all = [
    fatiha,
    ihlas,
    felak,
    nas,
    kevser,
  ];

  static Surah? byId(String id) {
    for (final s in all) {
      if (s.id == id) return s;
    }
    return null;
  }

  static const fatiha = Surah(
    id: 'fatiha',
    name: 'Fâtiha Suresi',
    arabicName: 'الفاتحة',
    emoji: '🌅',
    subtitle: 'Kur\'an\'ın açılışı — 7 ayet',
    ayat: [
      SurahAyah(
        number: 1,
        arabic: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
        transliteration: 'Bismillâhirrahmânirrahîm',
        meaning: 'Rahmân ve Rahîm olan Allah\'ın adıyla.',
      ),
      SurahAyah(
        number: 2,
        arabic: 'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
        transliteration: 'Elhamdü lillâhi rabbil âlemîn',
        meaning: 'Hamd, âlemlerin Rabbi Allah\'a mahsustur.',
      ),
      SurahAyah(
        number: 3,
        arabic: 'الرَّحْمَٰنِ الرَّحِيمِ',
        transliteration: 'Errahmânir rahîm',
        meaning: 'O, Rahmân\'dır ve Rahîm\'dir.',
      ),
      SurahAyah(
        number: 4,
        arabic: 'مَالِكِ يَوْمِ الدِّينِ',
        transliteration: 'Mâliki yevmiddîn',
        meaning: 'Hesap gününün sahibidir.',
      ),
      SurahAyah(
        number: 5,
        arabic: 'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ',
        transliteration: 'İyyâke na\'büdü ve iyyâke neste\'în',
        meaning: 'Yalnız sana kulluk eder, yalnız senden yardım isteriz.',
      ),
      SurahAyah(
        number: 6,
        arabic: 'اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ',
        transliteration: 'İhdinas sırâtal müstakîm',
        meaning: 'Bizi doğru yola ilet.',
      ),
      SurahAyah(
        number: 7,
        arabic:
            'صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ',
        transliteration:
            'Sırâtallezîne en\'amte aleyhim ğayril mağdûbi aleyhim ve leddâllîn',
        meaning:
            'Nimet verdiklerinin yoluna; gazaba uğrayanların ve sapanların yoluna değil.',
      ),
    ],
  );

  static const ihlas = Surah(
    id: 'ihlas',
    name: 'İhlâs Suresi',
    arabicName: 'الإخلاص',
    emoji: '💛',
    subtitle: 'Allah\'ın birliği — 4 ayet',
    ayat: [
      SurahAyah(
        number: 1,
        arabic: 'قُلْ هُوَ اللَّهُ أَحَدٌ',
        transliteration: 'Kul hüvallâhü ehad',
        meaning: 'De ki: O Allah birdir.',
      ),
      SurahAyah(
        number: 2,
        arabic: 'اللَّهُ الصَّمَدُ',
        transliteration: 'Allâhüs samed',
        meaning: 'Allah Samed\'dir; her şey O\'na muhtaçtır.',
      ),
      SurahAyah(
        number: 3,
        arabic: 'لَمْ يَلِدْ وَلَمْ يُولَدْ',
        transliteration: 'Lem yelid ve lem yûled',
        meaning: 'O doğurmamıştır ve doğurulmamıştır.',
      ),
      SurahAyah(
        number: 4,
        arabic: 'وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ',
        transliteration: 'Ve lem yekün lehû küfüven ehad',
        meaning: 'Hiçbir şey O\'na denk değildir.',
      ),
    ],
  );

  static const felak = Surah(
    id: 'felak',
    name: 'Felak Suresi',
    arabicName: 'الفلق',
    emoji: '🌄',
    subtitle: 'Sabahın Rabbine sığınma — 5 ayet',
    ayat: [
      SurahAyah(
        number: 1,
        arabic: 'قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ',
        transliteration: 'Kul e\'ûzü birabbil felak',
        meaning: 'De ki: Sabahın Rabbine sığınırım.',
      ),
      SurahAyah(
        number: 2,
        arabic: 'مِنْ شَرِّ مَا خَلَقَ',
        transliteration: 'Min şerri mâ halak',
        meaning: 'Yarattığı şeylerin şerrinden.',
      ),
      SurahAyah(
        number: 3,
        arabic: 'وَمِنْ شَرِّ غَاسِقٍ إِذَا وَقَبَ',
        transliteration: 'Ve min şerri ğâsikın izâ vekab',
        meaning: 'Karanlığı çöktüğünde gecenin şerrinden.',
      ),
      SurahAyah(
        number: 4,
        arabic: 'وَمِنْ شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ',
        transliteration: 'Ve min şerrin neffâsâti fil ukad',
        meaning: 'Düğümlere üfleyenlerin şerrinden.',
      ),
      SurahAyah(
        number: 5,
        arabic: 'وَمِنْ شَرِّ حَاسِدٍ إِذَا حَسَدَ',
        transliteration: 'Ve min şerri hâsidin izâ hased',
        meaning: 'Haset ettiği zaman hasetçinin şerrinden.',
      ),
    ],
  );

  static const nas = Surah(
    id: 'nas',
    name: 'Nâs Suresi',
    arabicName: 'الناس',
    emoji: '🌟',
    subtitle: 'İnsanların Rabbine sığınma — 6 ayet',
    ayat: [
      SurahAyah(
        number: 1,
        arabic: 'قُلْ أَعُوذُ بِرَبِّ النَّاسِ',
        transliteration: 'Kul e\'ûzü birabbin nâs',
        meaning: 'De ki: İnsanların Rabbine sığınırım.',
      ),
      SurahAyah(
        number: 2,
        arabic: 'مَلِكِ النَّاسِ',
        transliteration: 'Melikin nâs',
        meaning: 'İnsanların hükümdarına.',
      ),
      SurahAyah(
        number: 3,
        arabic: 'إِلَٰهِ النَّاسِ',
        transliteration: 'İlâhin nâs',
        meaning: 'İnsanların ilâhına.',
      ),
      SurahAyah(
        number: 4,
        arabic: 'مِنْ شَرِّ الْوَسْوَاسِ الْخَنَّاسِ',
        transliteration: 'Min şerril vesvâsil hannâs',
        meaning: 'Sinsi vesvesecinin şerrinden.',
      ),
      SurahAyah(
        number: 5,
        arabic: 'الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ',
        transliteration: 'Ellezî yüvesvisü fî sudûrin nâs',
        meaning: 'O, insanların kalplerine vesvese verir.',
      ),
      SurahAyah(
        number: 6,
        arabic: 'مِنَ الْجِنَّةِ وَالنَّاسِ',
        transliteration: 'Minel cinneti ven nâs',
        meaning: 'Cinlerden ve insanlardan.',
      ),
    ],
  );

  static const kevser = Surah(
    id: 'kevser',
    name: 'Kevser Suresi',
    arabicName: 'الكوثر',
    emoji: '🎁',
    subtitle: 'Kur\'an\'ın en kısa suresi — 3 ayet',
    ayat: [
      SurahAyah(
        number: 1,
        arabic: 'إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ',
        transliteration: 'İnnâ a\'taynâkel kevser',
        meaning: 'Şüphesiz biz sana Kevser\'i verdik.',
      ),
      SurahAyah(
        number: 2,
        arabic: 'فَصَلِّ لِرَبِّكَ وَانْحَرْ',
        transliteration: 'Fesalli lirabbike venhar',
        meaning: 'Öyleyse Rabbin için namaz kıl ve kurban kes.',
      ),
      SurahAyah(
        number: 3,
        arabic: 'إِنَّ شَانِئَكَ هُوَ الْأَبْتَرُ',
        transliteration: 'İnne şânieke hüvel ebter',
        meaning: 'Asıl sonu kesik olan, sana kin besleyendir.',
      ),
    ],
  );
}

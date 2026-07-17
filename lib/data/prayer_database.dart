import 'package:flutter/foundation.dart';

/// Namaz duası: Arapça + okunuş + meal.
@immutable
class PrayerDua {
  const PrayerDua({
    required this.id,
    required this.title,
    required this.arabic,
    required this.transliteration,
    required this.meaning,
    required this.emoji,
  });

  final String id;
  final String title;
  final String arabic;
  final String transliteration;
  final String meaning;
  final String emoji;
}

/// Namaz kılınış adımı.
@immutable
class PrayerStep {
  const PrayerStep({
    required this.id,
    required this.title,
    required this.description,
    required this.imageAsset,
    required this.order,
  });

  final String id;
  final String title;
  final String description;
  final String imageAsset;
  final int order;
}

abstract final class PrayerDatabase {
  static const List<PrayerDua> duas = [
    PrayerDua(
      id: 'subhaneke',
      title: 'Sübhaneke',
      arabic: 'سُبْحَانَكَ اللَّهُمَّ وَبِحَمْدِكَ وَتَبَارَكَ اسْمُكَ وَتَعَالَى جَدُّكَ وَلَا إِلَهَ غَيْرُكَ',
      transliteration:
          'Sübhânekellâhümme ve bihamdik ve tebârakesmük ve teâlâ ceddük ve lâ ilâhe ğayruk',
      meaning:
          'Allah\'ım! Seni tüm eksikliklerden tenzih eder, sana hamd ederim. Senin adın mübarektir, şanın yücedir. Senden başka ilah yoktur.',
      emoji: '✨',
    ),
    PrayerDua(
      id: 'ettehiyyatu',
      title: 'Ettehiyyatü',
      arabic: 'التَّحِيَّاتُ لِلَّهِ وَالصَّلَوَاتُ وَالطَّيِّبَاتُ...',
      transliteration:
          'Ettehiyyâtü lillâhi vessalevâtü vettayyibât. Esselâmü aleyke eyyühen-nebiyyü ve rahmetullâhi ve berakâtüh. Esselâmü aleynâ ve alâ ibâdillâhis-sâlihîn. Eşhedü en lâ ilâhe illallâh ve eşhedü enne Muhammeden abdühû ve rasûlüh.',
      meaning:
          'Bütün övgüler, dualar ve güzel sözler Allah\'adır. Ey Peygamber, Allah\'ın selamı, rahmeti ve bereketi üzerine olsun. Selam bizim ve salih kullar üzerinedir. Allah\'tan başka ilah olmadığına ve Muhammed\'in O\'nun kulu ve elçisi olduğuna şahitlik ederim.',
      emoji: '🕊️',
    ),
    PrayerDua(
      id: 'salli',
      title: 'Allahümme Salli',
      arabic: 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ',
      transliteration:
          'Allâhümme salli alâ Muhammedin ve alâ âli Muhammed',
      meaning:
          'Allah\'ım! Muhammed\'e ve Muhammed\'in ailesine salât eyle (rahmetini gönder).',
      emoji: '💚',
    ),
    PrayerDua(
      id: 'barik',
      title: 'Allahümme Barik',
      arabic: 'اللَّهُمَّ بَارِكْ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ',
      transliteration:
          'Allâhümme bârik alâ Muhammedin ve alâ âli Muhammed',
      meaning:
          'Allah\'ım! Muhammed\'e ve Muhammed\'in ailesine bereket ver.',
      emoji: '🌟',
    ),
    PrayerDua(
      id: 'rabbena',
      title: 'Rabbenâ',
      arabic: 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
      transliteration:
          'Rabbenâ âtinâ fid-dünyâ haseneten ve fil-âhirati haseneten ve kınâ azâben-nâr',
      meaning:
          'Rabbimiz! Bize dünyada da iyilik ver, ahirette de iyilik ver ve bizi ateş azabından koru.',
      emoji: '🤲',
    ),
  ];

  static const List<PrayerStep> steps = [
    PrayerStep(
      id: 'niyet',
      title: 'Niyet',
      description: 'Kalbimizden hangi namazı kılacağımızı niyet ederiz.',
      imageAsset: 'assets/images/namaz_00_niyet.png',
      order: 0,
    ),
    PrayerStep(
      id: 'tekbir',
      title: 'İftitah Tekbiri',
      description: 'Ellerimizi kulak hizasına kaldırıp «Allahu Ekber» deriz.',
      imageAsset: 'assets/images/namaz_01_tekbir.png',
      order: 1,
    ),
    PrayerStep(
      id: 'kiyam',
      title: 'Kıyam',
      description: 'Ayakta dururuz; Fâtiha ve bir sure okuruz.',
      imageAsset: 'assets/images/namaz_02_kiyam.png',
      order: 2,
    ),
    PrayerStep(
      id: 'ruku',
      title: 'Rükû',
      description: 'Eğilerek «Sübhâne rabbiyel azîm» deriz.',
      imageAsset: 'assets/images/namaz_03_ruku.png',
      order: 3,
    ),
    PrayerStep(
      id: 'secde',
      title: 'Secde',
      description: 'Alnımızı yere koyar, «Sübhâne rabbiyel a\'lâ» deriz.',
      imageAsset: 'assets/images/namaz_04_secde.png',
      order: 4,
    ),
    PrayerStep(
      id: 'oturus',
      title: 'Oturuş',
      description: 'Diz üstü otururuz; Ettehiyyatü ve duaları okuruz.',
      imageAsset: 'assets/images/namaz_05_oturus.png',
      order: 5,
    ),
    PrayerStep(
      id: 'selam',
      title: 'Selam',
      description: 'Önce sağa, sonra sola «Esselâmü aleyküm» deriz.',
      imageAsset: 'assets/images/namaz_06_selam.png',
      order: 6,
    ),
  ];
}

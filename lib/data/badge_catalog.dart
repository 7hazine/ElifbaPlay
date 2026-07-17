import 'package:flutter/foundation.dart';

import '../controllers/learn_controller.dart';
import '../controllers/score_controller.dart';
import '../controllers/streak_controller.dart';
import 'letter_database.dart';

/// Rozet koşullarını değerlendirmek için anlık durum fotoğrafı.
@immutable
class BadgeCheckInput {
  const BadgeCheckInput({
    required this.score,
    required this.learn,
    required this.streak,
    this.surahCompletedCount = 0,
  });

  final ScoreState score;
  final LearnState learn;
  final StreakState streak;

  /// Tamamlanan (en az 1 yıldızlı) sure sayısı.
  final int surahCompletedCount;

  int get totalGamePlays =>
      score.playsByGame.values.fold(0, (sum, v) => sum + v);
}

/// Tek bir rozet tanımı.
@immutable
class Badge {
  const Badge({
    required this.id,
    required this.name,
    required this.description,
    required this.emoji,
    required this.conditionText,
    required this.condition,
  });

  final String id;
  final String name;
  final String description;
  final String emoji;

  /// Kullanıcıya gösterilen koşul açıklaması.
  final String conditionText;

  final bool Function(BadgeCheckInput input) condition;
}

/// Tüm rozetlerin kataloğu.
abstract final class BadgeCatalog {
  static final List<Badge> all = [
    Badge(
      id: 'ilk_adim',
      name: 'İlk Adım',
      description: 'Elifba yolculuğun başladı!',
      emoji: '🐣',
      conditionText: 'İlk dersini tamamla',
      condition: (i) => i.learn.starsByLesson.isNotEmpty,
    ),
    Badge(
      id: 'atesli_3',
      name: 'Ateşli 3',
      description: 'Üst üste 3 gün çalıştın!',
      emoji: '🔥',
      conditionText: '3 gün seri yap',
      condition: (i) => i.streak.bestStreak >= 3,
    ),
    Badge(
      id: 'haftalik_kahraman',
      name: 'Haftalık Kahraman',
      description: 'Tam bir hafta hiç ara vermedin!',
      emoji: '🏆',
      conditionText: '7 gün seri yap',
      condition: (i) => i.streak.bestStreak >= 7,
    ),
    Badge(
      id: 'yildiz_avcisi',
      name: 'Yıldız Avcısı',
      description: 'Gökyüzü senin yıldızlarınla doldu!',
      emoji: '⭐',
      conditionText: '25 yıldız topla',
      condition: (i) => i.score.stars >= 25,
    ),
    Badge(
      id: 'yildiz_yagmuru',
      name: 'Yıldız Yağmuru',
      description: 'Yıldızlar yağmur gibi yağıyor!',
      emoji: '🌟',
      conditionText: '100 yıldız topla',
      condition: (i) => i.score.stars >= 100,
    ),
    Badge(
      id: 'harf_ustasi',
      name: 'Harf Ustası',
      description: 'Bütün harfleri dinledin, kulakların şenlendi!',
      emoji: '📖',
      conditionText: 'Tüm harfleri dinle',
      condition: (i) => i.score.lettersHeard.length >= LetterDatabase.all.length,
    ),
    Badge(
      id: 'oyuncu',
      name: 'Oyuncu',
      description: 'Oyun oynayarak öğrenmenin tadını çıkarıyorsun!',
      emoji: '🎮',
      conditionText: '10 oyun oturumu tamamla',
      condition: (i) => i.totalGamePlays >= 10,
    ),
    Badge(
      id: 'seviye_5',
      name: 'Seviye 5',
      description: 'XP topladıkça büyüyorsun!',
      emoji: '🚀',
      conditionText: 'Seviye 5\'e ulaş',
      condition: (i) => i.score.level >= 5,
    ),
    Badge(
      id: 'bilge_baykus',
      name: 'Bilge Baykuş',
      description: 'Hüdhüd seninle gurur duyuyor!',
      emoji: '🦉',
      conditionText: 'Seviye 10\'a ulaş',
      condition: (i) => i.score.level >= 10,
    ),
    Badge(
      id: 'mukemmeliyetci',
      name: 'Mükemmeliyetçi',
      description: 'Tam puanlı dersler senin işin!',
      emoji: '💎',
      conditionText: '5 dersi 3 yıldızla bitir',
      condition: (i) =>
          i.learn.starsByLesson.values.where((s) => s >= 3).length >= 5,
    ),
    Badge(
      id: 'ilk_surem',
      name: 'İlk Surem',
      description: 'İlk sureni öğrendin, ne güzel!',
      emoji: '🕌',
      conditionText: 'İlk sureni tamamla',
      condition: (i) => i.surahCompletedCount >= 1,
    ),
    Badge(
      id: 'sure_yildizi',
      name: 'Sure Yıldızı',
      description: 'Beş sureyi de öğrendin, maşallah!',
      emoji: '🌙',
      conditionText: '5 sureyi tamamla',
      condition: (i) => i.surahCompletedCount >= 5,
    ),
  ];

  static Badge? byId(String id) {
    for (final b in all) {
      if (b.id == id) return b;
    }
    return null;
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/badge_controller.dart';
import '../../controllers/score_controller.dart';
import '../../controllers/streak_controller.dart';
import '../../controllers/surah_controller.dart';
import '../../core/theme/game_palette.dart';
import '../../data/badge_catalog.dart';
import '../../widgets/daily_quest_card.dart';
import '../../widgets/mascot.dart';
import '../parent/parent_gate_screen.dart';
import 'badges_screen.dart';

/// Profil: maskot + seri alevi + XP/seviye/yıldız + rozet özeti.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final streak = ref.watch(streakProvider);
    final score = ref.watch(scoreProvider);
    final badgeState = ref.watch(badgeProvider);
    final surahState = ref.watch(surahProvider);

    final totalBadges = BadgeCatalog.all.length;
    final earnedBadges = badgeState.earnedCount;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black87,
        title: const Text(
          'Profilim',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ParentGateScreen()),
              );
            },
            child: Text(
              'Ebeveyn',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 12,
                color: Colors.black.withOpacity(0.35),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          const DailyQuestCard(),
          const SizedBox(height: 14),
          Center(
            child: Mascot(
              size: 110,
              excited: streak.isActiveToday,
              message: streak.isActiveToday
                  ? 'Bugün de çalıştın, harikasın!'
                  : 'Bugün de birlikte öğrenelim mi?',
            ),
          ),
          const SizedBox(height: 16),
          // Seri kartı
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFF7043), Color(0xFFFF9F43)],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFF7043).withOpacity(0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Text(
                  '🔥',
                  style: TextStyle(
                    fontSize: 44,
                    color: Colors.white
                        .withOpacity(streak.currentStreak > 0 ? 1 : 0.4),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${streak.currentStreak} gün seri',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 22,
                        ),
                      ),
                      Text(
                        streak.isActiveToday
                            ? 'Bugün tamam! Yarın da bekleriz 🌞'
                            : 'Bugün bir ders yap, alev sönmesin!',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.92),
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'REKOR',
                        style: TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w900,
                          fontSize: 10,
                        ),
                      ),
                      Text(
                        '${streak.bestStreak}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // İstatistikler
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  emoji: '⚡',
                  value: '${score.totalScore}',
                  label: 'Toplam XP',
                  color: const Color(0xFF5B8CFF),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  emoji: '🚀',
                  value: '${score.level}',
                  label: 'Seviye',
                  color: const Color(0xFF8E7CC3),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  emoji: '⭐',
                  value: '${score.stars}',
                  label: 'Yıldız',
                  color: const Color(0xFFFFB300),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  emoji: '📖',
                  value: '${surahState.completedCount}',
                  label: 'Tamamlanan Sure',
                  color: const Color(0xFF00A8A8),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  emoji: '🏅',
                  value: '$earnedBadges / $totalBadges',
                  label: 'Rozet',
                  color: const Color(0xFFFF9F43),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Rozet koleksiyonu butonu
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const BadgesScreen()),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: GamePalette.accentGold,
                    width: 2,
                  ),
                ),
                child: Row(
                  children: [
                    const Text('🏅', style: TextStyle(fontSize: 30)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Rozet Koleksiyonum',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            '$earnedBadges rozet kazandın, '
                            '${totalBadges - earnedBadges} rozet seni bekliyor',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                              color: Colors.black.withOpacity(0.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.black.withOpacity(0.4),
                      size: 28,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.emoji,
    required this.value,
    required this.label,
    required this.color,
  });

  final String emoji;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.35), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.12),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 18,
              color: Color.lerp(color, Colors.black, 0.25),
            ),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 11,
              color: Colors.black.withOpacity(0.5),
            ),
          ),
        ],
      ),
    );
  }
}

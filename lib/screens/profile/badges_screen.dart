import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/badge_controller.dart';
import '../../controllers/learn_controller.dart';
import '../../controllers/score_controller.dart';
import '../../controllers/streak_controller.dart';
import '../../controllers/surah_controller.dart';
import '../../core/theme/game_palette.dart';
import '../../data/badge_catalog.dart';
import '../../services/audio_service.dart';
import '../../widgets/celebration_rain.dart';

/// Rozet koleksiyonu — kazanılanlar renkli, kalanlar kilitli gri.
class BadgesScreen extends ConsumerStatefulWidget {
  const BadgesScreen({super.key});

  @override
  ConsumerState<BadgesScreen> createState() => _BadgesScreenState();
}

class _BadgesScreenState extends ConsumerState<BadgesScreen> {
  @override
  void initState() {
    super.initState();
    // Ekran açılınca bekleyen rozetleri kontrol et; yeni varsa kutla.
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkNew());
  }

  Future<void> _checkNew() async {
    final newly = ref.read(badgeProvider.notifier).checkAndAward(
          BadgeCheckInput(
            score: ref.read(scoreProvider),
            learn: ref.read(learnProvider),
            streak: ref.read(streakProvider),
            surahCompletedCount: ref.read(surahProvider).completedCount,
          ),
        );
    if (newly.isEmpty || !mounted) return;
    CelebrationRain.show(context, count: 28);
    await ref.read(audioServiceProvider).playReward();
    if (!mounted) return;
    final names = newly.map((b) => '${b.emoji} ${b.name}').join(', ');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF27AE60),
        content: Text(
          'Yeni rozet: $names',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final badgeState = ref.watch(badgeProvider);
    final all = BadgeCatalog.all;
    final earnedCount = all.where((b) => badgeState.isEarned(b.id)).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black87,
        title: const Text(
          'Rozet Koleksiyonum',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFB74D), Color(0xFFFF9F43)],
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF9F43).withOpacity(0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Text('🏅', style: TextStyle(fontSize: 34)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$earnedCount / ${all.length} rozet',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          earnedCount == all.length
                              ? 'Hepsini topladın, muhteşemsin!'
                              : 'Çalışmaya devam et, hepsi senin olacak!',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 180,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.82,
              ),
              itemCount: all.length,
              itemBuilder: (context, i) {
                final badge = all[i];
                final earned = badgeState.isEarned(badge.id);
                return _BadgeCard(
                  badge: badge,
                  earned: earned,
                  earnedDate: badgeState.earnedDate(badge.id),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({
    required this.badge,
    required this.earned,
    required this.earnedDate,
  });

  final Badge badge;
  final bool earned;
  final String? earnedDate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: earned ? Colors.white : const Color(0xFFEDEFF4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: earned
              ? GamePalette.accentGold
              : Colors.black.withOpacity(0.08),
          width: 2,
        ),
        boxShadow: earned
            ? [
                BoxShadow(
                  color: GamePalette.accentGold.withOpacity(0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: earned
                      ? const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFFFF3CE), Color(0xFFFFE082)],
                        )
                      : null,
                  color: earned ? null : Colors.black.withOpacity(0.06),
                ),
                alignment: Alignment.center,
                child: Opacity(
                  opacity: earned ? 1 : 0.35,
                  child: Text(
                    badge.emoji,
                    style: const TextStyle(fontSize: 30),
                  ),
                ),
              ),
              if (!earned)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Color(0xFFB9BFCC),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            badge.name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 13,
              color: earned ? Colors.black87 : Colors.black45,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            earned ? badge.description : badge.conditionText,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 10.5,
              color: earned
                  ? Colors.black.withOpacity(0.55)
                  : Colors.black.withOpacity(0.4),
            ),
          ),
          if (earned && earnedDate != null) ...[
            const SizedBox(height: 3),
            Text(
              earnedDate!,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 9.5,
                color: const Color(0xFFB8860B).withOpacity(0.8),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

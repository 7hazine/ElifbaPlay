import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/energy_controller.dart';
import '../../controllers/score_controller.dart';
import '../../core/theme/game_palette.dart';
import '../../widgets/daily_quest_card.dart';
import '../../widgets/game_over_dialog.dart';
import '../../widgets/mascot.dart';
import 'bubble_pop/bubble_pop_screen.dart';
import 'fruit_catch/fruit_catch_screen.dart';
import 'letter_3d_runner/letter_3d_runner_screen.dart';
import 'letter_flappy/letter_flappy_screen.dart';
import 'letter_match3/letter_match3_screen.dart';
import 'letter_quest/letter_quest_screen.dart';
import 'letter_rhythm/letter_rhythm_screen.dart';
import 'letter_runner/letter_runner_screen.dart';
import 'mole_whack/mole_whack_screen.dart';

Future<void> _openGame(
  BuildContext context,
  WidgetRef ref,
  WidgetBuilder builder,
) async {
  if (!ref.read(energyProvider).canPlay) {
    await showEnergyEmptyDialog(context, ref);
    return;
  }
  if (!context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute(builder: builder));
}

/// Açılış hub — yalnızca güçlü / polished oyunlar (max ~9 kart).
class GamesHubScreen extends ConsumerWidget {
  const GamesHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final score = ref.watch(scoreProvider);
    final energy = ref.watch(energyProvider);

    final featured = _GameDef(
      id: GameIds.letter3dRunner,
      title: '3D Hece Koşusu',
      subtitle: 'Gerçek 3D · 3 şerit · hece topla',
      icon: Icons.view_in_ar_rounded,
      gradient: const [Color(0xFF5B8CFF), Color(0xFF00BCD4)],
      builder: (_) => const Letter3dRunnerScreen(),
      badge: 'YENİ · 3D · MACERA',
      image: 'assets/images/game_3d_runner.png',
    );

    // Premium grid — çocuk ilk ekranda sadece güçlü oyunları görsün.
    final games = <_GameDef>[
      featured,
      _GameDef(
        id: GameIds.letterRunner,
        title: 'Harf Koşusu',
        subtitle: 'Perspektif şerit · combo · dalga',
        icon: Icons.directions_run_rounded,
        gradient: const [Color(0xFFFF9F43), Color(0xFFFF6B9D)],
        builder: (_) => const LetterRunnerScreen(),
        badge: 'KOŞU',
        image: 'assets/images/game_runner.png',
      ),
      _GameDef(
        id: GameIds.letterQuest,
        title: 'Hece Avı',
        subtitle: 'Zaman baskısı · dalga · sırayla topla',
        icon: Icons.explore_rounded,
        gradient: const [Color(0xFF00BCD4), Color(0xFF26A69A)],
        builder: (_) => const LetterQuestScreen(),
        badge: 'MACERA',
        image: 'assets/images/game_quest_pro.png',
      ),
      _GameDef(
        id: GameIds.moleWhack,
        title: 'Köstebek Harf',
        subtitle: 'Hızlı refleks · bounce · dalga',
        icon: Icons.sports_esports_rounded,
        gradient: const [Color(0xFF7CFF6B), Color(0xFF2ECB70)],
        builder: (_) => const MoleWhackScreen(),
        badge: 'TEMPO',
        image: 'assets/images/game_mole.png',
      ),
      _GameDef(
        id: GameIds.letterRhythm,
        title: 'Ritmik Harf',
        subtitle: 'Tempo ile hedef harfe dokun',
        icon: Icons.music_note_rounded,
        gradient: const [Color(0xFF5C6BC0), Color(0xFFAB47BC)],
        builder: (_) => const LetterRhythmScreen(),
        image: 'assets/images/game_rhythm.png',
      ),
      _GameDef(
        id: GameIds.letterMatch3,
        title: 'Harf Eşle',
        subtitle: '3\'lü eşleştir · combo zinciri',
        icon: Icons.grid_on_rounded,
        gradient: const [Color(0xFFFF9F43), Color(0xFFFF6B9D)],
        builder: (_) => const LetterMatch3Screen(),
        image: 'assets/images/game_match3.png',
      ),
      _GameDef(
        id: GameIds.letterFlappy,
        title: 'Harf Uçuşu',
        subtitle: 'Dokunarak uç · boşluktan geç',
        icon: Icons.flight_rounded,
        gradient: const [Color(0xFF4DE1FF), Color(0xFF5B8CFF)],
        builder: (_) => const LetterFlappyScreen(),
        image: 'assets/images/game_flappy.png',
      ),
      _GameDef(
        id: GameIds.bubblePop,
        title: 'Balon Avı',
        subtitle: 'Hedef harfin balonunu patlat',
        icon: Icons.bubble_chart_rounded,
        gradient: const [Color(0xFF4DE1FF), Color(0xFFB388FF)],
        builder: (_) => const BubblePopScreen(),
        image: 'assets/images/game_bubbles.png',
      ),
      _GameDef(
        id: GameIds.fruitCatch,
        title: 'Meyve Sepeti',
        subtitle: 'Harekeyi doğru sepete bırak',
        icon: Icons.spa_rounded,
        gradient: const [Color(0xFFFF9F43), Color(0xFFFF6B9D)],
        builder: (_) => const FruitCatchScreen(),
        image: 'assets/images/game_fruits.png',
      ),
    ];

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF0F3FF), Color(0xFFFFF8F0)],
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          _GreetingHeader(score: score, energy: energy),
          const SizedBox(height: 12),
          const DailyQuestCard(),
          const SizedBox(height: 14),
          _HeroBanner(gameCount: games.length),
          const SizedBox(height: 18),
          Row(
            children: [
              const Text(
                'Öne Çıkan',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20),
              ),
              const SizedBox(width: 8),
              Icon(Icons.view_in_ar_rounded,
                  color: Colors.blue.shade600, size: 22),
            ],
          ),
          const SizedBox(height: 10),
          _FeaturedCard(
            game: featured,
            best: score.bestOf(featured.id),
          ),
          const SizedBox(height: 18),
          const Text(
            'Arena',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20),
          ),
          const SizedBox(height: 4),
          Text(
            '${games.length - 1} güçlü oyun · skor · combo · 3 hak',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: GamePalette.bgTop.withOpacity(0.55),
            ),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: games.length - 1,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 240,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.92,
            ),
            itemBuilder: (context, i) {
              final g = games[i + 1];
              return g.image != null
                  ? _ImageGameTile(game: g, best: score.bestOf(g.id))
                  : _GameTile(game: g, best: score.bestOf(g.id));
            },
          ),
        ],
      ),
    );
  }
}

class _GreetingHeader extends StatelessWidget {
  const _GreetingHeader({required this.score, required this.energy});
  final ScoreState score;
  final EnergyState energy;

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Günaydın!';
    if (h < 18) return 'Merhaba!';
    return 'İyi akşamlar!';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          const Mascot(size: 68),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _greeting,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Bugün ne oynayalım? Lv ${score.level} · ${score.totalScore} XP',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: Colors.black.withOpacity(0.5),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ...List.generate(
                      EnergyState.maxHearts,
                      (i) => Icon(
                        i < energy.hearts
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: GamePalette.accentPink,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: GamePalette.accentCyan.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.bolt_rounded,
                              size: 14, color: Color(0xFF00A6C9)),
                          const SizedBox(width: 2),
                          Text(
                            '${energy.remainingMinutes} dk',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                              color: Color(0xFF00A6C9),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.gameCount});
  final int gameCount;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: SizedBox(
        height: 170,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/game_hero.png',
              fit: BoxFit.cover,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.62),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Text(
                    'Oyun Arenası',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 26,
                    ),
                  ),
                  Text(
                    '$gameCount premium oyun · gerçek 3D dahil',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedCard extends ConsumerWidget {
  const _FeaturedCard({required this.game, required this.best});
  final _GameDef game;
  final int best;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => _openGame(context, ref, game.builder),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            height: 168,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (game.image != null)
                  Image.asset(game.image!, fit: BoxFit.cover)
                else
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: game.gradient),
                    ),
                  ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.1),
                        Colors.black.withOpacity(0.68),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (game.badge != null)
                              Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: GamePalette.accentGold,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  game.badge!,
                                  style: const TextStyle(
                                    color: Colors.black87,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 10,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ),
                            Text(
                              game.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 24,
                              ),
                            ),
                            Text(
                              game.subtitle,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.9),
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'BEST',
                            style: TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w800,
                              fontSize: 10,
                            ),
                          ),
                          Text(
                            '$best',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 22,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ImageGameTile extends ConsumerWidget {
  const _ImageGameTile({required this.game, required this.best});
  final _GameDef game;
  final int best;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _openGame(context, ref, game.builder),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(game.image!, fit: BoxFit.cover),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.72),
                    ],
                  ),
                ),
              ),
              if (game.badge != null)
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: GamePalette.accentGold,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      game.badge!,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 9,
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      game.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      game.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.emoji_events_rounded,
                            size: 14, color: GamePalette.accentGold),
                        const SizedBox(width: 4),
                        Text(
                          'Best $best',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GameTile extends ConsumerWidget {
  const _GameTile({required this.game, required this.best});
  final _GameDef game;
  final int best;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _openGame(context, ref, game.builder),
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: game.gradient),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(game.icon, color: Colors.white, size: 24),
                ),
                const Spacer(),
                Text(
                  game.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  game.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                    color: Colors.black.withOpacity(0.45),
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.emoji_events_rounded,
                        size: 14, color: game.gradient.first),
                    const SizedBox(width: 4),
                    Text(
                      'Best $best',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        color: game.gradient.first,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GameDef {
  const _GameDef({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.builder,
    this.badge,
    this.image,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> gradient;
  final WidgetBuilder builder;
  final String? badge;
  final String? image;
}

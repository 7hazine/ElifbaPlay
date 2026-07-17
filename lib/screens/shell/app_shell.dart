import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/daily_quest_controller.dart';
import '../../controllers/energy_controller.dart';
import '../../controllers/parent_settings_controller.dart';
import '../../controllers/score_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/game_palette.dart';
import '../../services/audio_service.dart';
import '../../widgets/animated_sky.dart';
import '../din/din_bilgisi_hub_screen.dart';
import '../games/games_hub_screen.dart';
import '../learn/learn_path_screen.dart';
import '../profile/profile_screen.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _index = 0;
  bool _soundSynced = false;

  // Oyunlar | Öğren | Din Bilgisi | Profil
  static const _pages = [
    GamesHubScreen(),
    LearnPathScreen(),
    DinBilgisiHubScreen(),
    ProfileScreen(),
  ];

  int _totalPlays(ScoreState s) =>
      s.playsByGame.values.fold(0, (a, b) => a + b);

  @override
  Widget build(BuildContext context) {
    final score = ref.watch(scoreProvider);
    final energy = ref.watch(energyProvider);
    final parent = ref.watch(parentSettingsProvider);

    // Ebeveyn ses ayarını AudioService'e uygula (ilk yüklemede).
    if (parent.loaded && !_soundSynced) {
      _soundSynced = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(audioServiceProvider).soundEnabled = parent.soundEnabled;
      });
    }

    // Oyun oturumu → günlük görev.
    ref.listen<ScoreState>(scoreProvider, (prev, next) {
      if (prev == null) return;
      if (_totalPlays(next) > _totalPlays(prev)) {
        ref.read(dailyQuestProvider.notifier).complete(DailyQuestKind.game);
      }
    });

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_index == 1) const AnimatedSky(),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                  child: Row(
                    children: [
                      Text(
                        'ElifbaPlay',
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.inceDeep,
                                ),
                      ),
                      const Spacer(),
                      _HudPill(
                        icon: Icons.favorite_rounded,
                        label: '${energy.hearts}',
                        color: GamePalette.accentPink,
                      ),
                      const SizedBox(width: 8),
                      _HudPill(
                        icon: Icons.bolt_rounded,
                        label: '${energy.remainingMinutes} dk',
                        color: GamePalette.accentCyan,
                      ),
                      const SizedBox(width: 8),
                      _HudPill(
                        icon: Icons.military_tech_rounded,
                        label: 'Lv ${score.level}',
                        color: GamePalette.accentPurple,
                      ),
                      const SizedBox(width: 8),
                      _HudPill(
                        icon: Icons.star_rounded,
                        label: '${score.stars}',
                        color: GamePalette.accentGold,
                      ),
                    ],
                  ),
                ),
                Expanded(child: _pages[_index]),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        backgroundColor: AppColors.white,
        indicatorColor: AppColors.softSky,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.sports_esports_rounded),
            label: 'Oyunlar',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_rounded),
            label: 'Öğren',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_rounded),
            label: 'Din Bilgisi',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

class _HudPill extends StatelessWidget {
  const _HudPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 13,
              color: color.withOpacity(0.95),
            ),
          ),
        ],
      ),
    );
  }
}

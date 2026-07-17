import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../controllers/energy_controller.dart';
import '../../../controllers/score_controller.dart';
import '../../../core/theme/arabic_text.dart';
import '../../../core/theme/game_palette.dart';
import '../../../data/syllable_targets.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/game_over_dialog.dart';
import 'letter_runner_game.dart';

/// Harf Koşusu — pseudo-3D 3 şeritli endless runner (Flame).
class LetterRunnerScreen extends ConsumerStatefulWidget {
  const LetterRunnerScreen({super.key});

  @override
  ConsumerState<LetterRunnerScreen> createState() => _LetterRunnerScreenState();
}

class _LetterRunnerScreenState extends ConsumerState<LetterRunnerScreen> {
  late final LetterRunnerGame _game;
  int _score = 0;
  int _combo = 0;
  int _comboPeak = 0;
  int _lives = 3;
  SyllableTarget? _target;
  int _stepIndex = 0;
  bool _committed = false;
  bool _ending = false;

  @override
  void initState() {
    super.initState();
    _game = LetterRunnerGame(
      onHud: ({
        required score,
        required combo,
        required lives,
        required target,
        required stepIndex,
      }) {
        if (!mounted) return;
        setState(() {
          _score = score;
          _combo = combo;
          if (combo > _comboPeak) _comboPeak = combo;
          _lives = lives;
          _target = target;
          _stepIndex = stepIndex;
        });
      },
      onMiss: () {
        ref.read(audioServiceProvider).playSoftTap();
      },
      onSyllableDone: () {
        ref.read(audioServiceProvider).playSuccess();
      },
      onNeedGameOver: () {
        _endGame();
      },
    );
  }

  void _save() {
    if (_committed) return;
    _committed = true;
    ref.read(scoreProvider.notifier).commitSession(
          gameId: GameIds.letterRunner,
          sessionScore: _score,
          starsEarned: 1 + _score ~/ 150,
          comboPeak: _comboPeak,
        );
  }

  Future<void> _endGame() async {
    if (_ending) return;
    _ending = true;
    _game.halted = true;
    _save();
    final action = await showGameOverDialog(
      context,
      ref,
      score: _score,
      title: 'Harf Koşusu Bitti!',
    );
    if (!mounted) return;
    if (action == GameOverAction.retry) {
      setState(() {
        _committed = false;
        _ending = false;
        _comboPeak = 0;
      });
      _game.resetRun();
    } else {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _save();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = _target;
    return Scaffold(
      backgroundColor: const Color(0xFF7EC8E3),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                  Expanded(
                    child: Text(
                      'Harf Koşusu',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  Text(
                    '$_score',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                      color: Color(0xFF00A6C9),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ...List.generate(
                    LetterRunnerGame.maxLives,
                    (i) => Icon(
                      i < _lives
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: GamePalette.accentPink,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
            if (target != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Text(
                        target.display,
                        style: arabicLetterStyle(fontSize: 36),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hedef hece · ${target.latinHint}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                for (var i = 0; i < target.steps.length; i++)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: i < _stepIndex
                                            ? GamePalette.accentLime
                                                .withOpacity(0.35)
                                            : i == _stepIndex
                                                ? GamePalette.accentGold
                                                    .withOpacity(0.45)
                                                : Colors.black12,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        target.steps[i].label,
                                        style: arabicLetterStyle(fontSize: 18),
                                      ),
                                    ),
                                  ),
                                if (_combo > 1)
                                  Text(
                                    '  Combo x$_combo',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFFFF6B9D),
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
            const SizedBox(height: 6),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: GameWidget(game: _game),
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(10),
              child: Text(
                'Kaydır / dokun: şerit değiştir · Doğru harfi topla, engelden kaç!',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Hub’dan açmadan önce enerji kapısı.
Future<void> openLetterRunner(BuildContext context, WidgetRef ref) async {
  if (!ref.read(energyProvider).canPlay) {
    await showEnergyEmptyDialog(context, ref);
    return;
  }
  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const LetterRunnerScreen()),
  );
}

import 'dart:async';

import 'package:confetti/confetti.dart';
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
import '../../../widgets/score_hud.dart';
import 'letter_runner_game.dart';

/// Harf Koşusu — polished pseudo-3D Flame runner (gerçek WebGL değil).
class LetterRunnerScreen extends ConsumerStatefulWidget {
  const LetterRunnerScreen({super.key});

  @override
  ConsumerState<LetterRunnerScreen> createState() => _LetterRunnerScreenState();
}

class _LetterRunnerScreenState extends ConsumerState<LetterRunnerScreen> {
  late final LetterRunnerGame _game;
  late final ConfettiController _confetti;
  int _score = 0;
  int _combo = 0;
  int _comboPeak = 0;
  int _lives = 3;
  int _wave = 1;
  SyllableTarget? _target;
  int _stepIndex = 0;
  bool _committed = false;
  bool _ending = false;
  bool _showTutorial = true;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 1));
    _game = LetterRunnerGame(
      onHud: ({
        required score,
        required combo,
        required lives,
        required wave,
        required target,
        required stepIndex,
      }) {
        if (!mounted) return;
        setState(() {
          _score = score;
          _combo = combo;
          if (combo > _comboPeak) _comboPeak = combo;
          _lives = lives;
          _wave = wave;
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
      onStreak: () {
        _confetti.play();
        ref.read(audioServiceProvider).playReward();
      },
      onNeedGameOver: () {
        _endGame();
      },
    );
    Timer(const Duration(milliseconds: 3000), () {
      if (mounted) setState(() => _showTutorial = false);
    });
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
        _showTutorial = true;
      });
      _game.resetRun();
      Timer(const Duration(milliseconds: 3000), () {
        if (mounted) setState(() => _showTutorial = false);
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _save();
    _confetti.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = _target;
    final best = ref.watch(scoreProvider).bestOf(GameIds.letterRunner);
    return Scaffold(
      backgroundColor: const Color(0xFF7EC8E3),
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 2, 12, 0),
                  child: ScoreHud(
                    score: _score,
                    best: best,
                    combo: _combo,
                    level: _wave,
                    title: 'Harf Koşusu',
                    onBack: () => Navigator.pop(context),
                  ),
                ),
                if (target != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _combo >= 3
                              ? GamePalette.accentPink
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(
                            target.display,
                            style: arabicLetterStyle(fontSize: 40),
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
                                    for (var i = 0;
                                        i < target.steps.length;
                                        i++)
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(right: 6),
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
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            target.steps[i].label,
                                            style: arabicLetterStyle(
                                                fontSize: 18),
                                          ),
                                        ),
                                      ),
                                    const Spacer(),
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
                    'Kaydır / dokun: şerit · Doğru harfi topla, çalıdan kaç!',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.topCenter,
              child: ConfettiWidget(
                confettiController: _confetti,
                blastDirectionality: BlastDirectionality.explosive,
                shouldLoop: false,
                numberOfParticles: 16,
                gravity: 0.35,
                colors: const [
                  Color(0xFFFFD54F),
                  Color(0xFF7CFF6B),
                  Color(0xFFFF6B9D),
                ],
              ),
            ),
            if (_showTutorial)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    color: Colors.black38,
                    alignment: Alignment.center,
                    child: Container(
                      margin: const EdgeInsets.all(28),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.swipe_rounded,
                              size: 44, color: Color(0xFFFF9F43)),
                          SizedBox(height: 8),
                          Text(
                            'Şerit değiştir!',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 20,
                            ),
                          ),
                          Text(
                            'Hedef hecenin harflerini topla',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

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

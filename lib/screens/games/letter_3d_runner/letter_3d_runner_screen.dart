import 'dart:async';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../controllers/energy_controller.dart';
import '../../../controllers/score_controller.dart';
import '../../../core/theme/arabic_text.dart';
import '../../../core/theme/game_palette.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/game_over_dialog.dart';
import '../../../widgets/score_hud.dart';
import 'letter_3d_frame.dart';

/// 3D Hece Koşusu — gerçek WebGL (three.js) şeritli harf koşusu.
class Letter3dRunnerScreen extends ConsumerStatefulWidget {
  const Letter3dRunnerScreen({super.key});

  @override
  ConsumerState<Letter3dRunnerScreen> createState() =>
      _Letter3dRunnerScreenState();
}

class _Letter3dRunnerScreenState extends ConsumerState<Letter3dRunnerScreen> {
  static const _viewType = 'elifba-hece-3d-runner';

  int _score = 0;
  int _combo = 0;
  int _comboPeak = 0;
  int _lives = 3;
  int _wave = 1;
  String _target = 'بَ';
  String _hint = 'Be + Üstün';
  int _step = 0;
  List<String> _steps = const ['ب', 'َ'];
  bool _committed = false;
  bool _ending = false;
  bool _showTutorial = true;
  bool _comboPop = false;
  late final ConfettiController _confetti;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 1));
    Timer(const Duration(milliseconds: 3200), () {
      if (mounted) setState(() => _showTutorial = false);
    });
  }

  @override
  void dispose() {
    _save();
    _confetti.dispose();
    super.dispose();
  }

  void _save() {
    if (_committed) return;
    _committed = true;
    ref.read(scoreProvider.notifier).commitSession(
          gameId: GameIds.letter3dRunner,
          sessionScore: _score,
          starsEarned: 1 + _score ~/ 140,
          comboPeak: _comboPeak,
        );
  }

  void _onMessage(Map<String, dynamic> msg) {
    final type = msg['type'] as String?;
    if (type == 'hud') {
      final combo = (msg['combo'] as num?)?.toInt() ?? 0;
      setState(() {
        _score = (msg['score'] as num?)?.toInt() ?? _score;
        _combo = combo;
        if (combo > _comboPeak) _comboPeak = combo;
        _lives = (msg['lives'] as num?)?.toInt() ?? _lives;
        _wave = (msg['wave'] as num?)?.toInt() ?? _wave;
        _target = (msg['target'] as String?) ?? _target;
        _hint = (msg['hint'] as String?) ?? _hint;
        _step = (msg['step'] as num?)?.toInt() ?? _step;
        final steps = msg['steps'];
        if (steps is List) {
          _steps = steps.map((e) => '$e').toList();
        }
        if (combo >= 4 && !_comboPop) {
          _comboPop = true;
          _confetti.play();
        }
        if (combo < 2) _comboPop = false;
      });
    } else if (type == 'sfx') {
      final name = msg['name'] as String? ?? '';
      final audio = ref.read(audioServiceProvider);
      if (name == 'success') {
        audio.playSuccess();
      } else if (name == 'collect') {
        audio.playSoftTap();
      } else if (name == 'miss') {
        audio.playSoftTap();
      }
    } else if (type == 'gameOver') {
      _endGame();
    }
  }

  Future<void> _endGame() async {
    if (_ending) return;
    _ending = true;
    Letter3dFrame.postToGame(_viewType, {'type': 'pause'});
    _save();
    final action = await showGameOverDialog(
      context,
      ref,
      score: _score,
      title: '3D Hece Koşusu Bitti!',
    );
    if (!mounted) return;
    if (action == GameOverAction.retry) {
      setState(() {
        _committed = false;
        _ending = false;
        _comboPeak = 0;
        _comboPop = false;
        _showTutorial = true;
      });
      Letter3dFrame.postToGame(_viewType, {'type': 'reset'});
      Timer(const Duration(milliseconds: 3200), () {
        if (mounted) setState(() => _showTutorial = false);
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final best = ref.watch(scoreProvider).bestOf(GameIds.letter3dRunner);
    return Scaffold(
      backgroundColor: const Color(0xFF1A3A4A),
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
                    title: '3D Hece Koşusu',
                    onBack: () => Navigator.pop(context),
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _combo >= 3
                            ? const [Color(0xFFFF6B9D), Color(0xFFFF9F43)]
                            : const [Color(0xFF00BCD4), Color(0xFF5B8CFF)],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: GamePalette.accentCyan.withOpacity(0.35),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Text(
                          _target,
                          style: arabicLetterStyle(
                            fontSize: 42,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Hedef · $_hint',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  for (var i = 0; i < _steps.length; i++)
                                    Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 200),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: i < _step
                                              ? GamePalette.accentLime
                                                  .withOpacity(0.85)
                                              : i == _step
                                                  ? Colors.white
                                                  : Colors.white24,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          _steps[i],
                                          style: arabicLetterStyle(
                                            fontSize: 18,
                                            color: i == _step
                                                ? Colors.black87
                                                : Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  const Spacer(),
                                  ...List.generate(
                                    3,
                                    (i) => Icon(
                                      i < _lives
                                          ? Icons.favorite_rounded
                                          : Icons.favorite_border_rounded,
                                      color: Colors.white,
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
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Letter3dFrame(
                      viewType: _viewType,
                      onMessage: _onMessage,
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.all(10),
                  child: Text(
                    'Kaydır / dokun: şerit değiştir · Doğru harfi topla · Çalıdan kaç',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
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
                numberOfParticles: 18,
                maxBlastForce: 18,
                minBlastForce: 6,
                gravity: 0.35,
                colors: const [
                  Color(0xFFFFD54F),
                  Color(0xFF7CFF6B),
                  Color(0xFF4DE1FF),
                  Color(0xFFFF6B9D),
                ],
              ),
            ),
            if (_showTutorial)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    color: Colors.black45,
                    alignment: Alignment.center,
                    child: Container(
                      margin: const EdgeInsets.all(28),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.swipe_rounded,
                              size: 48, color: Color(0xFF00A6C9)),
                          SizedBox(height: 10),
                          Text(
                            'Parmağını kaydır!',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 22,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Sol · Orta · Sağ şerit\nHedef hecenin harflerini 3D yolda topla',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              height: 1.35,
                            ),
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

Future<void> openLetter3dRunner(BuildContext context, WidgetRef ref) async {
  if (!ref.read(energyProvider).canPlay) {
    await showEnergyEmptyDialog(context, ref);
    return;
  }
  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const Letter3dRunnerScreen()),
  );
}

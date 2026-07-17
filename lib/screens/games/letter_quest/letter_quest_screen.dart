import 'dart:async';
import 'dart:math';

import 'package:confetti/confetti.dart';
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

/// Hece Avı — polished quest: dalgalar, zaman baskısı, juice.
class LetterQuestScreen extends ConsumerStatefulWidget {
  const LetterQuestScreen({super.key});

  @override
  ConsumerState<LetterQuestScreen> createState() => _LetterQuestScreenState();
}

class _LetterQuestScreenState extends ConsumerState<LetterQuestScreen>
    with TickerProviderStateMixin {
  final _rng = Random();
  late SyllableTarget _target;
  late List<_QuestNode> _nodes;
  late final ConfettiController _confetti;
  late final AnimationController _pulse;
  late final AnimationController _shake;
  int _step = 0;
  int _score = 0;
  int _combo = 0;
  int _comboPeak = 0;
  int _misses = 0;
  int _wave = 1;
  double _timeLeft = 18;
  bool _gameOver = false;
  bool _committed = false;
  bool _showTutorial = true;
  bool _wrongFlash = false;
  Timer? _ticker;

  static const _maxMiss = 3;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 1));
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _shake = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _newRound(keepScore: false);
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted || _gameOver) return;
      setState(() {
        _timeLeft -= 0.1;
        if (_timeLeft <= 0) {
          _misses++;
          _combo = 0;
          _timeLeft = _waveBudget();
          if (_misses >= _maxMiss) {
            _endGame();
          } else {
            _newRound(keepScore: true);
          }
        }
      });
    });
    Timer(const Duration(milliseconds: 3000), () {
      if (mounted) setState(() => _showTutorial = false);
    });
  }

  double _waveBudget() => (18 - _wave * 0.7).clamp(9.0, 18.0);

  @override
  void dispose() {
    _ticker?.cancel();
    _save();
    _confetti.dispose();
    _pulse.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _newRound({required bool keepScore}) {
    final pool = min(SyllableTargets.all.length, 5 + _wave);
    _target = SyllableTargets.all[_rng.nextInt(pool)];
    _step = 0;
    _misses = keepScore ? _misses : 0;
    _timeLeft = _waveBudget();
    if (!keepScore) {
      _score = 0;
      _combo = 0;
      _comboPeak = 0;
      _wave = 1;
      _committed = false;
      _gameOver = false;
    }
    final poolTokens = <CollectToken>[
      ..._target.steps,
      CollectToken.madd('ا'),
      ...SyllableTargets.all[_rng.nextInt(SyllableTargets.all.length)].steps,
    ];
    while (poolTokens.length < 9) {
      poolTokens.add(_target.steps[_rng.nextInt(_target.steps.length)]);
    }
    // Daha fazla decoy dalga arttıkça
    while (poolTokens.length < 9 + min(3, _wave ~/ 2)) {
      poolTokens.add(
        SyllableTargets.all[_rng.nextInt(SyllableTargets.all.length)]
            .steps
            .first,
      );
    }
    poolTokens.shuffle(_rng);
    final count = min(12, 9 + (_wave ~/ 3));
    _nodes = List.generate(
      count,
      (i) => _QuestNode(
        token: poolTokens[i % poolTokens.length],
        collected: false,
        bob: _rng.nextDouble() * pi * 2,
      ),
    );
  }

  void _save() {
    if (_committed) return;
    _committed = true;
    ref.read(scoreProvider.notifier).commitSession(
          gameId: GameIds.letterQuest,
          sessionScore: _score,
          starsEarned: 1 + _score ~/ 120,
          comboPeak: _comboPeak,
        );
  }

  Future<void> _endGame() async {
    if (_gameOver) return;
    setState(() => _gameOver = true);
    _save();
    final action = await showGameOverDialog(
      context,
      ref,
      score: _score,
      title: 'Hece Avı Bitti!',
    );
    if (!mounted) return;
    if (action == GameOverAction.retry) {
      setState(() {
        _newRound(keepScore: false);
        _showTutorial = true;
      });
      Timer(const Duration(milliseconds: 3000), () {
        if (mounted) setState(() => _showTutorial = false);
      });
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _tap(int i) async {
    if (_gameOver) return;
    final node = _nodes[i];
    if (node.collected) return;
    final needed = _target.steps[_step];
    final audio = ref.read(audioServiceProvider);

    if (node.token.matches(needed)) {
      setState(() {
        node.collected = true;
        node.pop = 1.35;
        _combo++;
        if (_combo > _comboPeak) _comboPeak = _combo;
        _score += 28 + _combo * 6 + _wave * 2;
        _step++;
        _timeLeft = min(_waveBudget(), _timeLeft + 2.2);
      });
      await audio.playSuccess();
      if (_combo == 4 || _combo == 7) _confetti.play();
      if (_step >= _target.steps.length) {
        setState(() {
          _score += 70 + _wave * 15;
          _wave++;
        });
        await Future.delayed(const Duration(milliseconds: 280));
        if (!mounted || _gameOver) return;
        setState(() => _newRound(keepScore: true));
      }
    } else {
      setState(() {
        _misses++;
        _combo = 0;
        _wrongFlash = true;
      });
      _shake.forward(from: 0);
      await audio.playSoftTap();
      Future.delayed(const Duration(milliseconds: 220), () {
        if (mounted) setState(() => _wrongFlash = false);
      });
      if (_misses >= _maxMiss) await _endGame();
    }
  }

  @override
  Widget build(BuildContext context) {
    final best = ref.watch(scoreProvider).bestOf(GameIds.letterQuest);
    final cols = _nodes.length > 9 ? 4 : 3;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFE0F7FA), Color(0xFFFFF3E0), Color(0xFFE8F5E9)],
          ),
        ),
        child: SafeArea(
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
                      title: 'Hece Avı',
                      onBack: () => Navigator.pop(context),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: (_timeLeft / _waveBudget()).clamp(0, 1),
                        minHeight: 8,
                        backgroundColor: Colors.black12,
                        color: _timeLeft < 5
                            ? GamePalette.accentPink
                            : GamePalette.accentCyan,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  AnimatedBuilder(
                    animation: _pulse,
                    builder: (context, _) {
                      final s = 1 + _pulse.value * 0.04;
                      return Transform.scale(
                        scale: s,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          margin: const EdgeInsets.symmetric(horizontal: 16),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: _wrongFlash
                                  ? const [
                                      Color(0xFFFF5252),
                                      Color(0xFFFF8A65)
                                    ]
                                  : const [
                                      Color(0xFF00BCD4),
                                      Color(0xFF26A69A)
                                    ],
                            ),
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF00BCD4).withOpacity(0.35),
                                blurRadius: 16,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Text(
                                _target.display,
                                style: arabicLetterStyle(
                                  fontSize: 48,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Sırayla topla',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16,
                                      ),
                                    ),
                                    Text(
                                      _target.latinHint,
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.9),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        for (var i = 0;
                                            i < _target.steps.length;
                                            i++)
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(right: 6),
                                            child: CircleAvatar(
                                              radius: 16,
                                              backgroundColor: i < _step
                                                  ? GamePalette.accentLime
                                                  : i == _step
                                                      ? Colors.white
                                                      : Colors.white24,
                                              child: Text(
                                                _target.steps[i].label,
                                                style: arabicLetterStyle(
                                                  fontSize: 16,
                                                  color: i == _step
                                                      ? Colors.black87
                                                      : Colors.white,
                                                ),
                                              ),
                                            ),
                                          ),
                                        const Spacer(),
                                        ...List.generate(
                                          _maxMiss,
                                          (i) => Icon(
                                            i < _maxMiss - _misses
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
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_pulse, _shake]),
                      builder: (context, _) {
                        final dx = sin(_shake.value * pi * 4) * 6 * (1 - _shake.value);
                        return Transform.translate(
                          offset: Offset(dx, 0),
                          child: GridView.builder(
                            padding: const EdgeInsets.all(14),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: cols,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                            ),
                            itemCount: _nodes.length,
                            itemBuilder: (context, i) {
                              final n = _nodes[i];
                              final bob =
                                  sin(_pulse.value * pi * 2 + n.bob) * 4;
                              final scale = n.collected ? 0.85 : n.pop;
                              if (n.pop > 1) {
                                n.pop = (n.pop - 0.04).clamp(1.0, 1.4);
                              }
                              return Transform.translate(
                                offset: Offset(0, bob),
                                child: Transform.scale(
                                  scale: scale,
                                  child: Opacity(
                                    opacity: n.collected ? 0.28 : 1,
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(20),
                                        onTap:
                                            n.collected ? null : () => _tap(i),
                                        child: Ink(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: [
                                                Colors.white,
                                                Color.lerp(
                                                  Colors.white,
                                                  GamePalette.accentCyan,
                                                  0.12,
                                                )!,
                                              ],
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            border: Border.all(
                                              color: GamePalette.accentCyan
                                                  .withOpacity(0.45),
                                              width: 2,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black
                                                    .withOpacity(0.08),
                                                blurRadius: 12,
                                                offset: const Offset(0, 5),
                                              ),
                                            ],
                                          ),
                                          child: Center(
                                            child: Text(
                                              n.token.label,
                                              style: arabicLetterStyle(
                                                  fontSize: 34),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Zaman dolmadan doğru sırayı bul!',
                      style: TextStyle(fontWeight: FontWeight.w800),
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
                  gravity: 0.32,
                  colors: const [
                    Color(0xFF00BCD4),
                    Color(0xFFFFD54F),
                    Color(0xFF7CFF6B),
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
                            Icon(Icons.touch_app_rounded,
                                size: 44, color: Color(0xFF00BCD4)),
                            SizedBox(height: 8),
                            Text(
                              'Sırayla dokun!',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 20,
                              ),
                            ),
                            Text(
                              'Hedef hecenin parçalarını bul',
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
      ),
    );
  }
}

class _QuestNode {
  _QuestNode({
    required this.token,
    required this.collected,
    required this.bob,
  });
  final CollectToken token;
  bool collected;
  double bob;
  double pop = 1;
}

Future<void> openLetterQuest(BuildContext context, WidgetRef ref) async {
  if (!ref.read(energyProvider).canPlay) {
    await showEnergyEmptyDialog(context, ref);
    return;
  }
  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const LetterQuestScreen()),
  );
}

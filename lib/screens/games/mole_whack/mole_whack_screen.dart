import 'dart:async';
import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../controllers/score_controller.dart';
import '../../../core/theme/arabic_text.dart';
import '../../../data/letter_database.dart';
import '../../../models/letter.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/game_over_dialog.dart';
import '../../../widgets/score_hud.dart';

/// Köstebek Harf — polished: bounce, dalga, confetti, tutorial.
class MoleWhackScreen extends ConsumerStatefulWidget {
  const MoleWhackScreen({super.key});

  @override
  ConsumerState<MoleWhackScreen> createState() => _MoleWhackScreenState();
}

class _MoleWhackScreenState extends ConsumerState<MoleWhackScreen>
    with SingleTickerProviderStateMixin {
  final _rng = Random();
  late List<Letter> _pool;
  late Letter _target;
  late List<Letter?> _holes;
  late List<double> _pops;
  late final ConfettiController _confetti;
  late final AnimationController _pulse;
  int _score = 0;
  int _combo = 0;
  int _comboPeak = 0;
  int _misses = 0;
  bool _gameOver = false;
  bool _committed = false;
  bool _showTutorial = true;
  bool _wrongFlash = false;
  int _wave = 1;
  Timer? _loop;

  static const _maxMiss = 3;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 1));
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);
    _resetRound(keepScore: false);
    _schedulePop();
    Timer(const Duration(milliseconds: 2800), () {
      if (mounted) setState(() => _showTutorial = false);
    });
  }

  void _resetRound({required bool keepScore}) {
    final take = min(8 + _wave ~/ 2, LetterDatabase.all.length);
    _pool =
        (List<Letter>.from(LetterDatabase.all)..shuffle(_rng)).take(take).toList();
    _target = _pool[_rng.nextInt(_pool.length)];
    _holes = List<Letter?>.filled(9, null);
    _pops = List<double>.filled(9, 0);
    if (!keepScore) {
      _score = 0;
      _combo = 0;
      _comboPeak = 0;
      _misses = 0;
      _wave = 1;
      _committed = false;
      _gameOver = false;
    }
  }

  void _schedulePop() {
    _loop?.cancel();
    if (_gameOver || !mounted) return;
    final delay = Duration(milliseconds: (820 - _wave * 45).clamp(300, 820));
    _loop = Timer(delay, () {
      if (!mounted || _gameOver) return;
      setState(() {
        final empty = <int>[];
        for (var i = 0; i < _holes.length; i++) {
          if (_holes[i] == null) empty.add(i);
        }
        if (empty.isEmpty) return;
        // Çoklu pop dalga arttıkça
        final count = min(1 + _wave ~/ 3, empty.length);
        empty.shuffle(_rng);
        for (var k = 0; k < count; k++) {
          final idx = empty[k];
          final letter = _rng.nextDouble() < (0.5 - _wave * 0.01).clamp(0.35, 0.5)
              ? _target
              : _pool[_rng.nextInt(_pool.length)];
          _holes[idx] = letter;
          _pops[idx] = 1;
        }
      });
      final hideMs = (1050 - _wave * 55).clamp(380, 1050);
      Timer(Duration(milliseconds: hideMs), () {
        if (!mounted || _gameOver) return;
        setState(() {
          final hadTarget = _holes.any((h) => h?.id == _target.id);
          _holes = List<Letter?>.filled(9, null);
          _pops = List<double>.filled(9, 0);
          if (hadTarget) {
            _misses++;
            _combo = 0;
            _wrongFlash = true;
            if (_misses >= _maxMiss) {
              _endGame();
              return;
            }
          }
        });
        Future.delayed(const Duration(milliseconds: 180), () {
          if (mounted) setState(() => _wrongFlash = false);
        });
        _schedulePop();
      });
    });
  }

  Future<void> _endGame() async {
    if (_gameOver) return;
    setState(() => _gameOver = true);
    _loop?.cancel();
    _save();
    final action = await showGameOverDialog(
      context,
      ref,
      score: _score,
      title: 'Köstebek Harf Bitti!',
    );
    if (!mounted) return;
    if (action == GameOverAction.retry) {
      setState(() {
        _resetRound(keepScore: false);
        _showTutorial = true;
      });
      _schedulePop();
      await _sayTarget();
      Timer(const Duration(milliseconds: 2800), () {
        if (mounted) setState(() => _showTutorial = false);
      });
    } else {
      Navigator.pop(context);
    }
  }

  void _save() {
    if (_committed) return;
    _committed = true;
    ref.read(scoreProvider.notifier).commitSession(
          gameId: GameIds.moleWhack,
          sessionScore: _score,
          starsEarned: 1 + _score ~/ 150,
          comboPeak: _comboPeak,
        );
  }

  Future<void> _sayTarget() async {
    await ref.read(audioServiceProvider).playLetterWithDuck(_target.audioPath);
  }

  Future<void> _tap(int i) async {
    if (_gameOver) return;
    final letter = _holes[i];
    if (letter == null) return;
    final audio = ref.read(audioServiceProvider);
    setState(() {
      _holes[i] = null;
      _pops[i] = 0;
    });
    if (letter.id == _target.id) {
      _combo++;
      if (_combo > _comboPeak) _comboPeak = _combo;
      _score += 12 + _combo * 3 + _wave;
      if (_combo == 5 || _combo == 10) _confetti.play();
      if (_score > 0 && _score % 70 < 15) {
        _wave++;
        _target = _pool[_rng.nextInt(_pool.length)];
        _sayTarget();
      }
      await audio.playSuccess();
      setState(() {});
    } else {
      _misses++;
      _combo = 0;
      _wrongFlash = true;
      await audio.playSoftTap();
      setState(() {});
      Future.delayed(const Duration(milliseconds: 180), () {
        if (mounted) setState(() => _wrongFlash = false);
      });
      if (_misses >= _maxMiss) await _endGame();
    }
  }

  @override
  void dispose() {
    _loop?.cancel();
    _save();
    _confetti.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final best = ref.watch(scoreProvider).bestOf(GameIds.moleWhack);
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: _wrongFlash
                ? const [Color(0xFFFFCDD2), Color(0xFFE8F5E9)]
                : const [Color(0xFFE8F5E9), Color(0xFFFFF8E1)],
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
                      title: 'Köstebek Harf',
                      onBack: () => Navigator.pop(context),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF7CFF6B), Color(0xFF2ECB70)],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2ECB70).withOpacity(0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          AnimatedBuilder(
                            animation: _pulse,
                            builder: (_, __) => Transform.scale(
                              scale: 1 + _pulse.value * 0.06,
                              child: Text(
                                _target.arabic,
                                style: arabicLetterStyle(
                                  fontSize: 42,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Bunu yakala!',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  _target.latin,
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.9),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ...List.generate(
                            _maxMiss,
                            (i) => Icon(
                              i < _maxMiss - _misses
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.all(18),
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                      ),
                      itemCount: 9,
                      itemBuilder: (context, i) {
                        final letter = _holes[i];
                        final t = letter == null
                            ? 0.0
                            : Curves.easeOutBack
                                .transform(_pops[i].clamp(0.0, 1.0));
                        return GestureDetector(
                          onTap: () => _tap(i),
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF6D4C41),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.18),
                                  blurRadius: 10,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: letter == null
                                ? null
                                : Transform.translate(
                                    offset: Offset(0, (1 - t) * 28),
                                    child: Transform.scale(
                                      scale: 0.4 + t * 0.6,
                                      child: Container(
                                        width: 66,
                                        height: 66,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: letter.id == _target.id
                                                ? const [
                                                    Color(0xFFB2FF59),
                                                    Color(0xFF76FF03)
                                                  ]
                                                : const [
                                                    Color(0xFFFFB74D),
                                                    Color(0xFFFF8A65)
                                                  ],
                                          ),
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black
                                                  .withOpacity(0.2),
                                              blurRadius: 8,
                                            ),
                                          ],
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          letter.arabic,
                                          style: arabicLetterStyle(
                                            fontSize: 28,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                          ),
                        );
                      },
                    ),
                  ),
                  Text(
                    'Dalga $_wave · Tempo artıyor!',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 14),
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
                    Color(0xFF7CFF6B),
                    Color(0xFFFFD54F),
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
                            Icon(Icons.ads_click_rounded,
                                size: 44, color: Color(0xFF2ECB70)),
                            SizedBox(height: 8),
                            Text(
                              'Hızlı dokun!',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 20,
                              ),
                            ),
                            Text(
                              'Sadece hedef harfi yakala',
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

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../controllers/energy_controller.dart';
import '../../../controllers/score_controller.dart';
import '../../../core/theme/arabic_text.dart';
import '../../../core/theme/game_palette.dart';
import '../../../data/letter_database.dart';
import '../../../models/letter.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/game_over_dialog.dart';

class _BeatNote {
  _BeatNote({
    required this.letter,
    required this.lane,
    required this.y,
  });

  final Letter letter;
  final int lane; // 0..3
  double y; // 0 üst → 1 alt (vuruş çizgisi ~0.78)
  bool hit = false;
  bool missed = false;
}

/// Ritmik Harf — hedef harfe tempo ile dokun (rhythm-tap).
class LetterRhythmScreen extends ConsumerStatefulWidget {
  const LetterRhythmScreen({super.key});

  @override
  ConsumerState<LetterRhythmScreen> createState() => _LetterRhythmScreenState();
}

class _LetterRhythmScreenState extends ConsumerState<LetterRhythmScreen>
    with SingleTickerProviderStateMixin {
  final _rng = Random();
  late Letter _target;
  late List<Letter> _pool;
  late List<_BeatNote> _notes;
  late AnimationController _tick;
  int _score = 0;
  int _combo = 0;
  int _comboPeak = 0;
  int _misses = 0;
  bool _gameOver = false;
  bool _committed = false;
  double _spawnAcc = 0;

  static const _maxMiss = 3;
  static const _lanes = 4;
  static const _hitY = 0.78;
  static const _hitWindow = 0.08;

  @override
  void initState() {
    super.initState();
    _pool = (List<Letter>.from(LetterDatabase.all)..shuffle(_rng)).take(5).toList();
    _target = _pool[_rng.nextInt(_pool.length)];
    _notes = [];
    _tick = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 16),
    )..addListener(_onTick)
      ..repeat();
  }

  @override
  void dispose() {
    _save();
    _tick.dispose();
    super.dispose();
  }

  void _save() {
    if (_committed) return;
    _committed = true;
    ref.read(scoreProvider.notifier).commitSession(
          gameId: GameIds.letterRhythm,
          sessionScore: _score,
          starsEarned: 1 + _score ~/ 100,
          comboPeak: _comboPeak,
        );
  }

  void _onTick() {
    if (_gameOver) return;
    setState(() {
      final speed = 0.0042 + _score * 0.000004;
      for (final n in _notes) {
        if (n.hit || n.missed) continue;
        n.y += speed;
        if (n.y > _hitY + _hitWindow + 0.05) {
          n.missed = true;
          if (n.letter.id == _target.id) {
            _misses++;
            _combo = 0;
            if (_misses >= _maxMiss) {
              _endGame();
              return;
            }
          }
        }
      }
      _notes.removeWhere((n) => n.hit || (n.missed && n.y > 1.1));

      _spawnAcc += 0.016;
      final interval = (0.72 - _score * 0.001).clamp(0.38, 0.72);
      if (_spawnAcc >= interval) {
        _spawnAcc = 0;
        _notes.add(_BeatNote(
          letter: _rng.nextDouble() < 0.55
              ? _target
              : _pool[_rng.nextInt(_pool.length)],
          lane: _rng.nextInt(_lanes),
          y: -0.05,
        ));
      }
    });
  }

  Future<void> _endGame() async {
    if (_gameOver) return;
    setState(() => _gameOver = true);
    _tick.stop();
    _save();
    final action = await showGameOverDialog(
      context,
      ref,
      score: _score,
      title: 'Ritmik Harf Bitti!',
    );
    if (!mounted) return;
    if (action == GameOverAction.retry) {
      setState(() {
        _score = 0;
        _combo = 0;
        _comboPeak = 0;
        _misses = 0;
        _notes.clear();
        _committed = false;
        _gameOver = false;
        _spawnAcc = 0;
        _pool =
            (List<Letter>.from(LetterDatabase.all)..shuffle(_rng)).take(5).toList();
        _target = _pool[_rng.nextInt(_pool.length)];
      });
      _tick.repeat();
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _tapLane(int lane) async {
    if (_gameOver) return;
    final audio = ref.read(audioServiceProvider);
    _BeatNote? best;
    var bestDist = 999.0;
    for (final n in _notes) {
      if (n.hit || n.missed || n.lane != lane) continue;
      final d = (n.y - _hitY).abs();
      if (d < bestDist) {
        bestDist = d;
        best = n;
      }
    }
    if (best == null || bestDist > _hitWindow) {
      setState(() {
        _misses++;
        _combo = 0;
      });
      await audio.playSoftTap();
      if (_misses >= _maxMiss) await _endGame();
      return;
    }
    best.hit = true;
    if (best.letter.id == _target.id) {
      setState(() {
        _combo++;
        if (_combo > _comboPeak) _comboPeak = _combo;
        _score += 15 + _combo * 3;
        if (_score > 0 && _score % 120 == 0) {
          _target = _pool[_rng.nextInt(_pool.length)];
        }
      });
      await audio.playSuccess();
    } else {
      setState(() {
        _misses++;
        _combo = 0;
      });
      await audio.playSoftTap();
      if (_misses >= _maxMiss) await _endGame();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A237E),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                  const Expanded(
                    child: Text(
                      'Ritmik Harf',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  Text(
                    '$_score',
                    style: const TextStyle(
                      color: GamePalette.accentGold,
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ...List.generate(
                    _maxMiss,
                    (i) => Icon(
                      i < _maxMiss - _misses
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: GamePalette.accentPink,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Text(
                    'Hedef: ',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    _target.arabic,
                    style: arabicLetterStyle(fontSize: 32, color: Colors.white),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _target.latin,
                    style: const TextStyle(
                      color: GamePalette.accentGold,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (_combo > 1) ...[
                    const Spacer(),
                    Text(
                      'x$_combo',
                      style: const TextStyle(
                        color: GamePalette.accentLime,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final w = box.maxWidth;
                  final h = box.maxHeight;
                  return Stack(
                    children: [
                      // Şeritler
                      Row(
                        children: List.generate(_lanes, (lane) {
                          return Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                border: Border(
                                  left: BorderSide(
                                    color: Colors.white.withOpacity(0.08),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      // Vuruş çizgisi
                      Positioned(
                        top: h * _hitY - 2,
                        left: 8,
                        right: 8,
                        child: Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: GamePalette.accentCyan,
                            borderRadius: BorderRadius.circular(4),
                            boxShadow: [
                              BoxShadow(
                                color: GamePalette.accentCyan.withOpacity(0.5),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Notalar
                      for (final n in _notes)
                        if (!n.hit)
                          Positioned(
                            left: (n.lane + 0.5) * (w / _lanes) - 28,
                            top: n.y * h - 28,
                            child: Opacity(
                              opacity: n.missed ? 0.3 : 1,
                              child: Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: n.letter.id == _target.id
                                      ? GamePalette.accentGold
                                      : GamePalette.accentPurple,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.25),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  n.letter.arabic,
                                  style: arabicLetterStyle(
                                    fontSize: 26,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      // Alt butonlar
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 8,
                        child: Row(
                          children: List.generate(_lanes, (lane) {
                            return Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: Material(
                                  color: Colors.white.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(16),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () => _tapLane(lane),
                                    child: const SizedBox(
                                      height: 64,
                                      child: Icon(
                                        Icons.touch_app_rounded,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Hedef harf çizgiye gelince şeride dokun!',
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> openLetterRhythm(BuildContext context, WidgetRef ref) async {
  if (!ref.read(energyProvider).canPlay) {
    await showEnergyEmptyDialog(context, ref);
    return;
  }
  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const LetterRhythmScreen()),
  );
}

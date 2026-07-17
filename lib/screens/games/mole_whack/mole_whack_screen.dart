import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../controllers/score_controller.dart';
import '../../../core/theme/arabic_text.dart';
import '../../../core/theme/game_palette.dart';
import '../../../data/letter_database.dart';
import '../../../models/letter.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/game_over_dialog.dart';
import '../../../widgets/score_hud.dart';

/// Köstebek Harf — doğru harfe hızlı dokun, 3 hata = game over.
class MoleWhackScreen extends ConsumerStatefulWidget {
  const MoleWhackScreen({super.key});

  @override
  ConsumerState<MoleWhackScreen> createState() => _MoleWhackScreenState();
}

class _MoleWhackScreenState extends ConsumerState<MoleWhackScreen> {
  final _rng = Random();
  late List<Letter> _pool;
  late Letter _target;
  late List<Letter?> _holes; // 9 delik
  int _score = 0;
  int _combo = 0;
  int _comboPeak = 0;
  int _misses = 0;
  bool _gameOver = false;
  bool _committed = false;
  int _wave = 1;

  static const _maxMiss = 3;

  @override
  void initState() {
    super.initState();
    _resetRound(keepScore: false);
    _schedulePop();
  }

  void _resetRound({required bool keepScore}) {
    _pool = (List<Letter>.from(LetterDatabase.all)..shuffle(_rng)).take(8).toList();
    _target = _pool[_rng.nextInt(_pool.length)];
    _holes = List<Letter?>.filled(9, null);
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
    if (_gameOver || !mounted) return;
    final delay = Duration(milliseconds: (900 - _wave * 40).clamp(380, 900));
    Future.delayed(delay, () {
      if (!mounted || _gameOver) return;
      setState(() {
        final empty = <int>[];
        for (var i = 0; i < _holes.length; i++) {
          if (_holes[i] == null) empty.add(i);
        }
        if (empty.isEmpty) return;
        final idx = empty[_rng.nextInt(empty.length)];
        // %45 hedef, %55 başka
        final letter = _rng.nextDouble() < 0.45
            ? _target
            : _pool[_rng.nextInt(_pool.length)];
        _holes[idx] = letter;
      });
      // Kaybolma
      Future.delayed(Duration(milliseconds: (1100 - _wave * 50).clamp(450, 1100)),
          () {
        if (!mounted || _gameOver) return;
        setState(() {
          for (var i = 0; i < _holes.length; i++) {
            if (_holes[i]?.id == _target.id) {
              // Hedef kaçtı = miss
              // (sadece hâlâ duruyorsa)
            }
          }
          // Hedef kaçırıldıysa miss say
          final hadTarget = _holes.any((h) => h?.id == _target.id);
          _holes = List<Letter?>.filled(9, null);
          if (hadTarget) {
            _misses++;
            _combo = 0;
            if (_misses >= _maxMiss) {
              _endGame();
              return;
            }
          }
        });
        _schedulePop();
      });
    });
  }

  Future<void> _endGame() async {
    if (_gameOver) return;
    setState(() => _gameOver = true);
    _save();
    final action = await showGameOverDialog(
      context,
      ref,
      score: _score,
      title: 'Köstebek Harf Bitti!',
    );
    if (!mounted) return;
    if (action == GameOverAction.retry) {
      setState(() => _resetRound(keepScore: false));
      _schedulePop();
      await _sayTarget();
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
    setState(() => _holes[i] = null);
    if (letter.id == _target.id) {
      _combo++;
      if (_combo > _comboPeak) _comboPeak = _combo;
      _score += 10 + _combo * 2;
      if (_score > 0 && _score % 80 == 0) {
        _wave++;
        // Yeni hedef
        _target = _pool[_rng.nextInt(_pool.length)];
        _sayTarget();
      }
      await audio.playSuccess();
      setState(() {});
    } else {
      _misses++;
      _combo = 0;
      await audio.playSoftTap();
      setState(() {});
      if (_misses >= _maxMiss) await _endGame();
    }
  }

  @override
  void dispose() {
    _save();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8F5E9),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 12, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                  Expanded(
                    child: ScoreHud(
                      score: _score,
                      best: ref.watch(scoreProvider).bestOf(GameIds.moleWhack),
                      combo: _combo,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Text(
                      'Hedef: ',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Colors.black.withOpacity(0.55),
                      ),
                    ),
                    Text(
                      _target.arabic,
                      style: arabicLetterStyle(fontSize: 36),
                    ),
                    const Spacer(),
                    ...List.generate(
                      _maxMiss,
                      (i) => Icon(
                        i < _maxMiss - _misses
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: GamePalette.accentPink,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(20),
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                ),
                itemCount: 9,
                itemBuilder: (context, i) {
                  final letter = _holes[i];
                  return GestureDetector(
                    onTap: () => _tap(i),
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF8D6E63),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.15),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: letter == null
                          ? null
                          : Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: letter.id == _target.id
                                    ? GamePalette.accentLime
                                    : GamePalette.accentOrange,
                                shape: BoxShape.circle,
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
                  );
                },
              ),
            ),
            Text(
              'Dalga $_wave · Doğru harfe dokun!',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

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

/// Harf Uçuşu — Flappy tarzı, boşluklardan geç, 3 çarpışma = bitti.
class LetterFlappyScreen extends ConsumerStatefulWidget {
  const LetterFlappyScreen({super.key});

  @override
  ConsumerState<LetterFlappyScreen> createState() => _LetterFlappyScreenState();
}

class _LetterFlappyScreenState extends ConsumerState<LetterFlappyScreen>
    with SingleTickerProviderStateMixin {
  final _rng = Random();
  late AnimationController _tick;
  late Letter _birdLetter;
  double _y = 0.5;
  double _vy = 0;
  double _pipeX = 1.2;
  double _gapY = 0.45;
  int _score = 0;
  int _combo = 0;
  int _comboPeak = 0;
  int _hits = 0;
  bool _gameOver = false;
  bool _committed = false;
  bool _passed = false;

  static const _maxHits = 3;
  static const _gap = 0.28;
  static const _gravity = 0.0018;
  static const _flapVy = -0.028;

  @override
  void initState() {
    super.initState();
    _birdLetter = LetterDatabase.all[_rng.nextInt(LetterDatabase.all.length)];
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
          gameId: GameIds.letterFlappy,
          sessionScore: _score,
          starsEarned: 1 + _score ~/ 100,
          comboPeak: _comboPeak,
        );
  }

  void _onTick() {
    if (_gameOver) return;
    setState(() {
      _vy += _gravity;
      _y += _vy;
      _pipeX -= 0.008 + (_score * 0.00012);

      if (_y < 0.05 || _y > 0.95) {
        _registerHit();
        _y = _y.clamp(0.1, 0.9);
        _vy = 0;
      }

      // Boru çarpışma (basit AABB)
      if (_pipeX < 0.42 && _pipeX > 0.22) {
        final inGap = _y > _gapY && _y < _gapY + _gap;
        if (!inGap) {
          _registerHit();
          _pipeX = -0.2;
        }
      }

      if (_pipeX < -0.15) {
        if (!_passed) {
          _score += 10 + _combo;
          _combo++;
          if (_combo > _comboPeak) _comboPeak = _combo;
        }
        _pipeX = 1.15;
        _gapY = 0.15 + _rng.nextDouble() * 0.45;
        _passed = false;
        _birdLetter =
            LetterDatabase.all[_rng.nextInt(LetterDatabase.all.length)];
      } else if (_pipeX < 0.2) {
        _passed = true;
      }
    });
  }

  void _registerHit() {
    if (_gameOver) return;
    _hits++;
    _combo = 0;
    if (_hits >= _maxHits) {
      _endGame();
    }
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
      title: 'Harf Uçuşu Bitti!',
    );
    if (!mounted) return;
    if (action == GameOverAction.retry) {
      setState(() {
        _score = 0;
        _combo = 0;
        _comboPeak = 0;
        _hits = 0;
        _y = 0.5;
        _vy = 0;
        _pipeX = 1.2;
        _passed = false;
        _committed = false;
        _gameOver = false;
      });
      _tick.repeat();
    } else {
      Navigator.pop(context);
    }
  }

  void _flap() {
    if (_gameOver) return;
    setState(() => _vy = _flapVy);
    ref.read(audioServiceProvider).playSoftTap();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF87CEEB),
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _flap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Borular
              Align(
                alignment: Alignment((_pipeX * 2) - 1, -1),
                child: FractionallySizedBox(
                  heightFactor: _gapY,
                  widthFactor: 0.14,
                  child: Container(color: const Color(0xFF2ECC71)),
                ),
              ),
              Align(
                alignment: Alignment((_pipeX * 2) - 1, 1),
                child: FractionallySizedBox(
                  heightFactor: 1 - (_gapY + _gap),
                  widthFactor: 0.14,
                  child: Container(color: const Color(0xFF27AE60)),
                ),
              ),
              // Kuş / harf
              Align(
                alignment: Alignment(-0.45, (_y * 2) - 1),
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: GamePalette.accentGold,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _birdLetter.arabic,
                    style: arabicLetterStyle(fontSize: 28),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                left: 8,
                right: 12,
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                    Expanded(
                      child: ScoreHud(
                        score: _score,
                        best: ref.watch(scoreProvider).bestOf(GameIds.letterFlappy),
                        combo: _combo,
                      ),
                    ),
                    ...List.generate(
                      _maxHits,
                      (i) => Icon(
                        i < _maxHits - _hits
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: GamePalette.accentPink,
                      ),
                    ),
                  ],
                ),
              ),
              const Positioned(
                bottom: 24,
                left: 0,
                right: 0,
                child: Text(
                  'Dokun = uç! Boşluktan geç',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    shadows: [Shadow(blurRadius: 6, color: Colors.black45)],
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

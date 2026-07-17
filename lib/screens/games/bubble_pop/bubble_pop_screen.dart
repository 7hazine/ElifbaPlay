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

class _Bubble {
  _Bubble({
    required this.letter,
    required this.x,
    required this.y,
    required this.speed,
    required this.size,
    required this.color,
  });

  Letter letter;
  double x;
  double y;
  double speed;
  double size;
  Color color;
  bool popping = false;
}

/// Balon Avı — hedef harfin balonlarını patlat, combo yap.
class BubblePopScreen extends ConsumerStatefulWidget {
  const BubblePopScreen({super.key});

  @override
  ConsumerState<BubblePopScreen> createState() => _BubblePopScreenState();
}

class _BubblePopScreenState extends ConsumerState<BubblePopScreen>
    with SingleTickerProviderStateMixin {
  final _rng = Random();
  late Letter _target;
  late List<Letter> _pool;
  late List<_Bubble> _bubbles;
  late final AnimationController _tick;
  int _score = 0;
  int _combo = 0;
  int _comboPeak = 0;
  int _popped = 0;
  int _wrong = 0;
  bool _gameOver = false;
  bool _committed = false;
  String? _msg;

  static const _maxWrong = 3;

  @override
  void initState() {
    super.initState();
    _pool = (List<Letter>.from(LetterDatabase.all)..shuffle(_rng))
        .take(6)
        .toList();
    _target = _pool[_rng.nextInt(_pool.length)];
    _bubbles = List.generate(7, (_) => _spawn(initial: true));
    _tick = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 16),
    )..addListener(_onTick);
    _tick.repeat();
    WidgetsBinding.instance.addPostFrameCallback((_) => _sayTarget());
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
          gameId: GameIds.bubblePop,
          sessionScore: _score,
          starsEarned: 1 + _score ~/ 200,
          comboPeak: _comboPeak,
        );
  }

  /// 3 yanlış dokunuş → oyun biter: skor kaydedilir, 1 can gider
  /// (showGameOverDialog içinde) ve ders-yap akışı sunulur.
  Future<void> _endGame() async {
    if (_gameOver) return;
    setState(() => _gameOver = true);
    _tick.stop();
    _save();
    final action = await showGameOverDialog(
      context,
      ref,
      score: _score,
      title: 'Balon Avı Bitti!',
    );
    if (!mounted) return;
    if (action == GameOverAction.retry) {
      setState(() {
        _score = 0;
        _combo = 0;
        _comboPeak = 0;
        _popped = 0;
        _wrong = 0;
        _msg = null;
        _committed = false;
        _gameOver = false;
        _pool = (List<Letter>.from(LetterDatabase.all)..shuffle(_rng))
            .take(6)
            .toList();
        _target = _pool[_rng.nextInt(_pool.length)];
        _bubbles = List.generate(7, (_) => _spawn(initial: true));
      });
      _tick.repeat();
      await _sayTarget();
    } else {
      Navigator.pop(context);
    }
  }

  void _onTick() {
    setState(() {
      for (final b in _bubbles) {
        b.y -= b.speed;
        if (b.y < -0.15) _reset(b);
      }
    });
  }

  _Bubble _spawn({bool initial = false}) {
    return _Bubble(
      letter: _pool[_rng.nextInt(_pool.length)],
      x: 0.05 + _rng.nextDouble() * 0.85,
      y: initial ? _rng.nextDouble() : 1.05 + _rng.nextDouble() * 0.3,
      speed: 0.0016 + _rng.nextDouble() * 0.0022,
      size: 62 + _rng.nextDouble() * 26,
      color: GamePalette
          .blockColors[_rng.nextInt(GamePalette.blockColors.length)],
    );
  }

  void _reset(_Bubble b) {
    b.letter = _pool[_rng.nextInt(_pool.length)];
    b.x = 0.05 + _rng.nextDouble() * 0.85;
    b.y = 1.05 + _rng.nextDouble() * 0.3;
    b.speed = 0.0016 + _rng.nextDouble() * 0.0022;
    b.size = 62 + _rng.nextDouble() * 26;
    b.color =
        GamePalette.blockColors[_rng.nextInt(GamePalette.blockColors.length)];
    b.popping = false;
  }

  Future<void> _sayTarget() async {
    await ref.read(audioServiceProvider).playLetterWithDuck(_target.audioPath);
  }

  Future<void> _tap(_Bubble b) async {
    if (b.popping || _gameOver) return;
    final audio = ref.read(audioServiceProvider);
    if (b.letter.id == _target.id) {
      setState(() {
        b.popping = true;
        _combo++;
        _popped++;
        if (_combo > _comboPeak) _comboPeak = _combo;
        final gain = 40 + (_combo - 1) * 15;
        _score += gain;
        _msg = '+$gain';
      });
      await audio.playSuccess();
      Future.delayed(const Duration(milliseconds: 260), () {
        if (mounted) setState(() => _reset(b));
      });
      // Her 4 patlatmada hedef değişir.
      if (_popped % 4 == 0) {
        setState(() {
          _target = _pool[_rng.nextInt(_pool.length)];
          _msg = 'Yeni hedef!';
        });
        await _sayTarget();
      }
    } else {
      setState(() {
        _combo = 0;
        _wrong++;
        _msg = _wrong >= _maxWrong
            ? null
            : 'Hedef: ${_target.latin} · ${_maxWrong - _wrong} hakkın kaldı';
      });
      await audio.playSoftTap();
      if (_wrong >= _maxWrong) {
        await _endGame();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final best = ref.watch(scoreProvider).bestOf(GameIds.bubblePop);
    return GameScaffold(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            ScoreHud(
              title: 'Balon Avı',
              score: _score,
              best: max(best, _score),
              combo: _combo,
              onBack: () {
                _save();
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 10),
            // Hedef paneli
            GestureDetector(
              onTap: _sayTarget,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(
                  color: GamePalette.panel,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: GamePalette.accentCyan, width: 2),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.my_location_rounded,
                        color: GamePalette.accentCyan, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'HEDEF: ${_target.latin}',
                      style: const TextStyle(
                        color: GamePalette.text,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      _target.arabic,
                      textDirection: TextDirection.rtl,
                      style: arabicLetterStyle(
                        fontSize: 26,
                        color: GamePalette.accentCyan,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.volume_up_rounded,
                        color: GamePalette.textDim, size: 18),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            // Kalan hak göstergesi — 3 yanlışta oyun biter.
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _maxWrong,
                (i) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Icon(
                    i < _maxWrong - _wrong
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: GamePalette.accentPink,
                    size: 18,
                  ),
                ),
              ),
            ),
            if (_msg != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _msg!,
                  style: const TextStyle(
                    color: GamePalette.accentLime,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (final b in _bubbles)
                        Positioned(
                          left: b.x * (box.maxWidth - b.size),
                          top: b.y * box.maxHeight,
                          child: GestureDetector(
                            onTap: () => _tap(b),
                            child: AnimatedScale(
                              scale: b.popping ? 1.5 : 1,
                              duration: const Duration(milliseconds: 240),
                              child: AnimatedOpacity(
                                opacity: b.popping ? 0 : 1,
                                duration: const Duration(milliseconds: 240),
                                child: Container(
                                  width: b.size,
                                  height: b.size,
                                  decoration: BoxDecoration(
                                    gradient: RadialGradient(
                                      center: const Alignment(-0.35, -0.4),
                                      colors: [
                                        Color.lerp(
                                            b.color, Colors.white, 0.45)!,
                                        b.color,
                                      ],
                                    ),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.55),
                                      width: 2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: b.color.withOpacity(0.45),
                                        blurRadius: 12,
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    b.letter.arabic,
                                    textDirection: TextDirection.rtl,
                                    style: arabicLetterStyle(
                                      fontSize: b.size * 0.42,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

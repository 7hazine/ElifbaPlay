import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../controllers/score_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/letter_database.dart';
import '../../../models/letter.dart';
import '../../../models/vowel.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/game_over_dialog.dart';

/// Düşen harekeli harf (meyve).
class FallingFruit {
  FallingFruit({
    required this.id,
    required this.letter,
    required this.vowel,
    required this.lane,
    required this.emoji,
    this.y = -0.1,
  });

  final String id;
  final Letter letter;
  final Vowel vowel;
  final int lane; // 0..2
  final String emoji;
  double y;

  String get glyph => letter.withVowelGlyph(vowel);
}

const _fruitEmojis = ['🍎', '🍐', '🍊', '🫐', '🍇', '🍑', '🍋'];

/// Meyve Toplama — DragTarget & Draggable ile hareke eşleştirme.
class FruitCatchScreen extends ConsumerStatefulWidget {
  const FruitCatchScreen({super.key});

  @override
  ConsumerState<FruitCatchScreen> createState() => _FruitCatchScreenState();
}

class _FruitCatchScreenState extends ConsumerState<FruitCatchScreen>
    with SingleTickerProviderStateMixin {
  final _rng = Random();
  final List<FallingFruit> _fruits = [];
  late final AnimationController _ticker;
  Timer? _spawnTimer;
  int _sessionScore = 0;
  int _misses = 0;
  bool _gameOver = false;
  bool _committed = false;
  String? _feedback;
  Color _feedbackColor = AppColors.success;
  static const _maxMiss = 3;

  @override
  void initState() {
    super.initState();
    _ticker = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 16),
    )..addListener(_onTick);
    _ticker.repeat();
    _spawnTimer = Timer.periodic(const Duration(milliseconds: 2200), (_) {
      _spawnFruit();
    });
    _spawnFruit();
  }

  @override
  void dispose() {
    _commit();
    _spawnTimer?.cancel();
    _ticker.dispose();
    super.dispose();
  }

  void _commit() {
    if (_committed || _sessionScore <= 0) return;
    _committed = true;
    ref.read(scoreProvider.notifier).commitSession(
          gameId: GameIds.fruitCatch,
          sessionScore: _sessionScore,
          starsEarned: 1 + _sessionScore ~/ 100,
        );
  }

  Future<void> _endGame() async {
    if (_gameOver) return;
    setState(() => _gameOver = true);
    _ticker.stop();
    _spawnTimer?.cancel();
    _commit();
    final action = await showGameOverDialog(
      context,
      ref,
      score: _sessionScore,
      title: 'Meyve Sepeti Bitti!',
    );
    if (!mounted) return;
    if (action == GameOverAction.retry) {
      setState(() {
        _sessionScore = 0;
        _misses = 0;
        _gameOver = false;
        _committed = false;
        _fruits.clear();
        _feedback = null;
      });
      _ticker.repeat();
      _spawnTimer = Timer.periodic(const Duration(milliseconds: 2200), (_) {
        _spawnFruit();
      });
      _spawnFruit();
    } else {
      Navigator.pop(context);
    }
  }

  void _onTick() {
    if (!mounted || _gameOver) return;
    setState(() {
      for (final f in _fruits) {
        f.y += 0.0038;
      }
      final missed = _fruits.where((f) => f.y > 1.05).length;
      _fruits.removeWhere((f) => f.y > 1.05);
      if (missed > 0) {
        _misses += missed;
        if (_misses >= _maxMiss) {
          _endGame();
        }
      }
    });
  }

  void _spawnFruit() {
    if (_fruits.length >= 4) return;
    final letters = LetterDatabase.all;
    final letter = letters[_rng.nextInt(letters.length)];
    final vowel =
        VowelCatalog.basketVowels[_rng.nextInt(VowelCatalog.basketVowels.length)];
    setState(() {
      _fruits.add(
        FallingFruit(
          id: '${DateTime.now().microsecondsSinceEpoch}',
          letter: letter,
          vowel: vowel,
          lane: _rng.nextInt(3),
          emoji: _fruitEmojis[_rng.nextInt(_fruitEmojis.length)],
          y: -0.08 - _rng.nextDouble() * 0.1,
        ),
      );
    });
  }

  Future<void> _onAccepted(FallingFruit fruit, Vowel basket) async {
    if (_gameOver) return;
    final audio = ref.read(audioServiceProvider);
    final correct = fruit.vowel.type == basket.type;

    setState(() {
      _fruits.removeWhere((f) => f.id == fruit.id);
      if (correct) {
        _sessionScore += 10;
        _feedback = 'Harika! 🌟';
        _feedbackColor = AppColors.success;
      } else {
        _misses++;
        _feedback = 'Yanlış sepet! ${_maxMiss - _misses} hakkın kaldı';
        _feedbackColor = AppColors.incePrimary;
      }
    });

    if (correct) {
      await audio.playSuccess();
    } else {
      await audio.playSoftTap();
      if (_misses >= _maxMiss) {
        await _endGame();
        return;
      }
    }

    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _feedback = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.mint,
      appBar: AppBar(
        title: const Text('Meyve Bahçesi'),
        backgroundColor: Colors.transparent,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '⭐ $_sessionScore',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_feedback != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: _feedbackColor.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    _feedback!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final h = constraints.maxHeight;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (final fruit in _fruits)
                        Positioned(
                          left: (fruit.lane + 0.5) * (w / 3) - 40,
                          top: fruit.y * h,
                          child: _DraggableFruit(fruit: fruit),
                        ),
                    ],
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              child: Row(
                children: [
                  for (final vowel in VowelCatalog.basketVowels)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: _BasketTarget(
                          vowel: vowel,
                          onAccept: _onAccepted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Meyveyi doğru hareke sepetine sürükle',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DraggableFruit extends StatelessWidget {
  const _DraggableFruit({required this.fruit});

  final FallingFruit fruit;

  @override
  Widget build(BuildContext context) {
    return Draggable<FallingFruit>(
      data: fruit,
      feedback: Material(
        color: Colors.transparent,
        child: _FruitVisual(fruit: fruit, scale: 1.15),
      ),
      childWhenDragging: Opacity(
        opacity: 0.25,
        child: _FruitVisual(fruit: fruit),
      ),
      child: _FruitVisual(fruit: fruit),
    );
  }
}

class _FruitVisual extends StatelessWidget {
  const _FruitVisual({required this.fruit, this.scale = 1});

  final FallingFruit fruit;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: scale,
      child: Container(
        width: 80,
        height: 88,
        decoration: BoxDecoration(
          color: AppColors.white.withOpacity(0.92),
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
              color: AppColors.cardShadow,
              blurRadius: 8,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(fruit.emoji, style: const TextStyle(fontSize: 22)),
            Text(
              fruit.glyph,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: fruit.vowel.color,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BasketTarget extends StatelessWidget {
  const _BasketTarget({
    required this.vowel,
    required this.onAccept,
  });

  final Vowel vowel;
  final Future<void> Function(FallingFruit fruit, Vowel basket) onAccept;

  @override
  Widget build(BuildContext context) {
    return DragTarget<FallingFruit>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) {
        onAccept(details.data, vowel);
      },
      builder: (context, candidate, rejected) {
        final hovering = candidate.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 110,
          decoration: BoxDecoration(
            color: hovering
                ? vowel.color.withOpacity(0.45)
                : vowel.color.withOpacity(0.22),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: vowel.color,
              width: hovering ? 3.5 : 2,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('🧺', style: TextStyle(fontSize: 28)),
              Text(
                vowel.nameTr,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
              Text(
                vowel.diacritic,
                style: TextStyle(
                  fontSize: 22,
                  color: vowel.color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

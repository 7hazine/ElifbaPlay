import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../controllers/score_controller.dart';
import '../../../core/theme/game_palette.dart';
import '../../../data/letter_database.dart';
import '../../../models/letter.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/score_hud.dart';

/// Şanslı Çark — çarkı çevir, gelen harfin sorusunu bil, bonus kap.
class LuckyWheelScreen extends ConsumerStatefulWidget {
  const LuckyWheelScreen({super.key});

  @override
  ConsumerState<LuckyWheelScreen> createState() => _LuckyWheelScreenState();
}

class _LuckyWheelScreenState extends ConsumerState<LuckyWheelScreen>
    with SingleTickerProviderStateMixin {
  static const _segments = 8;
  final _rng = Random();
  late List<Letter> _wheelLetters;
  late final AnimationController _spin;
  late Animation<double> _rotation;
  double _currentAngle = 0;
  Letter? _selected;
  List<String> _options = [];
  int _correctIndex = 0;
  bool _spinning = false;
  bool _questionActive = false;
  int _score = 0;
  int _combo = 0;
  int _comboPeak = 0;
  String? _msg;

  @override
  void initState() {
    super.initState();
    _wheelLetters = (List<Letter>.from(LetterDatabase.all)..shuffle(_rng))
        .take(_segments)
        .toList();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..addListener(() => setState(() {}));
    _rotation = AlwaysStoppedAnimation(_currentAngle);
  }

  @override
  void dispose() {
    _save();
    _spin.dispose();
    super.dispose();
  }

  void _save() {
    ref.read(scoreProvider.notifier).commitSession(
          gameId: GameIds.luckyWheel,
          sessionScore: _score,
          starsEarned: 1 + _score ~/ 250,
          comboPeak: _comboPeak,
        );
  }

  Future<void> _spinWheel() async {
    if (_spinning || _questionActive) return;
    setState(() {
      _spinning = true;
      _msg = null;
      _selected = null;
    });

    final targetSegment = _rng.nextInt(_segments);
    const segAngle = 2 * pi / _segments;
    // İşaretçi üstte (−π/2). Seçilen dilimin merkezi işaretçiye gelsin.
    final targetAngle = -pi / 2 - (targetSegment + 0.5) * segAngle;
    final spins = 4 + _rng.nextInt(3);
    final endAngle = targetAngle - 2 * pi * spins;

    _rotation = Tween<double>(begin: _currentAngle, end: endAngle).animate(
      CurvedAnimation(parent: _spin, curve: Curves.easeOutCubic),
    );
    _spin.reset();
    await _spin.forward();
    _currentAngle = endAngle % (2 * pi);

    final letter = _wheelLetters[targetSegment];
    setState(() {
      _spinning = false;
      _selected = letter;
      _questionActive = true;
    });
    await ref.read(audioServiceProvider).playLetterWithDuck(letter.audioPath);
    _makeQuestion(letter);
  }

  void _makeQuestion(Letter letter) {
    final wrong = <Letter>{};
    while (wrong.length < 2) {
      final l = LetterDatabase.all[_rng.nextInt(LetterDatabase.all.length)];
      if (l.id != letter.id) wrong.add(l);
    }
    final opts = [letter, ...wrong]..shuffle(_rng);
    setState(() {
      _options = opts.map((l) => l.latin).toList();
      _correctIndex = opts.indexWhere((l) => l.id == letter.id);
    });
  }

  Future<void> _answer(int i) async {
    if (!_questionActive) return;
    final audio = ref.read(audioServiceProvider);
    if (i == _correctIndex) {
      setState(() {
        _combo++;
        if (_combo > _comboPeak) _comboPeak = _combo;
        final gain = 100 + (_combo - 1) * 30;
        _score += gain;
        _msg = 'Bonus! +$gain';
        _questionActive = false;
        _selected = null;
      });
      await audio.playReward();
    } else {
      setState(() {
        _combo = 0;
        _msg = 'Doğrusu: ${_options[_correctIndex]}';
        _questionActive = false;
        _selected = null;
      });
      await audio.playSoftTap();
    }
  }

  @override
  Widget build(BuildContext context) {
    final best = ref.watch(scoreProvider).bestOf(GameIds.luckyWheel);
    return GameScaffold(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            ScoreHud(
              title: 'Şanslı Çark',
              score: _score,
              best: max(best, _score),
              combo: _combo,
              onBack: () {
                _save();
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 8),
            Text(
              _msg ??
                  (_questionActive
                      ? 'Bu harfin adı ne?'
                      : 'Çarkı çevir, bonus soruyu yakala!'),
              style: const TextStyle(
                color: GamePalette.accentGold,
                fontWeight: FontWeight.w900,
                fontSize: 15,
              ),
            ),
            const Spacer(),
            // Çark + işaretçi
            SizedBox(
              width: 300,
              height: 320,
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  Positioned(
                    top: 20,
                    child: Transform.rotate(
                      angle: _rotation.value,
                      child: CustomPaint(
                        size: const Size(280, 280),
                        painter: _WheelPainter(letters: _wheelLetters),
                      ),
                    ),
                  ),
                  // İşaretçi
                  const Icon(
                    Icons.arrow_drop_down_rounded,
                    color: GamePalette.accentGold,
                    size: 56,
                  ),
                ],
              ),
            ),
            const Spacer(),
            if (_questionActive && _selected != null) ...[
              Row(
                children: List.generate(_options.length, (i) {
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: Material(
                        color: GamePalette.panel,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _answer(i),
                          child: Container(
                            height: 64,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: GamePalette.accentPurple
                                    .withOpacity(0.6),
                                width: 2,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              _options[i],
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ] else
              FilledButton.icon(
                onPressed: _spinning ? null : _spinWheel,
                style: FilledButton.styleFrom(
                  backgroundColor: GamePalette.accentGold,
                  foregroundColor: GamePalette.bgBottom,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 40, vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                icon: const Icon(Icons.rotate_right_rounded, size: 26),
                label: Text(
                  _spinning ? 'Dönüyor…' : 'ÇEVİR!',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
              ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  _WheelPainter({required this.letters});

  final List<Letter> letters;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final segAngle = 2 * pi / letters.length;

    for (var i = 0; i < letters.length; i++) {
      final start = i * segAngle;
      final paint = Paint()
        ..color = GamePalette.blockColors[i % GamePalette.blockColors.length]
        ..style = PaintingStyle.fill;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        segAngle,
        true,
        paint,
      );
      // Dilim ayracı
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        segAngle,
        true,
        Paint()
          ..color = Colors.white.withOpacity(0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      // Harf
      final mid = start + segAngle / 2;
      final textPos = Offset(
        center.dx + cos(mid) * radius * 0.65,
        center.dy + sin(mid) * radius * 0.65,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: letters[i].arabic,
          style: const TextStyle(
            fontSize: 26,
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      tp.paint(
        canvas,
        textPos - Offset(tp.width / 2, tp.height / 2),
      );
    }

    // Merkez göbek
    canvas.drawCircle(
      center,
      radius * 0.16,
      Paint()..color = GamePalette.bgTop,
    );
    canvas.drawCircle(
      center,
      radius * 0.16,
      Paint()
        ..color = GamePalette.accentGold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant _WheelPainter old) =>
      old.letters != letters;
}

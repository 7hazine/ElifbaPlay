import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../controllers/score_controller.dart';
import '../../../core/theme/arabic_text.dart';
import '../../../core/theme/game_palette.dart';
import '../../../models/vowel.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/score_hud.dart';

/// Hareke hedefi: ekranda uçuşan doğru harekeye dokun.
class VowelTargetScreen extends ConsumerStatefulWidget {
  const VowelTargetScreen({super.key});

  @override
  ConsumerState<VowelTargetScreen> createState() => _VowelTargetScreenState();
}

class _VowelTargetScreenState extends ConsumerState<VowelTargetScreen>
    with SingleTickerProviderStateMixin {
  final _rng = Random();
  late Vowel _target;
  late List<_FloatingVowel> _floaters;
  late AnimationController _tick;
  int _score = 0;
  int _combo = 0;
  int _comboPeak = 0;
  String? _msg;

  @override
  void initState() {
    super.initState();
    _target = VowelCatalog.basketVowels[_rng.nextInt(3)];
    _floaters = List.generate(5, (_) => _spawn());
    _tick = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 16),
    )..addListener(() {
        setState(() {
          for (final f in _floaters) {
            f.y += f.speed;
            if (f.y > 1.1) {
              f.y = -0.1;
              f.x = _rng.nextDouble();
              f.vowel = VowelCatalog.basketVowels[_rng.nextInt(3)];
            }
          }
        });
      });
    _tick.repeat();
  }

  @override
  void dispose() {
    _save();
    _tick.dispose();
    super.dispose();
  }

  void _save() {
    ref.read(scoreProvider.notifier).commitSession(
          gameId: GameIds.vowelTarget,
          sessionScore: _score,
          starsEarned: 1 + _score ~/ 160,
          comboPeak: _comboPeak,
        );
  }

  _FloatingVowel _spawn() => _FloatingVowel(
        vowel: VowelCatalog.basketVowels[_rng.nextInt(3)],
        x: _rng.nextDouble(),
        y: _rng.nextDouble() * 0.8,
        speed: 0.002 + _rng.nextDouble() * 0.003,
      );

  Future<void> _tap(_FloatingVowel f) async {
    final audio = ref.read(audioServiceProvider);
    if (f.vowel.type == _target.type) {
      setState(() {
        _combo++;
        if (_combo > _comboPeak) _comboPeak = _combo;
        final gain = 35 + _combo * 10;
        _score += gain;
        _msg = '+$gain';
        f.y = -0.15;
        f.vowel = VowelCatalog.basketVowels[_rng.nextInt(3)];
        // Yeni hedef ara sıra
        if (_rng.nextBool()) {
          _target = VowelCatalog.basketVowels[_rng.nextInt(3)];
        }
      });
      await audio.playSuccess();
    } else {
      setState(() {
        _combo = 0;
        _msg = 'Hedef: ${_target.nameTr}';
      });
      await audio.playSoftTap();
    }
  }

  @override
  Widget build(BuildContext context) {
    final best = ref.watch(scoreProvider).bestOf(GameIds.vowelTarget);
    return GameScaffold(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            ScoreHud(
              title: 'Hareke Hedef',
              score: _score,
              best: max(best, _score),
              combo: _combo,
              onBack: () {
                _save();
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: _target.color.withOpacity(0.25),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _target.color),
              ),
              child: Text(
                'HEDEF: ${_target.nameTr}  ${_target.diacritic}',
                style: TextStyle(
                  color: _target.color,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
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
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  return Stack(
                    children: [
                      for (final f in _floaters)
                        Positioned(
                          left: f.x * (box.maxWidth - 64),
                          top: f.y * box.maxHeight,
                          child: GestureDetector(
                            onTap: () => _tap(f),
                            child: Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: f.vowel.color.withOpacity(0.3),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: f.vowel.color,
                                  width: 2.5,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'ا${f.vowel.diacritic}',
                                textDirection: TextDirection.rtl,
                                style: arabicLetterStyle(
                                  fontSize: 28,
                                  color: Colors.white,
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

class _FloatingVowel {
  _FloatingVowel({
    required this.vowel,
    required this.x,
    required this.y,
    required this.speed,
  });
  Vowel vowel;
  double x;
  double y;
  double speed;
}

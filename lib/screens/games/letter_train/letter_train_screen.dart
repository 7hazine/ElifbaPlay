import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../controllers/score_controller.dart';
import '../../../core/theme/arabic_text.dart';
import '../../../core/theme/game_palette.dart';
import '../../../data/letter_database.dart';
import '../../../models/letter.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/score_hud.dart';

/// Harf Treni — elifba sırasındaki eksik vagonu tamamla.
class LetterTrainScreen extends ConsumerStatefulWidget {
  const LetterTrainScreen({super.key});

  @override
  ConsumerState<LetterTrainScreen> createState() => _LetterTrainScreenState();
}

class _LetterTrainScreenState extends ConsumerState<LetterTrainScreen>
    with SingleTickerProviderStateMixin {
  final _rng = Random();
  late List<Letter> _sequence;
  late int _missingIndex;
  late List<Letter> _options;
  int _score = 0;
  int _combo = 0;
  int _comboPeak = 0;
  bool _departing = false;
  String? _msg;
  late final AnimationController _trainSlide;

  @override
  void initState() {
    super.initState();
    _trainSlide = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _next();
  }

  @override
  void dispose() {
    _save();
    _trainSlide.dispose();
    super.dispose();
  }

  void _save() {
    ref.read(scoreProvider.notifier).commitSession(
          gameId: GameIds.letterTrain,
          sessionScore: _score,
          starsEarned: 1 + _score ~/ 200,
          comboPeak: _comboPeak,
        );
  }

  void _next() {
    final all = LetterDatabase.all;
    // 4 vagonluk ardışık dilim.
    final start = _rng.nextInt(all.length - 4);
    _sequence = all.sublist(start, start + 4);
    _missingIndex = 1 + _rng.nextInt(2); // baş/son değil, orta vagonlar
    final correct = _sequence[_missingIndex];
    final wrong = <Letter>{};
    while (wrong.length < 2) {
      final l = all[_rng.nextInt(all.length)];
      if (l.id != correct.id && !_sequence.contains(l)) wrong.add(l);
    }
    _options = [correct, ...wrong]..shuffle(_rng);
    _departing = false;
    _msg = null;
    _trainSlide.value = 0;
  }

  Future<void> _pick(Letter letter) async {
    if (_departing) return;
    final correct = _sequence[_missingIndex];
    final audio = ref.read(audioServiceProvider);
    if (letter.id == correct.id) {
      setState(() {
        _departing = true;
        _combo++;
        if (_combo > _comboPeak) _comboPeak = _combo;
        final gain = 60 + (_combo - 1) * 20;
        _score += gain;
        _msg = 'Tren yola çıktı! +$gain';
      });
      await audio.playSuccess();
      await audio.playLetterWithDuck(correct.audioPath);
      await _trainSlide.forward();
      if (mounted) setState(_next);
    } else {
      setState(() {
        _combo = 0;
        _msg = 'Sıraya iyi bak — hangisi eksik?';
      });
      await audio.playSoftTap();
    }
  }

  @override
  Widget build(BuildContext context) {
    final best = ref.watch(scoreProvider).bestOf(GameIds.letterTrain);
    return GameScaffold(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            ScoreHud(
              title: 'Harf Treni',
              score: _score,
              best: max(best, _score),
              combo: _combo,
              onBack: () {
                _save();
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 10),
            Text(
              _msg ?? 'Eksik vagonu tamamla (elifba sırası)',
              style: TextStyle(
                color: _departing
                    ? GamePalette.accentLime
                    : GamePalette.textDim,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Spacer(),
            // Tren
            AnimatedBuilder(
              animation: _trainSlide,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(
                    _trainSlide.value * MediaQuery.of(context).size.width,
                    0,
                  ),
                  child: child,
                );
              },
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                reverse: true,
                child: Row(
                  textDirection: TextDirection.rtl,
                  children: [
                    // Lokomotif
                    Container(
                      width: 66,
                      height: 84,
                      margin: const EdgeInsets.only(left: 4),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            GamePalette.accentPink,
                            Color(0xFFD84A7F),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(Icons.train_rounded,
                          color: Colors.white, size: 38),
                    ),
                    // Vagonlar (RTL: elifba sırası sağdan)
                    for (var i = 0; i < _sequence.length; i++)
                      _Wagon(
                        letter: i == _missingIndex && !_departing
                            ? null
                            : _sequence[i],
                        highlight: i == _missingIndex,
                      ),
                  ],
                ),
              ),
            ),
            // Ray
            Container(
              height: 8,
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                color: GamePalette.panelSoft,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const Spacer(),
            // Seçenekler
            Row(
              children: _options.map((l) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Material(
                      color: GamePalette.panel,
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => _pick(l),
                        child: Container(
                          height: 92,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color:
                                  GamePalette.accentGold.withOpacity(0.55),
                              width: 2,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                l.arabic,
                                textDirection: TextDirection.rtl,
                                style: arabicLetterStyle(
                                  fontSize: 34,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                l.latin,
                                style: const TextStyle(
                                  color: GamePalette.textDim,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _Wagon extends StatelessWidget {
  const _Wagon({required this.letter, required this.highlight});

  final Letter? letter;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 72,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: letter == null
            ? GamePalette.gridEmpty
            : GamePalette.panelSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlight
              ? GamePalette.accentGold
              : GamePalette.gridLine,
          width: highlight ? 2.5 : 1.5,
        ),
        boxShadow: highlight
            ? [
                BoxShadow(
                  color: GamePalette.accentGold.withOpacity(0.35),
                  blurRadius: 10,
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: letter == null
          ? const Text(
              '?',
              style: TextStyle(
                color: GamePalette.accentGold,
                fontWeight: FontWeight.w900,
                fontSize: 30,
              ),
            )
          : Text(
              letter!.arabic,
              textDirection: TextDirection.rtl,
              style: arabicLetterStyle(fontSize: 30, color: Colors.white),
            ),
    );
  }
}

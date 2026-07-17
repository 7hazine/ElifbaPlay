import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../controllers/score_controller.dart';
import '../../../core/theme/arabic_text.dart';
import '../../../core/theme/game_palette.dart';
import '../../../data/letter_database.dart';
import '../../../models/letter.dart';
import '../../../models/vowel.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/score_hud.dart';

/// Hece kurucu: harf + hareke → doğru heceyi seç (ba / bi / bu).
class SyllableBuilderScreen extends ConsumerStatefulWidget {
  const SyllableBuilderScreen({super.key});

  @override
  ConsumerState<SyllableBuilderScreen> createState() =>
      _SyllableBuilderScreenState();
}

class _SyllableBuilderScreenState extends ConsumerState<SyllableBuilderScreen> {
  final _rng = Random();
  late Letter _letter;
  late Vowel _vowel;
  late List<String> _options;
  int _score = 0;
  int _combo = 0;
  int _comboPeak = 0;
  String? _feedback;

  @override
  void initState() {
    super.initState();
    _next();
  }

  @override
  void dispose() {
    _save();
    super.dispose();
  }

  void _save() {
    ref.read(scoreProvider.notifier).commitSession(
          gameId: GameIds.syllableBuilder,
          sessionScore: _score,
          starsEarned: 1 + _score ~/ 150,
          comboPeak: _comboPeak,
        );
  }

  void _next() {
    _letter = LetterDatabase.all[_rng.nextInt(LetterDatabase.all.length)];
    _vowel = VowelCatalog
        .basketVowels[_rng.nextInt(VowelCatalog.basketVowels.length)];
    final correct = _letter.withVowelGlyph(_vowel);
    final wrong = <String>{};
    while (wrong.length < 2) {
      final l = LetterDatabase.all[_rng.nextInt(LetterDatabase.all.length)];
      final v = VowelCatalog
          .basketVowels[_rng.nextInt(VowelCatalog.basketVowels.length)];
      final g = l.withVowelGlyph(v);
      if (g != correct) wrong.add(g);
    }
    _options = [correct, ...wrong]..shuffle(_rng);
    _feedback = null;
  }

  Future<void> _pick(String glyph) async {
    final correct = _letter.withVowelGlyph(_vowel);
    final audio = ref.read(audioServiceProvider);
    if (glyph == correct) {
      setState(() {
        _combo++;
        if (_combo > _comboPeak) _comboPeak = _combo;
        final gain = 40 + (_combo - 1) * 15;
        _score += gain;
        _feedback = 'Doğru! +$gain';
      });
      await audio.playSuccess();
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) setState(_next);
    } else {
      setState(() {
        _combo = 0;
        _feedback = 'Tekrar dene — hedef: ${_vowel.nameTr}';
      });
      await audio.playSoftTap();
    }
  }

  @override
  Widget build(BuildContext context) {
    final best = ref.watch(scoreProvider).bestOf(GameIds.syllableBuilder);
    return GameScaffold(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            ScoreHud(
              title: 'Hece Ustası',
              score: _score,
              best: max(best, _score),
              combo: _combo,
              onBack: () {
                _save();
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: GamePalette.panel,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: GamePalette.gridLine),
              ),
              child: Column(
                children: [
                  const Text(
                    'Bu heceyi bul',
                    style: TextStyle(
                      color: GamePalette.textDim,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_letter.latin} + ${_vowel.nameTr}',
                    style: const TextStyle(
                      color: GamePalette.accentGold,
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _letter.withVowelGlyph(_vowel),
                    textDirection: TextDirection.rtl,
                    style: arabicLetterStyle(
                      fontSize: 72,
                      color: GamePalette.accentCyan,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => ref
                        .read(audioServiceProvider)
                        .playLetterWithDuck(_letter.audioPath),
                    icon: const Icon(Icons.volume_up_rounded,
                        color: GamePalette.accentCyan),
                    label: const Text('Dinle',
                        style: TextStyle(color: GamePalette.accentCyan)),
                  ),
                ],
              ),
            ),
            if (_feedback != null) ...[
              const SizedBox(height: 12),
              Text(
                _feedback!,
                style: const TextStyle(
                  color: GamePalette.accentLime,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
            const Spacer(),
            Row(
              children: _options.map((g) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: InkWell(
                      onTap: () => _pick(g),
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        height: 88,
                        decoration: BoxDecoration(
                          color: GamePalette.panelSoft,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: GamePalette.accentPurple.withOpacity(0.5),
                            width: 2,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          g,
                          textDirection: TextDirection.rtl,
                          style: arabicLetterStyle(
                            fontSize: 36,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

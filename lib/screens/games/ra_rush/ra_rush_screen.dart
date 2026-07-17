import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../controllers/score_controller.dart';
import '../../../core/theme/arabic_text.dart';
import '../../../core/theme/game_palette.dart';
import '../../../data/letter_database.dart';
import '../../../models/vowel.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/game_over_dialog.dart';
import '../../../widgets/score_hud.dart';

/// Ra Rush — Esre/Üstün/Ötre hızlı seçim, ince-kalın kuralı.
class RaRushScreen extends ConsumerStatefulWidget {
  const RaRushScreen({super.key});

  @override
  ConsumerState<RaRushScreen> createState() => _RaRushScreenState();
}

class _RaRushScreenState extends ConsumerState<RaRushScreen> {
  final _rng = Random();
  late Vowel _target;
  late bool _wantInce;
  int _score = 0;
  int _combo = 0;
  int _comboPeak = 0;
  int _misses = 0;
  bool _gameOver = false;
  bool _committed = false;
  String? _msg;

  static const _maxMiss = 3;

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
    if (_committed) return;
    _committed = true;
    ref.read(scoreProvider.notifier).commitSession(
          gameId: GameIds.raRush,
          sessionScore: _score,
          starsEarned: 1 + _score ~/ 200,
          comboPeak: _comboPeak,
        );
  }

  void _next() {
    final vowels = VowelCatalog.basketVowels;
    _target = vowels[_rng.nextInt(vowels.length)];
    _wantInce = _target.type == VowelType.esre;
    _msg = null;
  }

  Future<void> _endGame() async {
    if (_gameOver) return;
    setState(() => _gameOver = true);
    _save();
    final action = await showGameOverDialog(
      context,
      ref,
      score: _score,
      title: 'Ra Rush Bitti!',
    );
    if (!mounted) return;
    if (action == GameOverAction.retry) {
      setState(() {
        _score = 0;
        _combo = 0;
        _comboPeak = 0;
        _misses = 0;
        _committed = false;
        _gameOver = false;
        _next();
      });
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _pick(bool chooseInce) async {
    if (_gameOver) return;
    final audio = ref.read(audioServiceProvider);
    final ok = chooseInce == _wantInce;
    if (ok) {
      setState(() {
        _combo++;
        if (_combo > _comboPeak) _comboPeak = _combo;
        final gain = 70 + (_combo - 1) * 25;
        _score += gain;
        _msg = 'Ra ${_wantInce ? 'ince' : 'kalın'}! +$gain';
      });
      await audio.playSuccess();
      final path = _wantInce
          ? LetterDatabase.ra.audioPathInce!
          : LetterDatabase.ra.audioPathKalin!;
      await audio.playLetterWithDuck(path);
      await Future.delayed(const Duration(milliseconds: 400));
      if (mounted && !_gameOver) setState(_next);
    } else {
      setState(() {
        _combo = 0;
        _misses++;
        _msg = _wantInce
            ? 'Esre → ince (mavi) · ${_maxMiss - _misses} hak'
            : 'Üstün/Ötre → kalın (turuncu) · ${_maxMiss - _misses} hak';
      });
      await audio.playSoftTap();
      if (_misses >= _maxMiss) await _endGame();
    }
  }

  @override
  Widget build(BuildContext context) {
    final best = ref.watch(scoreProvider).bestOf(GameIds.raRush);
    final ra = LetterDatabase.ra;
    return GameScaffold(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            ScoreHud(
              title: 'Ra Rush',
              score: _score,
              best: max(best, _score),
              combo: _combo,
              onBack: () {
                _save();
                Navigator.pop(context);
              },
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _maxMiss,
                (i) => Icon(
                  i < _maxMiss - _misses
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: GamePalette.accentPink,
                ),
              ),
            ),
            const Spacer(),
            Text(
              'ر${_target.diacritic}',
              textDirection: TextDirection.rtl,
              style: arabicLetterStyle(
                fontSize: 96,
                color: GamePalette.accentPurple,
              ),
            ),
            Text(
              'Ra + ${_target.nameTr}',
              style: const TextStyle(
                color: GamePalette.text,
                fontWeight: FontWeight.w900,
                fontSize: 22,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _msg ?? 'İnce mi kalın mı?',
              style: TextStyle(
                color: _combo > 0
                    ? GamePalette.accentLime
                    : GamePalette.textDim,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: _BigChoice(
                    label: 'İNCE',
                    subtitle: 'Mavi',
                    color: GamePalette.accentCyan,
                    onTap: () => _pick(true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _BigChoice(
                    label: 'KALIN',
                    subtitle: 'Turuncu',
                    color: GamePalette.accentOrange,
                    onTap: () => _pick(false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Ses: ${ra.latin}',
              style: const TextStyle(color: GamePalette.textDim),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _BigChoice extends StatelessWidget {
  const _BigChoice({
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          color: color.withOpacity(0.2),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: color, width: 2.5),
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w900,
                fontSize: 26,
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(
                color: color.withOpacity(0.8),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

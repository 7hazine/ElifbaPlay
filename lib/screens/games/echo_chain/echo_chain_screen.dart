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

/// Echo zinciri: duyulan harf sırasını tekrarla.
class EchoChainScreen extends ConsumerStatefulWidget {
  const EchoChainScreen({super.key});

  @override
  ConsumerState<EchoChainScreen> createState() => _EchoChainScreenState();
}

class _EchoChainScreenState extends ConsumerState<EchoChainScreen> {
  final _rng = Random();
  late List<Letter> _choices;
  List<Letter> _chain = [];
  int _expectIndex = 0;
  bool _listening = false;
  int _score = 0;
  int _combo = 0;
  int _comboPeak = 0;
  int _round = 1;
  int _misses = 0;
  bool _gameOver = false;
  bool _committed = false;
  String? _msg;

  static const _maxMiss = 3;

  @override
  void initState() {
    super.initState();
    _setup();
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
          gameId: GameIds.echoChain,
          sessionScore: _score,
          starsEarned: 1 + _round ~/ 3,
          comboPeak: _comboPeak,
        );
  }

  void _setup() {
    final pool = List<Letter>.from(LetterDatabase.all)..shuffle(_rng);
    _choices = pool.take(4).toList();
    _chain = [_choices[_rng.nextInt(_choices.length)]];
    _expectIndex = 0;
    _msg = 'Dinle, sonra sırayı dokun';
  }

  Future<void> _endGame() async {
    if (_gameOver) return;
    setState(() => _gameOver = true);
    _save();
    final action = await showGameOverDialog(
      context,
      ref,
      score: _score,
      title: 'Echo Zinciri Bitti!',
    );
    if (!mounted) return;
    if (action == GameOverAction.retry) {
      setState(() {
        _score = 0;
        _combo = 0;
        _comboPeak = 0;
        _round = 1;
        _misses = 0;
        _committed = false;
        _gameOver = false;
        _setup();
      });
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _playChain() async {
    if (_gameOver) return;
    setState(() => _listening = true);
    final audio = ref.read(audioServiceProvider);
    for (final l in _chain) {
      if (!mounted) return;
      await audio.playLetterWithDuck(l.audioPath);
      await Future.delayed(const Duration(milliseconds: 450));
    }
    if (mounted) {
      setState(() {
        _listening = false;
        _msg = 'Şimdi sırayı tekrarla';
      });
    }
  }

  Future<void> _tap(Letter letter) async {
    if (_listening || _gameOver) return;
    final audio = ref.read(audioServiceProvider);
    await audio.playSoftTap();
    if (letter.id != _chain[_expectIndex].id) {
      setState(() {
        _combo = 0;
        _expectIndex = 0;
        _misses++;
        _msg = 'Yanlış! ${_maxMiss - _misses} hakkın kaldı';
      });
      if (_misses >= _maxMiss) await _endGame();
      return;
    }
    setState(() => _expectIndex++);
    if (_expectIndex >= _chain.length) {
      setState(() {
        _combo++;
        if (_combo > _comboPeak) _comboPeak = _combo;
        final gain = 60 * _chain.length + _combo * 10;
        _score += gain;
        _round++;
        _msg = 'Zincir tamam! +$gain';
        _chain = [
          ..._chain,
          _choices[_rng.nextInt(_choices.length)],
        ];
        _expectIndex = 0;
      });
      await audio.playSuccess();
    }
  }

  @override
  Widget build(BuildContext context) {
    final best = ref.watch(scoreProvider).bestOf(GameIds.echoChain);
    return GameScaffold(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            ScoreHud(
              title: 'Echo Zinciri',
              score: _score,
              best: max(best, _score),
              combo: _combo,
              onBack: () {
                _save();
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 8),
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
            const SizedBox(height: 8),
            Text(
              'Tur $_round · Zincir ${_chain.length}',
              style: const TextStyle(
                color: GamePalette.accentGold,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              _msg ?? '',
              style: const TextStyle(
                color: GamePalette.textDim,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _listening || _gameOver ? null : _playChain,
              style: FilledButton.styleFrom(
                backgroundColor: GamePalette.accentCyan,
                foregroundColor: GamePalette.bgBottom,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              ),
              icon: Icon(_listening ? Icons.hearing : Icons.play_arrow_rounded),
              label: Text(_listening ? 'Dinleniyor…' : 'Zinciri Çal'),
            ),
            const Spacer(),
            GridView.count(
              shrinkWrap: true,
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              children: _choices.map((l) {
                return InkWell(
                  onTap: () => _tap(l),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    decoration: BoxDecoration(
                      color: GamePalette.panel,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: GamePalette.accentPurple),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      l.arabic,
                      textDirection: TextDirection.rtl,
                      style: arabicLetterStyle(
                        fontSize: 42,
                        color: Colors.white,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

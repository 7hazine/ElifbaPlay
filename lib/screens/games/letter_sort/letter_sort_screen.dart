import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../controllers/score_controller.dart';
import '../../../core/theme/arabic_text.dart';
import '../../../core/theme/game_palette.dart';
import '../../../data/letter_database.dart';
import '../../../models/letter.dart';
import '../../../models/letter_category.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/score_hud.dart';

/// İnce / Kalın harfleri doğru kutuya sürükle — skorlu.
class LetterSortScreen extends ConsumerStatefulWidget {
  const LetterSortScreen({super.key});

  @override
  ConsumerState<LetterSortScreen> createState() => _LetterSortScreenState();
}

class _LetterSortScreenState extends ConsumerState<LetterSortScreen> {
  final _rng = Random();
  late List<Letter> _queue;
  int _score = 0;
  int _combo = 0;
  int _comboPeak = 0;
  String? _msg;

  @override
  void initState() {
    super.initState();
    _deal();
  }

  @override
  void dispose() {
    _save();
    super.dispose();
  }

  void _save() {
    ref.read(scoreProvider.notifier).commitSession(
          gameId: GameIds.letterSort,
          sessionScore: _score,
          starsEarned: 1 + _score ~/ 200,
          comboPeak: _comboPeak,
        );
  }

  void _deal() {
    final pool = LetterDatabase.all
        .where((l) => l.category != LetterCategory.dinamik)
        .toList()
      ..shuffle(_rng);
    _queue = pool.take(12).toList();
  }

  Future<void> _drop(Letter letter, LetterCategory bin) async {
    final ok = letter.category == bin;
    final audio = ref.read(audioServiceProvider);
    if (ok) {
      setState(() {
        _queue.remove(letter);
        _combo++;
        if (_combo > _comboPeak) _comboPeak = _combo;
        final gain = 50 + (_combo > 1 ? (_combo - 1) * 20 : 0);
        _score += gain;
        _msg = '+$gain';
      });
      await audio.playSuccess();
      if (_queue.isEmpty) {
        setState(() {
          _msg = 'Tur tamam! 🌟';
          _deal();
        });
      }
    } else {
      setState(() {
        _combo = 0;
        _msg = 'Bu ${bin == LetterCategory.ince ? 'İnce' : 'Kalın'} kutusu';
      });
      await audio.playSoftTap();
    }
  }

  @override
  Widget build(BuildContext context) {
    final best = ref.watch(scoreProvider).bestOf(GameIds.letterSort);
    return GameScaffold(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            ScoreHud(
              title: 'Harf Sırala',
              score: _score,
              best: max(best, _score),
              combo: _combo,
              onBack: () {
                _save();
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 16),
            Text(
              _msg ?? 'Harfi doğru kutuya bırak',
              style: TextStyle(
                color: _combo > 1
                    ? GamePalette.accentPink
                    : GamePalette.textDim,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: _queue.take(8).map((letter) {
                  return Draggable<Letter>(
                    data: letter,
                    feedback: _LetterChip(letter: letter, glow: true),
                    childWhenDragging: Opacity(
                      opacity: 0.3,
                      child: _LetterChip(letter: letter),
                    ),
                    child: _LetterChip(letter: letter),
                  );
                }).toList(),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: _Bin(
                    label: 'İNCE',
                    color: GamePalette.accentCyan,
                    onAccept: (l) => _drop(l, LetterCategory.ince),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Bin(
                    label: 'KALIN',
                    color: GamePalette.accentOrange,
                    onAccept: (l) => _drop(l, LetterCategory.kalin),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LetterChip extends StatelessWidget {
  const _LetterChip({required this.letter, this.glow = false});
  final Letter letter;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final color = letter.category == LetterCategory.ince
        ? GamePalette.accentCyan
        : GamePalette.accentOrange;
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: color.withOpacity(0.25),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color, width: 2),
        boxShadow: glow
            ? [BoxShadow(color: color.withOpacity(0.5), blurRadius: 12)]
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        letter.arabic,
        textDirection: TextDirection.rtl,
        style: arabicLetterStyle(fontSize: 28, color: Colors.white),
      ),
    );
  }
}

class _Bin extends StatelessWidget {
  const _Bin({
    required this.label,
    required this.color,
    required this.onAccept,
  });
  final String label;
  final Color color;
  final ValueChanged<Letter> onAccept;

  @override
  Widget build(BuildContext context) {
    return DragTarget<Letter>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (d) => onAccept(d.data),
      builder: (context, cand, _) {
        final hot = cand.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 110,
          decoration: BoxDecoration(
            color: color.withOpacity(hot ? 0.35 : 0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color, width: hot ? 3 : 2),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 22,
              letterSpacing: 1.5,
            ),
          ),
        );
      },
    );
  }
}

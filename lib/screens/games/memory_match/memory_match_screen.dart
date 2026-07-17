import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../controllers/score_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/game_palette.dart';
import '../../../data/letter_database.dart';
import '../../../models/letter.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/game_over_dialog.dart';

class _CardItem {
  _CardItem({required this.id, required this.letter});

  final String id;
  final Letter letter;
  bool faceUp = false;
  bool matched = false;
}

/// Hafıza Bahçesi — harf çiftlerini eşleştir.
class MemoryMatchScreen extends ConsumerStatefulWidget {
  const MemoryMatchScreen({super.key});

  @override
  ConsumerState<MemoryMatchScreen> createState() => _MemoryMatchScreenState();
}

class _MemoryMatchScreenState extends ConsumerState<MemoryMatchScreen> {
  late List<_CardItem> _cards;
  int? _firstIndex;
  bool _busy = false;
  int _matches = 0;
  int _score = 0;
  int _misses = 0;
  bool _gameOver = false;
  bool _committed = false;

  static const _maxMiss = 3;

  @override
  void initState() {
    super.initState();
    _deal(keepScore: false);
  }

  void _deal({required bool keepScore}) {
    final pool = List<Letter>.from(LetterDatabase.all)..shuffle(Random());
    final picked = pool.take(6).toList();
    final items = <_CardItem>[];
    for (final l in picked) {
      items.add(_CardItem(id: '${l.id}_a', letter: l));
      items.add(_CardItem(id: '${l.id}_b', letter: l));
    }
    items.shuffle(Random());
    _cards = items;
    _firstIndex = null;
    _busy = false;
    _matches = 0;
    if (!keepScore) {
      _score = 0;
      _misses = 0;
      _committed = false;
      _gameOver = false;
    }
  }

  void _save() {
    if (_committed) return;
    _committed = true;
    ref.read(scoreProvider.notifier).commitSession(
          gameId: GameIds.memory,
          sessionScore: _score,
          starsEarned: 1 + _matches,
        );
  }

  Future<void> _endGame() async {
    if (_gameOver) return;
    setState(() => _gameOver = true);
    _save();
    final action = await showGameOverDialog(
      context,
      ref,
      score: _score,
      title: 'Hafıza Bitti!',
    );
    if (!mounted) return;
    if (action == GameOverAction.retry) {
      setState(() => _deal(keepScore: false));
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _tap(int index) async {
    if (_busy || _gameOver) return;
    final card = _cards[index];
    if (card.faceUp || card.matched) return;

    setState(() => card.faceUp = true);
    await ref.read(audioServiceProvider).playLetterWithDuck(card.letter.audioPath);

    if (_firstIndex == null) {
      _firstIndex = index;
      return;
    }

    _busy = true;
    final first = _cards[_firstIndex!];
    if (first.letter.id == card.letter.id) {
      setState(() {
        first.matched = true;
        card.matched = true;
        _matches++;
        _score += 40;
        _firstIndex = null;
        _busy = false;
      });
      await ref.read(audioServiceProvider).playSuccess();

      if (_matches >= 6) {
        await Future.delayed(const Duration(milliseconds: 500));
        if (!mounted || _gameOver) return;
        setState(() => _deal(keepScore: true));
      }
    } else {
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      setState(() {
        first.faceUp = false;
        card.faceUp = false;
        _firstIndex = null;
        _busy = false;
        _misses++;
      });
      await ref.read(audioServiceProvider).playSoftTap();
      if (_misses >= _maxMiss) await _endGame();
    }
  }

  @override
  void dispose() {
    _save();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lavender,
      appBar: AppBar(
        title: const Text('Hafıza Bahçesi'),
        backgroundColor: Colors.transparent,
        actions: [
          ...List.generate(
            _maxMiss,
            (i) => Padding(
              padding: const EdgeInsets.only(right: 2),
              child: Icon(
                i < _maxMiss - _misses
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: GamePalette.accentPink,
                size: 22,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12, left: 8),
            child: Center(
              child: Text(
                '$_score',
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
              ),
            ),
          ),
        ],
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
        ),
        itemCount: _cards.length,
        itemBuilder: (context, i) {
          final c = _cards[i];
          return GestureDetector(
            onTap: () => _tap(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              decoration: BoxDecoration(
                color: c.matched
                    ? AppColors.successSoft
                    : c.faceUp
                        ? AppColors.white
                        : AppColors.dinamikSoft,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: c.matched
                      ? AppColors.success
                      : AppColors.dinamikPrimary.withOpacity(0.4),
                  width: 2.5,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                c.faceUp || c.matched ? c.letter.arabic : '?',
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontSize: c.faceUp || c.matched ? 40 : 28,
                  fontWeight: FontWeight.w800,
                  color: c.matched
                      ? AppColors.success
                      : AppColors.dinamikPrimary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

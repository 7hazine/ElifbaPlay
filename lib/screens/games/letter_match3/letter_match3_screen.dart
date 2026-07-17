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

/// Harf Eşle — 3'lü eşleştirme (match-3), hamle bitince / 3 hata = bitti.
class LetterMatch3Screen extends ConsumerStatefulWidget {
  const LetterMatch3Screen({super.key});

  @override
  ConsumerState<LetterMatch3Screen> createState() => _LetterMatch3ScreenState();
}

class _LetterMatch3ScreenState extends ConsumerState<LetterMatch3Screen> {
  static const _rows = 6;
  static const _cols = 6;
  static const _maxWrong = 3;

  final _rng = Random();
  late List<Letter> _pool;
  late List<List<Letter?>> _grid;
  int? _selR;
  int? _selC;
  int _score = 0;
  int _combo = 0;
  int _comboPeak = 0;
  int _wrong = 0;
  int _moves = 24;
  bool _gameOver = false;
  bool _committed = false;

  @override
  void initState() {
    super.initState();
    _pool = (List<Letter>.from(LetterDatabase.all)..shuffle(_rng)).take(5).toList();
    _grid = List.generate(
      _rows,
      (_) => List.generate(_cols, (_) => _pool[_rng.nextInt(_pool.length)]),
    );
    _clearInitialMatches();
  }

  void _clearInitialMatches() {
    for (var guard = 0; guard < 20; guard++) {
      final m = _findMatches();
      if (m.isEmpty) break;
      for (final p in m) {
        _grid[p.$1][p.$2] = _pool[_rng.nextInt(_pool.length)];
      }
    }
  }

  Set<(int, int)> _findMatches() {
    final matched = <(int, int)>{};
    for (var r = 0; r < _rows; r++) {
      for (var c = 0; c < _cols - 2; c++) {
        final a = _grid[r][c];
        if (a == null) continue;
        if (_grid[r][c + 1]?.id == a.id && _grid[r][c + 2]?.id == a.id) {
          matched.addAll([(r, c), (r, c + 1), (r, c + 2)]);
          var k = c + 3;
          while (k < _cols && _grid[r][k]?.id == a.id) {
            matched.add((r, k));
            k++;
          }
        }
      }
    }
    for (var c = 0; c < _cols; c++) {
      for (var r = 0; r < _rows - 2; r++) {
        final a = _grid[r][c];
        if (a == null) continue;
        if (_grid[r + 1][c]?.id == a.id && _grid[r + 2][c]?.id == a.id) {
          matched.addAll([(r, c), (r + 1, c), (r + 2, c)]);
          var k = r + 3;
          while (k < _rows && _grid[k][c]?.id == a.id) {
            matched.add((k, c));
            k++;
          }
        }
      }
    }
    return matched;
  }

  void _gravity() {
    for (var c = 0; c < _cols; c++) {
      final stack = <Letter>[];
      for (var r = _rows - 1; r >= 0; r--) {
        final cell = _grid[r][c];
        if (cell != null) stack.add(cell);
      }
      for (var r = _rows - 1; r >= 0; r--) {
        final idx = _rows - 1 - r;
        _grid[r][c] =
            idx < stack.length ? stack[idx] : _pool[_rng.nextInt(_pool.length)];
      }
    }
  }

  Future<void> _resolve() async {
    var chain = 0;
    while (true) {
      final m = _findMatches();
      if (m.isEmpty) break;
      chain++;
      _combo = chain;
      if (_combo > _comboPeak) _comboPeak = _combo;
      _score += m.length * 8 * chain;
      for (final p in m) {
        _grid[p.$1][p.$2] = null;
      }
      setState(() {});
      await Future.delayed(const Duration(milliseconds: 180));
      _gravity();
      setState(() {});
      await Future.delayed(const Duration(milliseconds: 120));
    }
    if (chain > 0) {
      await ref.read(audioServiceProvider).playSuccess();
    }
  }

  Future<void> _tap(int r, int c) async {
    if (_gameOver) return;
    if (_selR == null) {
      setState(() {
        _selR = r;
        _selC = c;
      });
      return;
    }
    final sr = _selR!;
    final sc = _selC!;
    final adj = (r - sr).abs() + (c - sc).abs() == 1;
    if (!adj) {
      setState(() {
        _selR = r;
        _selC = c;
      });
      return;
    }
    // Swap
    final tmp = _grid[r][c];
    _grid[r][c] = _grid[sr][sc];
    _grid[sr][sc] = tmp;
    _selR = null;
    _selC = null;
    _moves--;
    setState(() {});

    final m = _findMatches();
    if (m.isEmpty) {
      // geri al
      final t2 = _grid[r][c];
      _grid[r][c] = _grid[sr][sc];
      _grid[sr][sc] = t2;
      _wrong++;
      _combo = 0;
      await ref.read(audioServiceProvider).playSoftTap();
      setState(() {});
      if (_wrong >= _maxWrong || _moves <= 0) {
        await _endGame();
      }
      return;
    }
    await _resolve();
    if (_moves <= 0) await _endGame();
  }

  Future<void> _endGame() async {
    if (_gameOver) return;
    setState(() => _gameOver = true);
    _save();
    final action = await showGameOverDialog(
      context,
      ref,
      score: _score,
      title: 'Harf Eşle Bitti!',
    );
    if (!mounted) return;
    if (action == GameOverAction.retry) {
      setState(() {
        _score = 0;
        _combo = 0;
        _comboPeak = 0;
        _wrong = 0;
        _moves = 24;
        _committed = false;
        _gameOver = false;
        _pool =
            (List<Letter>.from(LetterDatabase.all)..shuffle(_rng)).take(5).toList();
        _grid = List.generate(
          _rows,
          (_) => List.generate(_cols, (_) => _pool[_rng.nextInt(_pool.length)]),
        );
        _clearInitialMatches();
      });
    } else {
      Navigator.pop(context);
    }
  }

  void _save() {
    if (_committed) return;
    _committed = true;
    ref.read(scoreProvider.notifier).commitSession(
          gameId: GameIds.letterMatch3,
          sessionScore: _score,
          starsEarned: 1 + _score ~/ 120,
          comboPeak: _comboPeak,
        );
  }

  @override
  void dispose() {
    _save();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF3E0),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 12, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                  Expanded(
                    child: ScoreHud(
                      score: _score,
                      best: ref.watch(scoreProvider).bestOf(GameIds.letterMatch3),
                      combo: _combo,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(
                    'Hamle: $_moves',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  const Spacer(),
                  ...List.generate(
                    _maxWrong,
                    (i) => Icon(
                      i < _maxWrong - _wrong
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: GamePalette.accentPink,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: _cols,
                      mainAxisSpacing: 4,
                      crossAxisSpacing: 4,
                    ),
                    itemCount: _rows * _cols,
                    itemBuilder: (context, i) {
                      final r = i ~/ _cols;
                      final c = i % _cols;
                      final letter = _grid[r][c];
                      final selected = _selR == r && _selC == c;
                      final color = GamePalette
                          .blockColors[(letter?.id.hashCode ?? 0).abs() %
                              GamePalette.blockColors.length];
                      return GestureDetector(
                        onTap: () => _tap(r, c),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.85),
                            borderRadius: BorderRadius.circular(12),
                            border: selected
                                ? Border.all(color: Colors.white, width: 3)
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: letter == null
                              ? null
                              : Text(
                                  letter.arabic,
                                  style: arabicLetterStyle(
                                    fontSize: 22,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: Text(
                '3 aynı harfi yatay/dikey eşleştir!',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

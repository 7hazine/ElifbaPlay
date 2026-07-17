import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../controllers/score_controller.dart';
import '../../../core/theme/arabic_text.dart';
import '../../../core/theme/game_palette.dart';
import '../../../data/letter_database.dart';
import '../../../models/letter.dart';
import '../../../models/vowel.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/score_hud.dart';

const _gridSize = 8;

@immutable
class GridCell {
  const GridCell({this.glyph, this.color});

  final String? glyph;
  final Color? color;

  bool get isEmpty => glyph == null;
}

@immutable
class BlastPiece {
  const BlastPiece({
    required this.id,
    required this.shape,
    required this.glyph,
    required this.color,
    required this.letter,
    required this.vowel,
  });

  final String id;
  final List<Point<int>> shape; // relative cells
  final String glyph;
  final Color color;
  final Letter letter;
  final Vowel vowel;
}

/// Block Blast tarzı Elifba ızgarası — satır/sütun temizle, combo skor.
class BlockBlastScreen extends ConsumerStatefulWidget {
  const BlockBlastScreen({super.key});

  @override
  ConsumerState<BlockBlastScreen> createState() => _BlockBlastScreenState();
}

class _BlockBlastScreenState extends ConsumerState<BlockBlastScreen> {
  final _rng = Random();
  late List<List<GridCell>> _grid;
  late List<BlastPiece?> _tray;
  int _score = 0;
  int _combo = 0;
  int _comboPeak = 0;
  int _clears = 0;
  String? _popup;
  Color _popupColor = GamePalette.accentCyan;
  late final ConfettiController _confetti;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 1));
    _resetBoard(keepScore: false);
  }

  @override
  void dispose() {
    _commitScore();
    _confetti.dispose();
    super.dispose();
  }

  void _commitScore() {
    if (_score <= 0) return;
    ref.read(scoreProvider.notifier).commitSession(
          gameId: GameIds.blockBlast,
          sessionScore: _score,
          starsEarned: 1 + (_clears ~/ 5),
          comboPeak: _comboPeak,
        );
  }

  void _resetBoard({required bool keepScore}) {
    _grid = List.generate(
      _gridSize,
      (_) => List.generate(_gridSize, (_) => const GridCell()),
    );
    _tray = [_makePiece(), _makePiece(), _makePiece()];
    if (!keepScore) {
      _score = 0;
      _combo = 0;
      _comboPeak = 0;
      _clears = 0;
    }
    _popup = null;
  }

  BlastPiece _makePiece() {
    final letter = LetterDatabase.all[_rng.nextInt(LetterDatabase.all.length)];
    final vowel = VowelCatalog
        .basketVowels[_rng.nextInt(VowelCatalog.basketVowels.length)];
    final shapes = <List<Point<int>>>[
      [const Point(0, 0)],
      [const Point(0, 0), const Point(0, 1)],
      [const Point(0, 0), const Point(1, 0)],
      [const Point(0, 0), const Point(0, 1), const Point(0, 2)],
      [const Point(0, 0), const Point(1, 0), const Point(2, 0)],
      [const Point(0, 0), const Point(0, 1), const Point(1, 0)],
      [const Point(0, 0), const Point(0, 1), const Point(1, 1)],
      [
        const Point(0, 0),
        const Point(0, 1),
        const Point(1, 0),
        const Point(1, 1),
      ],
    ];
    final shape = shapes[_rng.nextInt(shapes.length)];
    final color =
        GamePalette.blockColors[_rng.nextInt(GamePalette.blockColors.length)];
    return BlastPiece(
      id: '${DateTime.now().microsecondsSinceEpoch}_${_rng.nextInt(9999)}',
      shape: shape,
      glyph: letter.withVowelGlyph(vowel),
      color: color,
      letter: letter,
      vowel: vowel,
    );
  }

  bool _canPlace(BlastPiece piece, int row, int col) {
    for (final p in piece.shape) {
      final r = row + p.x;
      final c = col + p.y;
      if (r < 0 || r >= _gridSize || c < 0 || c >= _gridSize) return false;
      if (!_grid[r][c].isEmpty) return false;
    }
    return true;
  }

  Future<void> _place(BlastPiece piece, int row, int col) async {
    if (!_canPlace(piece, row, col)) return;

    HapticFeedback.lightImpact();
    setState(() {
      for (final p in piece.shape) {
        _grid[row + p.x][col + p.y] = GridCell(
          glyph: piece.glyph,
          color: piece.color,
        );
      }
      final idx = _tray.indexWhere((t) => t?.id == piece.id);
      if (idx >= 0) _tray[idx] = null;
    });

    await ref.read(audioServiceProvider).playLetterWithDuck(piece.letter.audioPath);
    await _resolveClears();

    // Yenile tray
    if (_tray.every((t) => t == null)) {
      setState(() {
        _tray = [_makePiece(), _makePiece(), _makePiece()];
      });
    }

    if (!_hasAnyMove()) {
      setState(() {
        _popup = 'Yeni bloklar! ✨';
        _popupColor = GamePalette.accentGold;
        _tray = [_makePiece(), _makePiece(), _makePiece()];
        _combo = 0;
      });
      await ref.read(audioServiceProvider).playSoftTap();
    }
  }

  bool _hasAnyMove() {
    for (final piece in _tray) {
      if (piece == null) continue;
      for (var r = 0; r < _gridSize; r++) {
        for (var c = 0; c < _gridSize; c++) {
          if (_canPlace(piece, r, c)) return true;
        }
      }
    }
    return false;
  }

  Future<void> _resolveClears() async {
    final rows = <int>{};
    final cols = <int>{};
    for (var r = 0; r < _gridSize; r++) {
      if (_grid[r].every((c) => !c.isEmpty)) rows.add(r);
    }
    for (var c = 0; c < _gridSize; c++) {
      if (List.generate(_gridSize, (r) => _grid[r][c]).every((x) => !x.isEmpty)) {
        cols.add(c);
      }
    }
    if (rows.isEmpty && cols.isEmpty) {
      setState(() => _combo = 0);
      return;
    }

    final lines = rows.length + cols.length;
    setState(() {
      _combo += 1;
      if (_combo > _comboPeak) _comboPeak = _combo;
      _clears += lines;
      final base = lines * 100;
      final bonus = _combo > 1 ? (_combo - 1) * 50 : 0;
      final gained = base + bonus;
      _score += gained;
      _popup = lines > 1 ? 'COMBO CLEAR! +$gained' : 'CLEAR! +$gained';
      _popupColor =
          _combo > 1 ? GamePalette.accentPink : GamePalette.accentLime;
      for (final r in rows) {
        for (var c = 0; c < _gridSize; c++) {
          _grid[r][c] = const GridCell();
        }
      }
      for (final c in cols) {
        for (var r = 0; r < _gridSize; r++) {
          _grid[r][c] = const GridCell();
        }
      }
    });

    HapticFeedback.mediumImpact();
    _confetti.play();
    await ref.read(audioServiceProvider).playSuccess();
    if (lines >= 2) {
      await ref.read(audioServiceProvider).playReward();
    }

    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _popup = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final best = ref.watch(scoreProvider).bestOf(GameIds.blockBlast);
    final level = ref.watch(scoreProvider).level;
    final displayBest = _score > best ? _score : best;

    return GameScaffold(
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Column(
              children: [
                ScoreHud(
                  title: 'Block Blast',
                  score: _score,
                  best: displayBest,
                  combo: _combo,
                  level: level,
                  onBack: () {
                    _commitScore();
                    Navigator.pop(context);
                  },
                ),
                const SizedBox(height: 12),
                Expanded(child: Center(child: _buildGrid())),
                if (_popup != null) ...[
                  const SizedBox(height: 8),
                  ScorePopup(text: _popup!, color: _popupColor),
                ],
                const SizedBox(height: 8),
                _buildTray(),
                const SizedBox(height: 8),
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: () {
                        _commitScore();
                        setState(() => _resetBoard(keepScore: false));
                      },
                      icon: const Icon(Icons.refresh_rounded,
                          color: GamePalette.textDim),
                      label: const Text(
                        'Yeni tur',
                        style: TextStyle(
                          color: GamePalette.textDim,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      'Süre yok · Ceza yok · Temizle, puan kazan',
                      style: TextStyle(
                        color: GamePalette.textDim,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confetti,
              blastDirectionality: BlastDirectionality.explosive,
              colors: GamePalette.blockColors,
              numberOfParticles: 18,
              maxBlastForce: 18,
              minBlastForce: 6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = min(constraints.maxWidth, constraints.maxHeight);
        final cell = (side - 8) / _gridSize;
        return Container(
          width: side,
          height: side,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: GamePalette.panel,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: GamePalette.gridLine, width: 2),
          ),
          child: DragTarget<BlastPiece>(
            onWillAcceptWithDetails: (_) => true,
            onAcceptWithDetails: (details) {
              // Drop roughly at center if gesture has no cell — use last hover
            },
            builder: (context, candidate, rejected) {
              return Column(
                children: List.generate(_gridSize, (r) {
                  return Row(
                    children: List.generate(_gridSize, (c) {
                      final cellData = _grid[r][c];

                      return DragTarget<BlastPiece>(
                        onWillAcceptWithDetails: (d) =>
                            _canPlace(d.data, r, c),
                        onAcceptWithDetails: (d) => _place(d.data, r, c),
                        builder: (context, cand, _) {
                          final hot = cand.isNotEmpty;
                          final can = hot && _canPlace(cand.first!, r, c);
                          return Container(
                            width: cell,
                            height: cell,
                            margin: const EdgeInsets.all(1.5),
                            decoration: BoxDecoration(
                              color: cellData.isEmpty
                                  ? (can
                                      ? cand.first!.color.withOpacity(0.45)
                                      : GamePalette.gridEmpty)
                                  : cellData.color,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: hot
                                    ? GamePalette.accentCyan
                                    : GamePalette.gridLine.withOpacity(0.5),
                              ),
                              boxShadow: cellData.isEmpty
                                  ? null
                                  : [
                                      BoxShadow(
                                        color: cellData.color!
                                            .withOpacity(0.45),
                                        blurRadius: 4,
                                      ),
                                    ],
                            ),
                            alignment: Alignment.center,
                            child: cellData.isEmpty
                                ? null
                                : Text(
                                    cellData.glyph!,
                                    textDirection: TextDirection.rtl,
                                    style: arabicLetterStyle(
                                      fontSize: cell * 0.38,
                                      color: Colors.white,
                                    ),
                                  ),
                          );
                        },
                      );
                    }),
                  );
                }),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildTray() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: GamePalette.panelSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: _tray.map((piece) {
          if (piece == null) {
            return const SizedBox(width: 72, height: 72);
          }
          return Draggable<BlastPiece>(
            data: piece,
            feedback: Material(
              color: Colors.transparent,
              child: _PieceVisual(piece: piece, scale: 1.15),
            ),
            childWhenDragging: Opacity(
              opacity: 0.25,
              child: _PieceVisual(piece: piece),
            ),
            child: _PieceVisual(piece: piece),
          );
        }).toList(),
      ),
    );
  }
}

class _PieceVisual extends StatelessWidget {
  const _PieceVisual({required this.piece, this.scale = 1});

  final BlastPiece piece;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final maxR =
        piece.shape.map((p) => p.x).reduce(max) + 1;
    final maxC =
        piece.shape.map((p) => p.y).reduce(max) + 1;
    const unit = 22.0;

    return Transform.scale(
      scale: scale,
      child: SizedBox(
        width: maxC * unit + 8,
        height: maxR * unit + 8,
        child: Stack(
          children: [
            for (final p in piece.shape)
              Positioned(
                left: p.y * unit,
                top: p.x * unit,
                child: Container(
                  width: unit - 3,
                  height: unit - 3,
                  decoration: BoxDecoration(
                    color: piece.color,
                    borderRadius: BorderRadius.circular(5),
                    boxShadow: [
                      BoxShadow(
                        color: piece.color.withOpacity(0.5),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    piece.glyph,
                    textDirection: TextDirection.rtl,
                    style: arabicLetterStyle(
                      fontSize: 11,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

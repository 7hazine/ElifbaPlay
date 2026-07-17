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

/// Hazine haritası: gizli harfi bul, skor kazan.
class TreasureMapScreen extends ConsumerStatefulWidget {
  const TreasureMapScreen({super.key});

  @override
  ConsumerState<TreasureMapScreen> createState() => _TreasureMapScreenState();
}

class _TreasureMapScreenState extends ConsumerState<TreasureMapScreen> {
  final _rng = Random();
  late Letter _target;
  late List<_Tile> _tiles;
  int _score = 0;
  int _combo = 0;
  int _comboPeak = 0;
  int _tries = 0;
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
          gameId: GameIds.treasureMap,
          sessionScore: _score,
          starsEarned: 1 + _score ~/ 180,
          comboPeak: _comboPeak,
        );
  }

  void _deal() {
    final pool = List<Letter>.from(LetterDatabase.all)..shuffle(_rng);
    final shown = pool.take(12).toList();
    _target = shown[_rng.nextInt(shown.length)];
    _tiles = shown
        .map((l) => _Tile(letter: l, revealed: false, found: false))
        .toList();
    _tries = 0;
    _msg = 'Hazineyi bul: ${_target.latin}';
  }

  Future<void> _tap(int i) async {
    final tile = _tiles[i];
    if (tile.revealed || tile.found) return;
    final audio = ref.read(audioServiceProvider);
    setState(() {
      tile.revealed = true;
      _tries++;
    });
    await audio.playLetterWithDuck(tile.letter.audioPath);

    if (tile.letter.id == _target.id) {
      setState(() {
        tile.found = true;
        _combo++;
        if (_combo > _comboPeak) _comboPeak = _combo;
        final gain = max(30, 120 - _tries * 10) + _combo * 15;
        _score += gain;
        _msg = 'Hazine bulundu! +$gain';
      });
      await audio.playReward();
      await Future.delayed(const Duration(milliseconds: 700));
      if (mounted) setState(_deal);
    } else {
      await Future.delayed(const Duration(milliseconds: 450));
      if (mounted) {
        setState(() {
          tile.revealed = false;
          _msg = 'Başka kareye bak';
        });
      }
    }
  }

  Future<void> _hint() async {
    await ref.read(audioServiceProvider).playLetterWithDuck(_target.audioPath);
  }

  @override
  Widget build(BuildContext context) {
    final best = ref.watch(scoreProvider).bestOf(GameIds.treasureMap);
    return GameScaffold(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            ScoreHud(
              title: 'Hazine Haritası',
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
              children: [
                Expanded(
                  child: Text(
                    _msg ?? '',
                    style: const TextStyle(
                      color: GamePalette.accentGold,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _hint,
                  icon: const Icon(Icons.hearing,
                      color: GamePalette.accentCyan),
                  label: const Text('İpucu',
                      style: TextStyle(color: GamePalette.accentCyan)),
                ),
              ],
            ),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: _tiles.length,
                itemBuilder: (context, i) {
                  final t = _tiles[i];
                  return InkWell(
                    onTap: () => _tap(i),
                    borderRadius: BorderRadius.circular(14),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        color: t.found
                            ? GamePalette.accentLime.withOpacity(0.3)
                            : t.revealed
                                ? GamePalette.panelSoft
                                : GamePalette.panel,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: t.found
                              ? GamePalette.accentLime
                              : GamePalette.gridLine,
                          width: 2,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        t.revealed || t.found ? t.letter.arabic : '?',
                        textDirection: TextDirection.rtl,
                        style: arabicLetterStyle(
                          fontSize: t.revealed || t.found ? 28 : 22,
                          color: t.found
                              ? GamePalette.accentLime
                              : Colors.white,
                        ),
                      ),
                    ),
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

class _Tile {
  _Tile({
    required this.letter,
    required this.revealed,
    required this.found,
  });
  final Letter letter;
  bool revealed;
  bool found;
}

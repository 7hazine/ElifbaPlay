import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../controllers/energy_controller.dart';
import '../../../controllers/score_controller.dart';
import '../../../core/theme/arabic_text.dart';
import '../../../core/theme/game_palette.dart';
import '../../../data/syllable_targets.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/game_over_dialog.dart';

/// Hece Avı — harfleri sırayla toplayarak hece tamamla (Letter Quest).
class LetterQuestScreen extends ConsumerStatefulWidget {
  const LetterQuestScreen({super.key});

  @override
  ConsumerState<LetterQuestScreen> createState() => _LetterQuestScreenState();
}

class _LetterQuestScreenState extends ConsumerState<LetterQuestScreen>
    with SingleTickerProviderStateMixin {
  final _rng = Random();
  late SyllableTarget _target;
  late List<_QuestNode> _nodes;
  int _step = 0;
  int _score = 0;
  int _combo = 0;
  int _comboPeak = 0;
  int _misses = 0;
  bool _gameOver = false;
  bool _committed = false;
  late AnimationController _pulse;

  static const _maxMiss = 3;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _newRound(keepScore: false);
  }

  @override
  void dispose() {
    _save();
    _pulse.dispose();
    super.dispose();
  }

  void _newRound({required bool keepScore}) {
    _target = SyllableTargets.all[_rng.nextInt(SyllableTargets.all.length)];
    _step = 0;
    _misses = keepScore ? _misses : 0;
    if (!keepScore) {
      _score = 0;
      _combo = 0;
      _comboPeak = 0;
      _committed = false;
      _gameOver = false;
    }
    // 8 düğüm: doğru sıradaki tokenlar + decoylar karışık grid
    final pool = <CollectToken>[
      ..._target.steps,
      CollectToken.madd('ا'),
      ...SyllableTargets.all[_rng.nextInt(SyllableTargets.all.length)].steps,
    ];
    while (pool.length < 9) {
      pool.add(_target.steps[_rng.nextInt(_target.steps.length)]);
    }
    pool.shuffle(_rng);
    _nodes = List.generate(
      9,
      (i) => _QuestNode(token: pool[i], collected: false),
    );
  }

  void _save() {
    if (_committed) return;
    _committed = true;
    ref.read(scoreProvider.notifier).commitSession(
          gameId: GameIds.letterQuest,
          sessionScore: _score,
          starsEarned: 1 + _score ~/ 120,
          comboPeak: _comboPeak,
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
      title: 'Hece Avı Bitti!',
    );
    if (!mounted) return;
    if (action == GameOverAction.retry) {
      setState(() => _newRound(keepScore: false));
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _tap(int i) async {
    if (_gameOver) return;
    final node = _nodes[i];
    if (node.collected) return;
    final needed = _target.steps[_step];
    final audio = ref.read(audioServiceProvider);

    if (node.token.matches(needed)) {
      setState(() {
        node.collected = true;
        _combo++;
        if (_combo > _comboPeak) _comboPeak = _combo;
        _score += 25 + _combo * 5;
        _step++;
      });
      await audio.playSuccess();
      if (_step >= _target.steps.length) {
        setState(() {
          _score += 60;
        });
        await Future.delayed(const Duration(milliseconds: 350));
        if (!mounted || _gameOver) return;
        setState(() => _newRound(keepScore: true));
      }
    } else {
      setState(() {
        _misses++;
        _combo = 0;
      });
      await audio.playSoftTap();
      if (_misses >= _maxMiss) await _endGame();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE0F7FA),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 12, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                  const Expanded(
                    child: Text(
                      'Hece Avı',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  Text(
                    '$_score',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                      color: Color(0xFF00838F),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ...List.generate(
                    _maxMiss,
                    (i) => Icon(
                      i < _maxMiss - _misses
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: GamePalette.accentPink,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) {
                final s = 1 + _pulse.value * 0.04;
                return Transform.scale(
                  scale: s,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF00BCD4), Color(0xFF26A69A)],
                      ),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF00BCD4).withOpacity(0.35),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Text(
                          _target.display,
                          style: arabicLetterStyle(
                            fontSize: 44,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Sırayla topla',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                _target.latinHint,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  for (var i = 0;
                                      i < _target.steps.length;
                                      i++)
                                    Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: CircleAvatar(
                                        radius: 16,
                                        backgroundColor: i < _step
                                            ? GamePalette.accentLime
                                            : i == _step
                                                ? Colors.white
                                                : Colors.white24,
                                        child: Text(
                                          _target.steps[i].label,
                                          style: arabicLetterStyle(
                                            fontSize: 16,
                                            color: i == _step
                                                ? Colors.black87
                                                : Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                ),
                itemCount: _nodes.length,
                itemBuilder: (context, i) {
                  final n = _nodes[i];
                  return Opacity(
                    opacity: n.collected ? 0.25 : 1,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: n.collected ? null : () => _tap(i),
                        child: Ink(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: GamePalette.accentCyan.withOpacity(0.4),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.06),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              n.token.label,
                              style: arabicLetterStyle(fontSize: 36),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: Text(
                'Doğru sıradaki harf / harekeye dokun',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuestNode {
  _QuestNode({required this.token, required this.collected});
  final CollectToken token;
  bool collected;
}

Future<void> openLetterQuest(BuildContext context, WidgetRef ref) async {
  if (!ref.read(energyProvider).canPlay) {
    await showEnergyEmptyDialog(context, ref);
    return;
  }
  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const LetterQuestScreen()),
  );
}

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/score_controller.dart';
import '../../core/theme/game_palette.dart';
import '../../data/dinimi_database.dart';
import '../../services/audio_service.dart';
import '../../utils/lesson_reward.dart';
import '../../widgets/celebration_rain.dart';

class DinimiScreen extends ConsumerStatefulWidget {
  const DinimiScreen({super.key});

  @override
  ConsumerState<DinimiScreen> createState() => _DinimiScreenState();
}

class _DinimiScreenState extends ConsumerState<DinimiScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F0),
      appBar: AppBar(
        title: const Text('Dinimi Öğreniyorum',
            style: TextStyle(fontWeight: FontWeight.w900)),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                _chip(0, '5 Şart'),
                _chip(1, '6 İman'),
                _chip(2, 'Adap'),
                _chip(3, 'Quiz'),
              ],
            ),
          ),
          Expanded(
            child: switch (_tab) {
              0 => _list(DinimiDatabase.pillarsOfIslam, 'İslam\'ın 5 Şartı'),
              1 => _list(DinimiDatabase.pillarsOfFaith, 'İmanın 6 Şartı'),
              2 => _list(DinimiDatabase.etiquette, 'Temel Adap'),
              _ => const _DinimiQuiz(),
            },
          ),
        ],
      ),
    );
  }

  Widget _chip(int i, String label) {
    final on = _tab == i;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: ChoiceChip(
          label: Text(label,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 12,
                color: on ? Colors.white : Colors.black87,
              )),
          selected: on,
          selectedColor: GamePalette.accentOrange,
          onSelected: (_) => setState(() => _tab = i),
        ),
      ),
    );
  }

  Widget _list(List<(String, String, String)> items, String title) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(title,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        const SizedBox(height: 12),
        ...items.map((e) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.$3, style: const TextStyle(fontSize: 28)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.$1,
                            style: const TextStyle(
                                fontWeight: FontWeight.w900, fontSize: 16)),
                        Text(e.$2,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.black.withOpacity(0.55),
                            )),
                      ],
                    ),
                  ),
                ],
              ),
            )),
      ],
    );
  }
}

class _DinimiQuiz extends ConsumerStatefulWidget {
  const _DinimiQuiz();

  @override
  ConsumerState<_DinimiQuiz> createState() => _DinimiQuizState();
}

class _DinimiQuizState extends ConsumerState<_DinimiQuiz> {
  late final List<_DQ> _qs;
  int _i = 0;
  int _correct = 0;
  int? _sel;
  bool _fb = false;
  bool _done = false;
  bool _energy = false;

  @override
  void initState() {
    super.initState();
    final rnd = Random(42);
    final all = [
      ...DinimiDatabase.pillarsOfIslam,
      ...DinimiDatabase.pillarsOfFaith,
      ...DinimiDatabase.etiquette,
    ];
    _qs = List.generate(5, (_) {
      final item = all[rnd.nextInt(all.length)];
      final wrong = all.where((a) => a.$2 != item.$2).toList()..shuffle(rnd);
      final opts = [item.$2, wrong[0].$2, wrong[1].$2]..shuffle(rnd);
      return _DQ('«${item.$1}» nedir?', opts, opts.indexOf(item.$2));
    });
  }

  Future<void> _answer(int idx) async {
    if (_fb || _done) return;
    final ok = idx == _qs[_i].correct;
    setState(() {
      _sel = idx;
      _fb = true;
      if (ok) _correct++;
    });
    final audio = ref.read(audioServiceProvider);
    if (ok) {
      CelebrationRain.show(context, count: 8);
      await audio.playSuccess();
    } else {
      await audio.playSoftTap();
    }
  }

  Future<void> _next() async {
    if (_i + 1 >= _qs.length) {
      final stars = _correct >= 5 ? 3 : (_correct >= 3 ? 2 : 1);
      final xp = _correct * 18 + stars * 15;
      ref.read(scoreProvider.notifier).addInstantPoints(xp, stars: stars);
      _energy = shouldGrantLessonEnergyReward(
        starsEarned: stars,
        previousBestStars: 0,
      );
      maybeGrantLessonEnergyReward(
        ref,
        starsEarned: stars,
        previousBestStars: 0,
      );
      setState(() {
        _done = true;
        _fb = false;
      });
      await ref.read(audioServiceProvider).playReward();
      return;
    }
    setState(() {
      _i++;
      _sel = null;
      _fb = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_done) {
      return Center(
        child: Text(
          '$_correct / ${_qs.length} · ${_energy ? '+1 ❤' : '+XP'}',
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20),
        ),
      );
    }
    final q = _qs[_i];
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(q.prompt,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
          const SizedBox(height: 12),
          ...List.generate(q.options.length, (i) {
            Color border = Colors.black12;
            Color bg = Colors.white;
            if (_fb) {
              if (i == q.correct) {
                border = const Color(0xFF2ECB70);
                bg = const Color(0xFFE9FBEF);
              } else if (i == _sel) {
                border = GamePalette.accentOrange;
                bg = const Color(0xFFFFF4E8);
              }
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: bg,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _answer(i),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: border, width: 2),
                    ),
                    child: Text(q.options[i],
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
            );
          }),
          if (_fb)
            FilledButton(
              onPressed: _next,
              child: Text(_i + 1 >= _qs.length ? 'Bitir' : 'Devam',
                  style: const TextStyle(fontWeight: FontWeight.w900)),
            ),
        ],
      ),
    );
  }
}

class _DQ {
  const _DQ(this.prompt, this.options, this.correct);
  final String prompt;
  final List<String> options;
  final int correct;
}

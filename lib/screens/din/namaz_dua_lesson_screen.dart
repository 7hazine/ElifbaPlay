import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/score_controller.dart';
import '../../core/theme/arabic_text.dart';
import '../../core/theme/game_palette.dart';
import '../../data/prayer_database.dart';
import '../../services/audio_service.dart';
import '../../utils/lesson_reward.dart';
import '../../widgets/celebration_rain.dart';

/// Dua dersi — sure ders desenine benzer: oku, boşluk, meal.
class NamazDuaLessonScreen extends ConsumerStatefulWidget {
  const NamazDuaLessonScreen({super.key, required this.dua});

  final PrayerDua dua;

  @override
  ConsumerState<NamazDuaLessonScreen> createState() =>
      _NamazDuaLessonScreenState();
}

class _NamazDuaLessonScreenState extends ConsumerState<NamazDuaLessonScreen> {
  late final List<_Q> _qs;
  int _i = 0;
  int _correct = 0;
  int? _sel;
  bool _feedback = false;
  bool _done = false;
  bool _energy = false;

  @override
  void initState() {
    super.initState();
    _qs = _build();
  }

  List<_Q> _build() {
    final rnd = Random(widget.dua.id.hashCode);
    final words = widget.dua.transliteration.split(' ');
    final blank = words.length > 2 ? rnd.nextInt(words.length) : 0;
    final correct = words[blank];
    final pool = <String>{
      for (final d in PrayerDatabase.duas) ...d.transliteration.split(' '),
    }..remove(correct);
    final opts = [correct, ...pool.toList()..shuffle(rnd)].take(4).toList()
      ..shuffle(rnd);
    final blanked = [
      for (var i = 0; i < words.length; i++) i == blank ? '＿＿＿' : words[i],
    ].join(' ');

    final meanings = PrayerDatabase.duas.map((d) => d.meaning).toList()
      ..shuffle(rnd);
    final mOpts = [widget.dua.meaning, ...meanings.where((m) => m != widget.dua.meaning).take(2)]
      ..shuffle(rnd);

    final titles = PrayerDatabase.duas.map((d) => d.title).toList()..shuffle(rnd);
    final tOpts = [widget.dua.title, ...titles.where((t) => t != widget.dua.title).take(2)]
      ..shuffle(rnd);

    return [
      _Q('Duayı tanı', widget.dua.arabic, tOpts, tOpts.indexOf(widget.dua.title)),
      _Q('Eksik kelimeyi seç', blanked, opts, opts.indexOf(correct)),
      _Q('Doğru meali seç', '“${widget.dua.transliteration}”', mOpts,
          mOpts.indexOf(widget.dua.meaning)),
    ];
  }

  Future<void> _answer(int idx) async {
    if (_feedback || _done) return;
    final ok = idx == _qs[_i].correct;
    setState(() {
      _sel = idx;
      _feedback = true;
      if (ok) _correct++;
    });
    final audio = ref.read(audioServiceProvider);
    if (ok) {
      CelebrationRain.show(context, count: 10);
      await audio.playSuccess();
    } else {
      await audio.playSoftTap();
    }
  }

  Future<void> _next() async {
    if (_i + 1 >= _qs.length) {
      final stars = _correct >= 3 ? 3 : (_correct >= 2 ? 2 : 1);
      final xp = _correct * 20 + stars * 15;
      final prev = 0; // dua dersleri tek seferlik ödül: 3 yıldız veya ilk
      ref.read(scoreProvider.notifier).addInstantPoints(xp, stars: stars);
      _energy = shouldGrantLessonEnergyReward(
        starsEarned: stars,
        previousBestStars: prev,
      );
      maybeGrantLessonEnergyReward(
        ref,
        starsEarned: stars,
        previousBestStars: prev,
      );
      setState(() {
        _done = true;
        _feedback = false;
      });
      await ref.read(audioServiceProvider).playReward();
      return;
    }
    setState(() {
      _i++;
      _sel = null;
      _feedback = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final q = _qs[_i];
    return Scaffold(
      backgroundColor: const Color(0xFFF7F5FF),
      appBar: AppBar(
        title: Text(widget.dua.title,
            style: const TextStyle(fontWeight: FontWeight.w900)),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: _done
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(widget.dua.emoji, style: const TextStyle(fontSize: 48)),
                  const SizedBox(height: 8),
                  Text(
                    '$_correct / ${_qs.length} doğru'
                    '${_energy ? ' · +1 ❤' : ''}',
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Tamam',
                        style: TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(q.prompt,
                      style: const TextStyle(
                          fontWeight: FontWeight.w900, fontSize: 20)),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      q.display,
                      textAlign: TextAlign.center,
                      textDirection: q.display.contains(RegExp(r'[\u0600-\u06FF]'))
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      style: q.display.contains(RegExp(r'[\u0600-\u06FF]'))
                          ? arabicLetterStyle(fontSize: 22)
                          : const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 16, height: 1.4),
                    ),
                  ),
                  const Spacer(),
                  ...List.generate(q.options.length, (i) {
                    Color border = Colors.black12;
                    Color bg = Colors.white;
                    if (_feedback) {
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
                            child: Text(
                              q.options[i],
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                  if (_feedback)
                    FilledButton(
                      onPressed: _next,
                      child: Text(
                        _i + 1 >= _qs.length ? 'Bitir' : 'Devam',
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _Q {
  const _Q(this.prompt, this.display, this.options, this.correct);
  final String prompt;
  final String display;
  final List<String> options;
  final int correct;
}

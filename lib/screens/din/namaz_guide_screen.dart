import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/daily_quest_controller.dart';
import '../../controllers/score_controller.dart';
import '../../core/theme/game_palette.dart';
import '../../data/prayer_database.dart';
import '../../services/audio_service.dart';
import '../../utils/lesson_reward.dart';
import '../../widgets/celebration_rain.dart';

/// Görselli namaz rehberi + sıralama quiz'i.
class NamazGuideScreen extends ConsumerStatefulWidget {
  const NamazGuideScreen({super.key});

  @override
  ConsumerState<NamazGuideScreen> createState() => _NamazGuideScreenState();
}

class _NamazGuideScreenState extends ConsumerState<NamazGuideScreen> {
  int _step = 0;
  bool _quiz = false;
  late List<PrayerStep> _shuffled;
  int _nextExpected = 0;
  int _correct = 0;
  bool _done = false;
  bool _energy = false;

  @override
  void initState() {
    super.initState();
    _shuffled = List.of(PrayerDatabase.steps)..shuffle(Random(7));
  }

  void _startQuiz() {
    setState(() {
      _quiz = true;
      _nextExpected = 0;
      _correct = 0;
      _shuffled = List.of(PrayerDatabase.steps)..shuffle(Random(DateTime.now().millisecond));
    });
  }

  Future<void> _tapStep(PrayerStep s) async {
    if (_done) return;
    final audio = ref.read(audioServiceProvider);
    if (s.order == _nextExpected) {
      setState(() {
        _correct++;
        _nextExpected++;
      });
      await audio.playSuccess();
      CelebrationRain.show(context, count: 8);
      if (_nextExpected >= PrayerDatabase.steps.length) {
        final stars = _correct >= PrayerDatabase.steps.length ? 3 : 2;
        final xp = _correct * 15 + stars * 20;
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
        ref.read(dailyQuestProvider.notifier).complete(DailyQuestKind.faith);
        setState(() => _done = true);
        await audio.playReward();
      }
    } else {
      await audio.playSoftTap();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_quiz) return _buildQuiz();
    final step = PrayerDatabase.steps[_step];
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FF),
      appBar: AppBar(
        title: const Text('Namaz Nasıl Kılınır?',
            style: TextStyle(fontWeight: FontWeight.w900)),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Image.asset(
                      step.imageAsset,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: GamePalette.accentPurple.withOpacity(0.2),
                        alignment: Alignment.center,
                        child: Text(step.title,
                            style: const TextStyle(fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '${step.order + 1}. ${step.title}',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24),
                ),
                const SizedBox(height: 8),
                Text(
                  step.description,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    height: 1.4,
                    color: Colors.black.withOpacity(0.65),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Row(
              children: [
                if (_step > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() => _step--),
                      child: const Text('Geri',
                          style: TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ),
                if (_step > 0) const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      if (_step + 1 < PrayerDatabase.steps.length) {
                        setState(() => _step++);
                      } else {
                        _startQuiz();
                      }
                    },
                    child: Text(
                      _step + 1 < PrayerDatabase.steps.length
                          ? 'İleri'
                          : 'Sıralama Quiz\'i',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuiz() {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FF),
      appBar: AppBar(
        title: const Text('Doğru sırayı bul',
            style: TextStyle(fontWeight: FontWeight.w900)),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: _done
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🎉', style: TextStyle(fontSize: 48)),
                  Text(
                    'Harika! ${_energy ? '+1 ❤ can kazandın' : 'XP kazandın'}',
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Tamam',
                        style: TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Sıradaki adım: ${_nextExpected + 1}. dokun',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                ),
                const SizedBox(height: 12),
                ..._shuffled.map((s) {
                  final done = s.order < _nextExpected;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: done ? const Color(0xFFE9FBEF) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: done ? null : () => _tapStep(s),
                        child: ListTile(
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.asset(
                              s.imageAsset,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  const Icon(Icons.mosque_rounded),
                            ),
                          ),
                          title: Text(
                            s.title,
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                          trailing: done
                              ? const Icon(Icons.check_circle,
                                  color: Color(0xFF2ECB70))
                              : null,
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}

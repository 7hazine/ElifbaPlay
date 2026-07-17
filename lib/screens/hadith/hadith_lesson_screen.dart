import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/daily_quest_controller.dart';
import '../../controllers/hadith_controller.dart';
import '../../controllers/score_controller.dart';
import '../../core/theme/game_palette.dart';
import '../../data/hadith_database.dart';
import '../../models/hadith.dart';
import '../../services/audio_service.dart';
import '../../utils/lesson_reward.dart';
import '../../widgets/celebration_rain.dart';
import '../../widgets/mascot.dart';

/// Hadis dersi — Duolingo tarzı boşluk doldurma + anlam sorusu.
class HadithLessonScreen extends ConsumerStatefulWidget {
  const HadithLessonScreen({super.key, required this.lessonIndex});

  final int lessonIndex;

  @override
  ConsumerState<HadithLessonScreen> createState() =>
      _HadithLessonScreenState();
}

enum _Phase { answering, feedback, finished }

class _Exercise {
  const _Exercise({
    required this.prompt,
    required this.display,
    required this.options,
    required this.correctIndex,
  });

  final String prompt;
  final String display;
  final List<String> options;
  final int correctIndex;
}

class _HadithLessonScreenState extends ConsumerState<HadithLessonScreen> {
  late final HadithLessonNode _node;
  late final Hadith _hadith;
  late final List<_Exercise> _exercises;
  late final ConfettiController _confetti;
  int _current = 0;
  int _correct = 0;
  int? _selected;
  bool _lastCorrect = false;
  _Phase _phase = _Phase.answering;
  bool _energyGranted = false;

  @override
  void initState() {
    super.initState();
    _node = HadithDatabase.nodeAt(widget.lessonIndex);
    _hadith = _node.hadith;
    _exercises = _buildExercises();
    _confetti = ConfettiController(duration: const Duration(seconds: 2));
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  List<_Exercise> _buildExercises() {
    final rnd = Random(widget.lessonIndex * 17 + 5);
    final exercises = <_Exercise>[];
    final words = _hadith.words;

    // Tüm hadislerden çeldirici kelime/meal havuzu.
    final pool = <String>{};
    for (final h in HadithDatabase.catalog) {
      for (final w in h.words) {
        final clean = w.replaceAll(RegExp(r'[.,;!]'), '');
        if (clean.length > 2) pool.add(clean);
      }
    }

    // Geçerli boşluk index'leri (kısa metinlerde taşmayı önle).
    final blanks = _hadith.blankIndices
        .where((i) => i >= 0 && i < words.length)
        .toList();
    if (blanks.isEmpty && words.isNotEmpty) {
      blanks.add(0);
      if (words.length > 2) blanks.add(words.length - 1);
    }

    for (final blankIndex in blanks) {
      final correctWord =
          words[blankIndex].replaceAll(RegExp(r'[.,;!]'), '');
      if (correctWord.isEmpty) continue;
      final distractors = pool.where((w) => w != correctWord).toList()
        ..shuffle(rnd);
      final options = [correctWord, ...distractors.take(3)]..shuffle(rnd);
      exercises.add(
        _Exercise(
          prompt: _node.isReview ? 'Tekrar: hadisi tamamla' : 'Hadisi tamamla',
          display: _hadith.maskedText(blankIndex),
          options: options,
          correctIndex: options.indexOf(correctWord),
        ),
      );
    }

    // Anlam / meal seç.
    final otherMeanings = HadithDatabase.catalog
        .where((h) => h.id != _hadith.id)
        .map((h) => h.meaning)
        .toList()
      ..shuffle(rnd);
    final meaningOptions = [_hadith.meaning, ...otherMeanings.take(2)]
      ..shuffle(rnd);
    exercises.add(
      _Exercise(
        prompt: _node.isReview
            ? 'Tekrar: doğru meali seç'
            : 'Bu hadis bize ne öğretiyor?',
        display: '“${_hadith.text}”',
        options: meaningOptions,
        correctIndex: meaningOptions.indexOf(_hadith.meaning),
      ),
    );

    // Tekrar derslerinde ekstra: kaynak veya eksik kelime.
    if (_node.isReview || exercises.length < 3) {
      final otherTexts = HadithDatabase.catalog
          .where((h) => h.id != _hadith.id)
          .map((h) => h.text)
          .toList()
        ..shuffle(rnd);
      final textOptions = [_hadith.text, ...otherTexts.take(2)]..shuffle(rnd);
      exercises.add(
        _Exercise(
          prompt: 'Doğru hadis metnini seç',
          display: _hadith.arabic.isNotEmpty
              ? _hadith.arabic
              : 'Kaynak: ${_hadith.source}',
          options: textOptions,
          correctIndex: textOptions.indexOf(_hadith.text),
        ),
      );
    }

    return exercises;
  }

  _Exercise get _exercise => _exercises[_current];

  Future<void> _answer(int index) async {
    if (_phase != _Phase.answering) return;
    final correct = index == _exercise.correctIndex;
    setState(() {
      _selected = index;
      _lastCorrect = correct;
      _phase = _Phase.feedback;
      if (correct) _correct++;
    });
    final audio = ref.read(audioServiceProvider);
    if (correct) {
      if (mounted) CelebrationRain.show(context, count: 12);
      await audio.playSuccess();
    } else {
      await audio.playSoftTap();
    }
  }

  Future<void> _next() async {
    if (_current + 1 >= _exercises.length) {
      final accuracy = _correct / _exercises.length;
      final stars = accuracy >= 0.99 ? 3 : (accuracy >= 0.6 ? 2 : 1);
      final xp = _correct * 20 + stars * 25;
      final prev = ref.read(hadithProvider).starsOf(widget.lessonIndex);
      ref
          .read(hadithProvider.notifier)
          .completeLesson(widget.lessonIndex, stars);
      ref.read(scoreProvider.notifier).addInstantPoints(xp, stars: stars);
      _energyGranted = shouldGrantLessonEnergyReward(
        starsEarned: stars,
        previousBestStars: prev,
      );
      maybeGrantLessonEnergyReward(
        ref,
        starsEarned: stars,
        previousBestStars: prev,
      );
      ref.read(dailyQuestProvider.notifier).complete(DailyQuestKind.hadith);
      setState(() => _phase = _Phase.finished);
      _confetti.play();
      if (mounted) CelebrationRain.show(context, count: 30);
      await ref.read(audioServiceProvider).playReward();
      return;
    }
    setState(() {
      _current++;
      _selected = null;
      _phase = _Phase.answering;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE0F7F4), Color(0xFFFDF6EC)],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  _buildTopBar(),
                  Expanded(
                    child: _phase == _Phase.finished
                        ? _buildResult()
                        : _buildExercise(),
                  ),
                  if (_phase == _Phase.feedback) _buildFeedbackBar(),
                ],
              ),
              Align(
                alignment: Alignment.topCenter,
                child: ConfettiWidget(
                  confettiController: _confetti,
                  blastDirectionality: BlastDirectionality.explosive,
                  colors: GamePalette.blockColors,
                  numberOfParticles: 22,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    final progress =
        _phase == _Phase.finished ? 1.0 : _current / _exercises.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.close_rounded,
                color: Colors.black.withOpacity(0.45)),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: progress),
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => LinearProgressIndicator(
                  value: value,
                  minHeight: 14,
                  backgroundColor: Colors.black.withOpacity(0.08),
                  color: const Color(0xFF16A085),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            _hadith.emoji,
            style: const TextStyle(fontSize: 22),
          ),
        ],
      ),
    );
  }

  Widget _buildExercise() {
    final ex = _exercise;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Text(
            ex.prompt,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border:
                  Border.all(color: const Color(0xFF16A085).withOpacity(0.35), width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  ex.display,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                    height: 1.5,
                    color: Color(0xFF1B4F4A),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '— ${_hadith.source}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: Colors.black.withOpacity(0.4),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          ...List.generate(ex.options.length, (i) {
            final isSelected = _selected == i;
            final isCorrectOption = i == ex.correctIndex;
            Color border = Colors.black.withOpacity(0.12);
            Color bg = Colors.white;
            if (_phase == _Phase.feedback) {
              if (isCorrectOption) {
                border = const Color(0xFF2ECB70);
                bg = const Color(0xFFE9FBEF);
              } else if (isSelected) {
                border = const Color(0xFFFF9F43);
                bg = const Color(0xFFFFF4E8);
              }
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: bg,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _answer(i),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        vertical: 14, horizontal: 16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: border, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      ex.options[i],
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildFeedbackBar() {
    final color =
        _lastCorrect ? const Color(0xFF2ECB70) : const Color(0xFFFF9F43);
    final ex = _exercise;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        border: Border(top: BorderSide(color: color, width: 2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                _lastCorrect
                    ? Icons.check_circle_rounded
                    : Icons.tips_and_updates_rounded,
                color: color,
                size: 26,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _lastCorrect
                      ? 'Maşallah, doğru!'
                      : 'Doğrusu: ${ex.options[ex.correctIndex]}',
                  style: TextStyle(
                    color: Color.lerp(color, Colors.black, 0.35),
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _next,
              style: FilledButton.styleFrom(
                backgroundColor: color,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                _current + 1 >= _exercises.length ? 'Dersi Bitir' : 'Devam Et',
                style:
                    const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResult() {
    final accuracy = _correct / _exercises.length;
    final stars = accuracy >= 0.99 ? 3 : (accuracy >= 0.6 ? 2 : 1);
    final xp = _correct * 20 + stars * 25;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Mascot(
              size: 100,
              excited: stars >= 2,
              message: 'Bu hadisi artık biliyorsun!',
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(3, (i) {
              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 400 + i * 250),
                curve: Curves.elasticOut,
                builder: (context, v, _) => Transform.scale(
                  scale: v,
                  child: Icon(
                    Icons.star_rounded,
                    size: 60,
                    color: i < stars
                        ? GamePalette.accentGold
                        : Colors.black.withOpacity(0.12),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: const Color(0xFF16A085).withOpacity(0.3), width: 2),
            ),
            child: Column(
              children: [
                Text(
                  '“${_hadith.text}”',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    height: 1.45,
                    color: Color(0xFF1B4F4A),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '— ${_hadith.source}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Colors.black.withOpacity(0.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _energyGranted
                ? '+$xp XP · +1 ❤ can · +10 dk'
                : '+$xp XP',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: Colors.black.withOpacity(0.55),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF16A085),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: const Text(
              'Yola Devam',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
            ),
          ),
        ],
      ),
    );
  }
}

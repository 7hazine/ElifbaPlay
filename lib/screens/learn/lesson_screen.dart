import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/badge_controller.dart';
import '../../controllers/learn_controller.dart';
import '../../controllers/score_controller.dart';
import '../../controllers/streak_controller.dart';
import '../../controllers/surah_controller.dart';
import '../../core/theme/arabic_text.dart';
import '../../core/theme/game_palette.dart';
import '../../data/lesson_generator.dart';
import '../../models/lesson.dart';
import '../../services/audio_service.dart';
import '../../utils/lesson_reward.dart';
import '../../widgets/celebration_rain.dart';
import '../../widgets/mascot.dart';

/// Duolingo tarzı ders oynatıcı: ilerleme çubuğu + egzersizler + sonuç.
class LessonScreen extends ConsumerStatefulWidget {
  const LessonScreen({super.key, required this.lesson});

  final Lesson lesson;

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

enum _Phase { answering, feedback, finished }

class _LessonScreenState extends ConsumerState<LessonScreen> {
  late List<Exercise> _exercises;
  late final ConfettiController _confetti;
  int _current = 0;
  int _correct = 0;
  int? _selected;
  bool _lastCorrect = false;
  _Phase _phase = _Phase.answering;
  bool _energyGranted = false;
  bool _reviewPassStarted = false;
  int _baseCount = 0;
  int _baseCorrect = 0;
  final List<Exercise> _wrongQueue = [];

  // matchPairs durumu
  int? _matchLeft;
  final Set<int> _matchedPairs = {};
  bool _matchMistake = false;
  List<int> _rightOrder = [];

  Exercise get _exercise => _exercises[_current];

  @override
  void initState() {
    super.initState();
    _exercises = List<Exercise>.from(
      LessonGenerator.buildExercises(widget.lesson),
    );
    _baseCount = _exercises.length;
    _confetti = ConfettiController(duration: const Duration(seconds: 2));
    _prepareMatch();
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoPlay());
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  void _prepareMatch() {
    final ex = _exercise;
    if (ex.kind == ExerciseKind.matchPairs) {
      _rightOrder = List.generate(ex.pairs.length, (i) => i)
        ..shuffle(Random(_current * 31 + widget.lesson.index * 7 + 3));
    }
  }

  Future<void> _autoPlay() async {
    final ex = _exercise;
    if (ex.kind == ExerciseKind.audioToLetter && ex.letter != null) {
      await ref.read(audioServiceProvider).playLetterWithDuck(ex.letter!.audioPath);
    }
  }

  Future<void> _answer(int index) async {
    if (_phase != _Phase.answering) return;
    final correct = index == _exercise.correctIndex;
    setState(() {
      _selected = index;
      _lastCorrect = correct;
      _phase = _Phase.feedback;
      if (correct) {
        _correct++;
      } else if (!_reviewPassStarted) {
        _wrongQueue.add(_exercise);
      }
    });
    final audio = ref.read(audioServiceProvider);
    if (correct) {
      if (mounted) CelebrationRain.show(context, count: 14);
      await audio.playSuccess();
      // Ra kuralında doğru fonetik sesi çal.
      final ex = _exercise;
      if (ex.kind == ExerciseKind.raRule && ex.letter != null) {
        final path = ex.correctIndex == 0
            ? ex.letter!.audioPathInce ?? ex.letter!.audioPath
            : ex.letter!.audioPathKalin ?? ex.letter!.audioPath;
        await audio.playLetterWithDuck(path);
      }
    } else {
      await audio.playSoftTap();
    }
  }

  Future<void> _matchTap({required bool isLeft, required int index}) async {
    if (_phase != _Phase.answering) return;
    if (_matchedPairs.contains(index) && isLeft) return;

    final audio = ref.read(audioServiceProvider);
    if (isLeft) {
      setState(() => _matchLeft = index);
      final pair = _exercise.pairs[index];
      final matches =
          widget.lesson.letters.where((l) => l.arabic == pair.$1).toList();
      if (matches.isNotEmpty) {
        await audio.playLetterWithDuck(matches.first.audioPath);
      }
      return;
    }

    if (_matchLeft == null) return;
    if (_matchLeft == index) {
      setState(() {
        _matchedPairs.add(index);
        _matchLeft = null;
      });
      await audio.playSuccess();
      if (_matchedPairs.length == _exercise.pairs.length) {
        setState(() {
          _lastCorrect = !_matchMistake;
          if (_lastCorrect) _correct++;
          _phase = _Phase.feedback;
        });
      }
    } else {
      setState(() {
        _matchMistake = true;
        _matchLeft = null;
      });
      await audio.playSoftTap();
    }
  }

  Future<void> _next() async {
    if (_current + 1 >= _exercises.length) {
      // Duolingo tarzı: yanlış yapılan soruları sonda tekrar sor.
      if (!_reviewPassStarted && _wrongQueue.isNotEmpty) {
        setState(() {
          _reviewPassStarted = true;
          _baseCorrect = _correct;
          _exercises = [..._exercises, ..._wrongQueue];
          _wrongQueue.clear();
          _current++;
          _selected = null;
          _matchLeft = null;
          _matchedPairs.clear();
          _matchMistake = false;
          _phase = _Phase.answering;
          _prepareMatch();
        });
        await _autoPlay();
        return;
      }
      // Ders bitti — yıldız ilk geçiş doğruluğuna göre.
      if (!_reviewPassStarted) _baseCorrect = _correct;
      final accuracy = _baseCount == 0 ? 0.0 : _baseCorrect / _baseCount;
      final stars = accuracy >= 0.9 ? 3 : (accuracy >= 0.65 ? 2 : 1);
      final xp = _correct * 15 + stars * 20;
      final prev = ref.read(learnProvider).starsOf(widget.lesson.index);
      ref.read(learnProvider.notifier).completeLesson(
            widget.lesson.index,
            stars,
            xp,
          );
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
      ref.read(streakProvider.notifier).recordActivity();
      checkBadges(
        ref,
        surahCompletedCount: ref.read(surahProvider).completedCount,
      );
      setState(() => _phase = _Phase.finished);
      _confetti.play();
      if (mounted) CelebrationRain.show(context, count: 32);
      await ref.read(audioServiceProvider).playReward();
      return;
    }
    setState(() {
      _current++;
      _selected = null;
      _matchLeft = null;
      _matchedPairs.clear();
      _matchMistake = false;
      _phase = _Phase.answering;
      _prepareMatch();
    });
    await _autoPlay();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FF),
      body: SafeArea(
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
                numberOfParticles: 24,
              ),
            ),
          ],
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
                  color: const Color(0xFF2ECB70),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${_correct}✓',
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              color: Color(0xFF27AE60),
            ),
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
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 20,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: switch (ex.kind) {
              ExerciseKind.matchPairs => _buildMatch(ex),
              _ => _buildChoice(ex),
            },
          ),
        ],
      ),
    );
  }

  // ── Çoktan seçmeli egzersizler ──

  Widget _buildChoice(Exercise ex) {
    final showArabicPrompt = ex.kind == ExerciseKind.letterToName;
    final optionsAreArabic = ex.kind == ExerciseKind.audioToLetter ||
        ex.kind == ExerciseKind.nameToLetter ||
        ex.kind == ExerciseKind.syllablePick;

    return Column(
      children: [
        // Soru görseli
        if (showArabicPrompt && ex.letter != null)
          _PromptCard(
            child: Text(
              ex.letter!.arabic,
              textDirection: TextDirection.rtl,
              style: arabicLetterStyle(
                fontSize: 84,
                color: const Color(0xFF3D5AFE),
              ),
            ),
          )
        else if (ex.kind == ExerciseKind.audioToLetter)
          _PromptCard(
            child: IconButton(
              iconSize: 64,
              onPressed: _autoPlay,
              icon: const Icon(
                Icons.volume_up_rounded,
                color: Color(0xFF3D5AFE),
              ),
            ),
          )
        else if (ex.kind == ExerciseKind.raRule && ex.vowel != null)
          _PromptCard(
            child: Text(
              'ر${ex.vowel!.diacritic}',
              textDirection: TextDirection.rtl,
              style: arabicLetterStyle(
                fontSize: 84,
                color: const Color(0xFF9B7EBD),
              ),
            ),
          )
        else if (ex.kind == ExerciseKind.syllablePick && ex.vowel != null)
          _PromptCard(
            child: Text(
              '${ex.letter!.latin} + ${ex.vowel!.nameTr}',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 30,
                color: Color(0xFF3D5AFE),
              ),
            ),
          ),
        const Spacer(),
        // Seçenekler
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
                  padding:
                      const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: border, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    ex.options[i],
                    textDirection:
                        optionsAreArabic ? TextDirection.rtl : TextDirection.ltr,
                    style: optionsAreArabic
                        ? arabicLetterStyle(fontSize: 30, color: Colors.black87)
                        : const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                  ),
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 8),
      ],
    );
  }

  // ── Eşleştirme egzersizi ──

  Widget _buildMatch(Exercise ex) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(ex.pairs.length, (i) {
              final matched = _matchedPairs.contains(i);
              final selected = _matchLeft == i;
              return _MatchButton(
                label: ex.pairs[i].$1,
                isArabic: true,
                matched: matched,
                selected: selected,
                onTap: () => _matchTap(isLeft: true, index: i),
              );
            }),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(ex.pairs.length, (pos) {
              final i = _rightOrder.length > pos ? _rightOrder[pos] : pos;
              final matched = _matchedPairs.contains(i);
              return _MatchButton(
                label: ex.pairs[i].$2,
                isArabic: false,
                matched: matched,
                selected: false,
                onTap: () => _matchTap(isLeft: false, index: i),
              );
            }),
          ),
        ),
      ],
    );
  }

  // ── Geri bildirim + sonuç ──

  Widget _buildFeedbackBar() {
    final color =
        _lastCorrect ? const Color(0xFF2ECB70) : const Color(0xFFFF9F43);
    final ex = _exercise;
    final correctText = ex.options.isNotEmpty &&
            ex.correctIndex < ex.options.length
        ? ex.options[ex.correctIndex]
        : '';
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
                      ? 'Harika!'
                      : (correctText.isEmpty
                          ? 'Sorun değil, devam!'
                          : 'Doğrusu: $correctText'),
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
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResult() {
    final accuracy = _correct / _exercises.length;
    final stars = accuracy >= 0.9 ? 3 : (accuracy >= 0.65 ? 2 : 1);
    final xp = _correct * 15 + stars * 20;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Mascot(
              size: 110,
              excited: stars >= 2,
              message: stars == 3
                  ? 'Süpersin! Seninle gurur duyuyorum!'
                  : 'Aferin sana, harikaydın!',
            ),
          ),
          const SizedBox(height: 16),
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
                    size: 64,
                    color: i < stars
                        ? GamePalette.accentGold
                        : Colors.black.withOpacity(0.12),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
          Text(
            stars == 3
                ? 'Mükemmel!'
                : stars == 2
                    ? 'Çok iyi!'
                    : 'Ders tamam!',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 28,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$_correct / ${_exercises.length} doğru · +$xp XP'
            '${_energyGranted ? ' · +1 ❤ · +10 dk' : ''}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: Colors.black.withOpacity(0.55),
            ),
          ),
          const SizedBox(height: 32),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF2ECB70),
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

class _PromptCard extends StatelessWidget {
  const _PromptCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.black.withOpacity(0.08), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}

class _MatchButton extends StatelessWidget {
  const _MatchButton({
    required this.label,
    required this.isArabic,
    required this.matched,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool isArabic;
  final bool matched;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final border = matched
        ? const Color(0xFF2ECB70)
        : selected
            ? const Color(0xFF3D5AFE)
            : Colors.black.withOpacity(0.12);
    final bg = matched
        ? const Color(0xFFE9FBEF)
        : selected
            ? const Color(0xFFEDF0FF)
            : Colors.white;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: matched ? null : onTap,
          child: Container(
            width: double.infinity,
            height: 68,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border, width: 2),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              textDirection:
                  isArabic ? TextDirection.rtl : TextDirection.ltr,
              style: isArabic
                  ? arabicLetterStyle(
                      fontSize: 30,
                      color: matched ? const Color(0xFF27AE60) : Colors.black87,
                    )
                  : TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                      color: matched ? const Color(0xFF27AE60) : Colors.black87,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

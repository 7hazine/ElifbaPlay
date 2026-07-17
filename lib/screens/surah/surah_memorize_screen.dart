import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/badge_controller.dart';
import '../../controllers/daily_quest_controller.dart';
import '../../controllers/score_controller.dart';
import '../../controllers/streak_controller.dart';
import '../../controllers/surah_controller.dart';
import '../../core/theme/arabic_text.dart';
import '../../core/theme/game_palette.dart';
import '../../data/surah_database.dart';
import '../../services/audio_service.dart';
import '../../utils/lesson_reward.dart';
import '../../widgets/celebration_rain.dart';

/// Sure seçici — ezber moduna giriş.
class SurahMemorizePickerScreen extends StatelessWidget {
  const SurahMemorizePickerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black87,
        title: const Text(
          'Sure ezber',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: SurahDatabase.all.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final s = SurahDatabase.all[i];
          return Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SurahMemorizeScreen(surah: s),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Text(s.emoji, style: const TextStyle(fontSize: 28)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            '${s.ayahCount} ayet · parçala · birleştir',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                              color: Colors.black.withOpacity(0.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      s.arabicName,
                      textDirection: TextDirection.rtl,
                      style: arabicLetterStyle(fontSize: 18),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

enum _MemPhase { learn, quizMissing, quizOrder, done }

/// Ayeti parçalara böl → sırayla ezberle → eksik parça / sıralama quiz.
class SurahMemorizeScreen extends ConsumerStatefulWidget {
  const SurahMemorizeScreen({super.key, required this.surah});

  final Surah surah;

  @override
  ConsumerState<SurahMemorizeScreen> createState() =>
      _SurahMemorizeScreenState();
}

class _SurahMemorizeScreenState extends ConsumerState<SurahMemorizeScreen> {
  late final ConfettiController _confetti;
  late final List<_AyahParts> _ayahParts;

  int _ayahIndex = 0;
  int _partIndex = 0;
  _MemPhase _phase = _MemPhase.learn;
  int _correct = 0;
  int _totalQuiz = 0;
  int? _selected;
  List<String> _orderChoices = [];
  List<String> _orderBuilt = [];
  List<String> _expectedOrder = [];
  List<String> _missingOptions = [];
  int _missingCorrect = 0;
  String _missingPrompt = '';

  _AyahParts get _current => _ayahParts[_ayahIndex];

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 2));
    _ayahParts = widget.surah.ayat.map(_splitAyah).toList();
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  static _AyahParts _splitAyah(SurahAyah ayah) {
    final words = ayah.transliteration
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.length <= 2) {
      return _AyahParts(ayah: ayah, parts: [ayah.transliteration]);
    }
    if (words.length >= 6) {
      final a = (words.length / 3).ceil();
      final b = (words.length * 2 / 3).ceil();
      return _AyahParts(
        ayah: ayah,
        parts: [
          words.sublist(0, a).join(' '),
          words.sublist(a, b).join(' '),
          words.sublist(b).join(' '),
        ],
      );
    }
    final mid = (words.length / 2).ceil();
    return _AyahParts(
      ayah: ayah,
      parts: [
        words.sublist(0, mid).join(' '),
        words.sublist(mid).join(' '),
      ],
    );
  }

  Future<void> _playSnippet() async {
    await ref.read(audioServiceProvider).playSurahSnippet();
  }

  void _nextLearn() {
    if (_partIndex + 1 < _current.parts.length) {
      setState(() => _partIndex++);
      return;
    }
    if (_ayahIndex + 1 < _ayahParts.length) {
      setState(() {
        _ayahIndex++;
        _partIndex = 0;
      });
      return;
    }
    _startMissingQuiz();
  }

  void _startMissingQuiz() {
    final rng = Random(widget.surah.id.hashCode);
    final candidates =
        _ayahParts.where((a) => a.parts.length >= 2).toList();
    if (candidates.isEmpty) {
      _startOrderQuiz();
      return;
    }
    final target = candidates[rng.nextInt(candidates.length)];
    final hide = rng.nextInt(target.parts.length);
    final shown = List<String>.from(target.parts);
    final answer = shown[hide];
    shown[hide] = '_____';
    final pool = <String>{answer};
    for (final a in _ayahParts) {
      pool.addAll(a.parts);
    }
    final opts = pool.toList()..shuffle(rng);
    final limited = opts.take(4).toList();
    if (!limited.contains(answer)) {
      limited[rng.nextInt(limited.length)] = answer;
    }
    setState(() {
      _phase = _MemPhase.quizMissing;
      _missingPrompt = shown.join(' · ');
      _missingOptions = limited;
      _missingCorrect = limited.indexOf(answer);
      _selected = null;
      _totalQuiz++;
    });
  }

  void _answerMissing(int i) {
    final ok = i == _missingCorrect;
    setState(() {
      _selected = i;
      if (ok) _correct++;
    });
    final audio = ref.read(audioServiceProvider);
    if (ok) {
      audio.playSuccess();
      CelebrationRain.show(context, count: 10);
    } else {
      audio.playSoftTap();
    }
    Future<void>.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      _startOrderQuiz();
    });
  }

  void _startOrderQuiz() {
    final rng = Random(widget.surah.id.hashCode + 99);
    final candidates =
        _ayahParts.where((a) => a.parts.length >= 2).toList();
    final target = candidates.isEmpty
        ? _ayahParts.first
        : candidates[rng.nextInt(candidates.length)];
    final expected = List<String>.from(target.parts);
    final shuffled = List<String>.from(expected)..shuffle(rng);
    setState(() {
      _phase = _MemPhase.quizOrder;
      _orderChoices = shuffled;
      _orderBuilt = [];
      _expectedOrder = expected;
      _totalQuiz++;
    });
  }

  void _tapOrderPart(String part) {
    setState(() {
      _orderChoices.remove(part);
      _orderBuilt.add(part);
    });
    if (_orderChoices.isNotEmpty) return;

    final ok = _listEquals(_orderBuilt, _expectedOrder);
    if (ok) {
      _correct++;
      ref.read(audioServiceProvider).playSuccess();
      CelebrationRain.show(context, count: 12);
    } else {
      ref.read(audioServiceProvider).playSoftTap();
    }
    Future<void>.delayed(const Duration(milliseconds: 800), _finish);
  }

  bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Future<void> _finish() async {
    final accuracy = _totalQuiz == 0 ? 1.0 : _correct / _totalQuiz;
    final stars = accuracy >= 0.99 ? 3 : (accuracy >= 0.5 ? 2 : 1);
    final xp = 40 + stars * 30 + _correct * 15;
    final nodeIndex = widget.surah.ayahCount;
    final nodeKey = '${widget.surah.id}:$nodeIndex';
    final prev = ref.read(surahProvider).nodeStarsOf(nodeKey);

    ref
        .read(surahProvider.notifier)
        .completeNode(widget.surah.id, nodeIndex, stars);
    ref.read(scoreProvider.notifier).addInstantPoints(xp, stars: stars);
    maybeGrantLessonEnergyReward(
      ref,
      starsEarned: stars,
      previousBestStars: prev,
    );
    ref.read(streakProvider.notifier).recordActivity();
    ref.read(dailyQuestProvider.notifier).complete(DailyQuestKind.faith);
    checkBadges(
      ref,
      surahCompletedCount: ref.read(surahProvider).completedCount,
    );

    setState(() => _phase = _MemPhase.done);
    _confetti.play();
    if (mounted) CelebrationRain.show(context, count: 28);
    await ref.read(audioServiceProvider).playReward();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE8FBF9), Color(0xFFFDF6EC)],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                        Expanded(
                          child: Text(
                            widget.surah.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                            ),
                          ),
                        ),
                        Text(
                          switch (_phase) {
                            _MemPhase.learn =>
                              'Ezber ${_ayahIndex + 1}/${_ayahParts.length}',
                            _MemPhase.quizMissing => 'Eksik parça',
                            _MemPhase.quizOrder => 'Sırala',
                            _MemPhase.done => 'Bitti',
                          },
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Colors.black.withOpacity(0.5),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(child: _buildBody()),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.topCenter,
                child: ConfettiWidget(
                  confettiController: _confetti,
                  blastDirectionality: BlastDirectionality.explosive,
                  shouldLoop: false,
                  numberOfParticles: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (_phase) {
      case _MemPhase.learn:
        return _buildLearn();
      case _MemPhase.quizMissing:
        return _buildMissing();
      case _MemPhase.quizOrder:
        return _buildOrder();
      case _MemPhase.done:
        return _buildDone();
    }
  }

  Widget _buildLearn() {
    final part = _current.parts[_partIndex];
    return Column(
      children: [
        Text(
          _current.ayah.arabic,
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.center,
          style: arabicLetterStyle(fontSize: 28),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF00A8A8), width: 2),
          ),
          child: Column(
            children: [
              Text(
                'Parça ${_partIndex + 1}/${_current.parts.length}',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Colors.black.withOpacity(0.45),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                part,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 22,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _current.ayah.meaning,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.black.withOpacity(0.55),
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        OutlinedButton.icon(
          onPressed: _playSnippet,
          icon: const Icon(Icons.volume_up_rounded),
          label: const Text('Dinle'),
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: _nextLearn,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            backgroundColor: const Color(0xFF00A8A8),
          ),
          child: Text(
            _partIndex + 1 >= _current.parts.length &&
                    _ayahIndex + 1 >= _ayahParts.length
                ? 'Quiz\'e geç'
                : 'Sonraki parça',
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
      ],
    );
  }

  Widget _buildMissing() {
    return Column(
      children: [
        const Text(
          'Eksik parçayı bul',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            _missingPrompt,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
        ),
        const SizedBox(height: 16),
        ...List.generate(_missingOptions.length, (i) {
          final selected = _selected == i;
          final correct = _selected != null && i == _missingCorrect;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: correct
                  ? const Color(0xFFC8E6C9)
                  : selected
                      ? const Color(0xFFFFCDD2)
                      : Colors.white,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _selected == null ? () => _answerMissing(i) : null,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    _missingOptions[i],
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildOrder() {
    return Column(
      children: [
        const Text(
          'Parçaları doğru sıraya diz',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 80),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: GamePalette.accentGold, width: 2),
          ),
          alignment: Alignment.center,
          child: Text(
            _orderBuilt.isEmpty ? '…' : _orderBuilt.join(' · '),
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final p in _orderChoices)
              ActionChip(
                label: Text(
                  p,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onPressed: () => _tapOrderPart(p),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildDone() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text('🌟', style: TextStyle(fontSize: 56)),
        const SizedBox(height: 12),
        const Text(
          'Ezber tamam!',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24),
        ),
        const SizedBox(height: 8),
        Text(
          'Doğru: $_correct / $_totalQuiz',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: Colors.black.withOpacity(0.55),
          ),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: const Text('Tamam'),
        ),
      ],
    );
  }
}

class _AyahParts {
  const _AyahParts({required this.ayah, required this.parts});
  final SurahAyah ayah;
  final List<String> parts;
}

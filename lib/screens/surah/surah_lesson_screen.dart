import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../controllers/badge_controller.dart';
import '../../controllers/score_controller.dart';
import '../../controllers/streak_controller.dart';
import '../../controllers/surah_controller.dart';
import '../../core/theme/arabic_text.dart';
import '../../core/theme/game_palette.dart';
import '../../data/badge_catalog.dart' as badges;
import '../../data/surah_database.dart';
import '../../services/audio_service.dart';
import '../../utils/lesson_reward.dart';
import '../../widgets/celebration_rain.dart';
import '../../widgets/mascot.dart';

/// Sure dersi oynatıcı — Duolingo tarzı: ayet dinle/oku, okunuş seç,
/// boşluk doldur, ayet sıralama.
class SurahLessonScreen extends ConsumerStatefulWidget {
  const SurahLessonScreen({
    super.key,
    required this.surah,
    required this.nodeIndex,
  });

  final Surah surah;

  /// 0..ayahCount-1 → ayet dersi, ayahCount → final tekrar dersi.
  final int nodeIndex;

  bool get isFinalNode => nodeIndex >= surah.ayahCount;

  @override
  ConsumerState<SurahLessonScreen> createState() => _SurahLessonScreenState();
}

enum _Phase { answering, feedback, finished }

enum _ExKind { listenPick, fillBlank, order }

class _SurahExercise {
  _SurahExercise({
    required this.kind,
    required this.prompt,
    this.ayah,
    this.options = const [],
    this.correctIndex = 0,
    this.orderItems = const [],
    this.blankedText,
  });

  final _ExKind kind;
  final String prompt;
  final SurahAyah? ayah;
  final List<String> options;
  final int correctIndex;

  /// order için: doğru sıradaki ayetler.
  final List<SurahAyah> orderItems;

  /// fillBlank için: boşluklu okunuş metni.
  final String? blankedText;
}

class _SurahLessonScreenState extends ConsumerState<SurahLessonScreen> {
  late final List<_SurahExercise> _exercises;
  late final ConfettiController _confetti;
  final FlutterTts _tts = FlutterTts();

  int _current = 0;
  int _correct = 0;
  int? _selected;
  bool _lastCorrect = false;
  _Phase _phase = _Phase.answering;
  List<badges.Badge> _newBadges = const [];

  // order egzersizi durumu
  List<int> _orderShuffled = [];
  int _orderNext = 0;
  bool _orderMistake = false;

  _SurahExercise get _exercise => _exercises[_current];

  @override
  void initState() {
    super.initState();
    _exercises = _buildExercises();
    _confetti = ConfettiController(duration: const Duration(seconds: 2));
    _initTts();
    _prepareOrder();
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoPlay());
  }

  Future<void> _initTts() async {
    try {
      await _tts.setLanguage('ar-SA');
      await _tts.setSpeechRate(0.4);
      await _tts.setVolume(1.0);
    } catch (_) {}
  }

  @override
  void dispose() {
    _confetti.dispose();
    _tts.stop();
    super.dispose();
  }

  // ── Egzersiz üretimi (deterministik) ──

  List<_SurahExercise> _buildExercises() {
    final surah = widget.surah;
    final rng = Random(surah.id.hashCode * 131 + widget.nodeIndex * 17);
    final result = <_SurahExercise>[];

    if (!widget.isFinalNode) {
      final ayah = surah.ayat[widget.nodeIndex];
      result.add(_makeListenPick(ayah, rng));
      result.add(_makeFillBlank(ayah, rng));
      // Uzun ayetlerde ikinci bir boşluk doldurma.
      if (ayah.transliteration.split(' ').length >= 4) {
        result.add(_makeFillBlank(ayah, rng));
      }
      // Bu düğüme kadar öğrenilen bir ayetten tekrar sorusu.
      if (widget.nodeIndex > 0) {
        final prev = surah.ayat[rng.nextInt(widget.nodeIndex)];
        result.add(_makeListenPick(prev, rng));
      }
    } else {
      // Final tekrar: sıralama + karışık sorular.
      result.add(_SurahExercise(
        kind: _ExKind.order,
        prompt: 'Ayetleri doğru sıraya diz',
        orderItems: surah.ayat,
      ));
      final a1 = surah.ayat[rng.nextInt(surah.ayahCount)];
      result.add(_makeFillBlank(a1, rng));
      final a2 = surah.ayat[rng.nextInt(surah.ayahCount)];
      result.add(_makeListenPick(a2, rng));
    }
    return result;
  }

  _SurahExercise _makeListenPick(SurahAyah ayah, Random rng) {
    // Yanıltıcılar: tüm surelerin diğer ayetlerinden.
    final pool = <SurahAyah>[
      for (final s in SurahDatabase.all)
        for (final a in s.ayat)
          if (a.transliteration != ayah.transliteration) a,
    ]..shuffle(rng);
    final options = <String>[
      ayah.transliteration,
      ...pool.take(3).map((a) => a.transliteration),
    ]..shuffle(rng);
    return _SurahExercise(
      kind: _ExKind.listenPick,
      prompt: 'Ayeti dinle, doğru okunuşu seç',
      ayah: ayah,
      options: options,
      correctIndex: options.indexOf(ayah.transliteration),
    );
  }

  _SurahExercise _makeFillBlank(SurahAyah ayah, Random rng) {
    final words = ayah.transliteration.split(' ');
    final blankIndex = words.length == 1 ? 0 : rng.nextInt(words.length);
    final correctWord = words[blankIndex];

    // Kelime havuzu: bu surenin tüm ayetlerindeki farklı kelimeler.
    final wordPool = <String>{
      for (final a in widget.surah.ayat) ...a.transliteration.split(' '),
      // Havuz küçükse diğer surelerden takviye.
      for (final s in SurahDatabase.all)
        for (final a in s.ayat) ...a.transliteration.split(' '),
    }..remove(correctWord);
    final distractors = wordPool.toList()..shuffle(rng);

    final options = <String>[correctWord, ...distractors.take(3)]
      ..shuffle(rng);
    final blanked = [
      for (var i = 0; i < words.length; i++)
        i == blankIndex ? '＿＿＿' : words[i],
    ].join(' ');

    return _SurahExercise(
      kind: _ExKind.fillBlank,
      prompt: 'Eksik kelimeyi seç',
      ayah: ayah,
      options: options,
      correctIndex: options.indexOf(correctWord),
      blankedText: blanked,
    );
  }

  void _prepareOrder() {
    final ex = _exercise;
    if (ex.kind == _ExKind.order) {
      _orderShuffled = List.generate(ex.orderItems.length, (i) => i)
        ..shuffle(Random(widget.surah.id.hashCode + 41));
      // Karışmadıysa döndür.
      if (_orderShuffled.length > 1 &&
          List.generate(_orderShuffled.length, (i) => i)
              .every((i) => _orderShuffled[i] == i)) {
        _orderShuffled = [
          ..._orderShuffled.sublist(1),
          _orderShuffled.first,
        ];
      }
      _orderNext = 0;
      _orderMistake = false;
    }
  }

  // ── Ses ──

  Future<void> _speakAyah(SurahAyah ayah) async {
    try {
      await _tts.stop();
      await _tts.speak(ayah.arabic);
    } catch (_) {}
  }

  Future<void> _autoPlay() async {
    final ex = _exercise;
    if (ex.kind == _ExKind.listenPick && ex.ayah != null) {
      await _speakAyah(ex.ayah!);
    }
  }

  // ── Cevaplar ──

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
      if (mounted) CelebrationRain.show(context, count: 14);
      await audio.playSuccess();
    } else {
      await audio.playSoftTap();
    }
  }

  /// [ayahIndex]: tıklanan kartın gerçek ayet sırası (0 tabanlı).
  Future<void> _orderTapAyah(int ayahIndex) async {
    if (_phase != _Phase.answering) return;
    if (ayahIndex < _orderNext) return; // zaten doğru yerleşti

    final audio = ref.read(audioServiceProvider);
    if (ayahIndex == _orderNext) {
      setState(() => _orderNext++);
      await audio.playSuccess();
      if (_orderNext >= _exercise.orderItems.length) {
        setState(() {
          _lastCorrect = !_orderMistake;
          if (_lastCorrect) _correct++;
          _phase = _Phase.feedback;
        });
        if (_lastCorrect && mounted) {
          CelebrationRain.show(context, count: 14);
        }
      }
    } else {
      setState(() => _orderMistake = true);
      await audio.playSoftTap();
    }
  }

  Future<void> _next() async {
    if (_current + 1 >= _exercises.length) {
      await _finishLesson();
      return;
    }
    setState(() {
      _current++;
      _selected = null;
      _phase = _Phase.answering;
      _prepareOrder();
    });
    await _autoPlay();
  }

  Future<void> _finishLesson() async {
    final accuracy = _correct / _exercises.length;
    final stars = accuracy >= 0.9 ? 3 : (accuracy >= 0.65 ? 2 : 1);
    final xp = _correct * 15 + stars * 20;

    final surahId = widget.surah.id;
    final nodeKey = '$surahId:${widget.nodeIndex}';
    final prev = ref.read(surahProvider).nodeStarsOf(nodeKey);

    ref
        .read(surahProvider.notifier)
        .completeNode(surahId, widget.nodeIndex, stars);
    ref.read(scoreProvider.notifier).addInstantPoints(xp, stars: stars);
    maybeGrantLessonEnergyReward(
      ref,
      starsEarned: stars,
      previousBestStars: prev,
    );
    ref.read(streakProvider.notifier).recordActivity();
    final newBadges = checkBadges(
      ref,
      surahCompletedCount: ref.read(surahProvider).completedCount,
    );

    setState(() {
      _phase = _Phase.finished;
      _newBadges = newBadges;
    });
    _confetti.play();
    if (mounted) CelebrationRain.show(context, count: 32);
    await ref.read(audioServiceProvider).playReward();
  }

  // ── UI ──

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
                  color: const Color(0xFF00A8A8),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '$_correct✓',
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              color: Color(0xFF00A8A8),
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
              _ExKind.order => _buildOrder(ex),
              _ => _buildChoice(ex),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildChoice(_SurahExercise ex) {
    return SingleChildScrollView(
      child: Column(
        children: [
          if (ex.kind == _ExKind.listenPick && ex.ayah != null)
            _AyahPromptCard(
              arabic: ex.ayah!.arabic,
              onPlay: () => _speakAyah(ex.ayah!),
            )
          else if (ex.kind == _ExKind.fillBlank && ex.ayah != null)
            _BlankPromptCard(
              arabic: ex.ayah!.arabic,
              blankedText: ex.blankedText ?? '',
              onPlay: () => _speakAyah(ex.ayah!),
            ),
          const SizedBox(height: 16),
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

  Widget _buildOrder(_SurahExercise ex) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF00A8A8).withOpacity(0.1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(Icons.touch_app_rounded,
                  color: Color(0xFF00A8A8), size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Sıradaki: ${_orderNext + 1}. ayet — kartlara sırayla dokun',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: Color(0xFF00807F),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: ListView(
            children: [
              for (final ayahIndex in _orderShuffled)
                _OrderCard(
                  text: ex.orderItems[ayahIndex].transliteration,
                  placedNumber:
                      ayahIndex < _orderNext ? ayahIndex + 1 : null,
                  onTap: () => _orderTapAyah(ayahIndex),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFeedbackBar() {
    final color =
        _lastCorrect ? const Color(0xFF2ECB70) : const Color(0xFFFF9F43);
    final ex = _exercise;
    final correctText =
        ex.options.isNotEmpty && ex.correctIndex < ex.options.length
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
          if (ex.ayah != null) ...[
            const SizedBox(height: 6),
            Text(
              'Anlamı: ${ex.ayah!.meaning}',
              style: TextStyle(
                color: Colors.black.withOpacity(0.55),
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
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

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Mascot(
              size: 110,
              excited: stars >= 2,
              message: widget.isFinalNode
                  ? '${widget.surah.name} tamamlandı, maşallah!'
                  : (stars == 3
                      ? 'Süpersin! Seninle gurur duyuyorum!'
                      : 'Aferin sana, harikaydın!'),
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
            '$_correct / ${_exercises.length} doğru · +$xp XP',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: Colors.black.withOpacity(0.55),
            ),
          ),
          if (_newBadges.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              'Yeni rozet kazandın!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 16,
                color: Colors.black.withOpacity(0.7),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final b in _newBadges)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF6DC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: GamePalette.accentGold,
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      '${b.emoji} ${b.name}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 32),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF00A8A8),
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

class _AyahPromptCard extends StatelessWidget {
  const _AyahPromptCard({required this.arabic, required this.onPlay});

  final String arabic;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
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
      child: Column(
        children: [
          Text(
            arabic,
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: arabicLetterStyle(
              fontSize: 30,
              color: const Color(0xFF00807F),
              height: 1.7,
            ),
          ),
          const SizedBox(height: 4),
          IconButton(
            iconSize: 40,
            onPressed: onPlay,
            icon: const Icon(
              Icons.volume_up_rounded,
              color: Color(0xFF00A8A8),
            ),
          ),
        ],
      ),
    );
  }
}

class _BlankPromptCard extends StatelessWidget {
  const _BlankPromptCard({
    required this.arabic,
    required this.blankedText,
    required this.onPlay,
  });

  final String arabic;
  final String blankedText;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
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
      child: Column(
        children: [
          Text(
            arabic,
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: arabicLetterStyle(
              fontSize: 24,
              color: Colors.black87,
              height: 1.7,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            blankedText,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 18,
              color: Color(0xFF00807F),
            ),
          ),
          const SizedBox(height: 2),
          IconButton(
            iconSize: 34,
            onPressed: onPlay,
            icon: const Icon(
              Icons.volume_up_rounded,
              color: Color(0xFF00A8A8),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.text,
    required this.placedNumber,
    required this.onTap,
  });

  final String text;

  /// Doğru yerleştiyse ayet numarası, aksi halde null.
  final int? placedNumber;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final placed = placedNumber != null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Material(
        color: placed ? const Color(0xFFE9FBEF) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: placed ? null : onTap,
          child: Container(
            width: double.infinity,
            padding:
                const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: placed
                    ? const Color(0xFF2ECB70)
                    : Colors.black.withOpacity(0.12),
                width: 2,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: placed
                        ? const Color(0xFF2ECB70)
                        : Colors.black.withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    placed ? '$placedNumber' : '?',
                    style: TextStyle(
                      color: placed ? Colors.white : Colors.black45,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: placed
                          ? const Color(0xFF27AE60)
                          : Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

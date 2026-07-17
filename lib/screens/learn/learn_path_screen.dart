import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/learn_controller.dart';
import '../../controllers/streak_controller.dart';
import '../../core/theme/game_palette.dart';
import '../../data/lesson_generator.dart';
import '../../models/lesson.dart';
import '../home/home_screen.dart';
import '../surah/surah_path_screen.dart';
import 'lesson_screen.dart';

/// Duolingo tarzı öğrenme yolu: üniteler + zigzag ders düğümleri.
class LearnPathScreen extends ConsumerWidget {
  const LearnPathScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final learn = ref.watch(learnProvider);
    final streak = ref.watch(streakProvider);
    final units = LessonGenerator.units;
    final lessons = LessonGenerator.lessons;

    final items = <Widget>[];
    items.add(_PathHeader(
      learn: learn,
      lessonCount: lessons.length,
      streakCount: streak.currentStreak,
    ));
    items.add(const _SurahEntryCard());
    items.add(const _LettersEntryCard());

    for (final unit in units) {
      items.add(_UnitBanner(unit: unit));
      final unitLessons =
          lessons.where((l) => l.unitIndex == unit.index).toList();
      for (var i = 0; i < unitLessons.length; i++) {
        final lesson = unitLessons[i];
        items.add(
          _LessonNode(
            lesson: lesson,
            unit: unit,
            // Zigzag hizalama: 0 → merkez-sol, 1 → merkez-sağ...
            alignment: switch (i % 4) {
              0 => const Alignment(-0.45, 0),
              1 => const Alignment(0.45, 0),
              2 => const Alignment(0.7, 0),
              _ => const Alignment(-0.2, 0),
            },
            state: !learn.isUnlocked(lesson.index)
                ? _NodeState.locked
                : learn.isCompleted(lesson.index)
                    ? _NodeState.done
                    : _NodeState.current,
            stars: learn.starsOf(lesson.index),
            onTap: () {
              if (!learn.isUnlocked(lesson.index)) return;
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => LessonScreen(lesson: lesson),
                ),
              );
            },
          ),
        );
      }
    }
    items.add(const SizedBox(height: 32));

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFEFF6FF), Color(0xFFFDF6EC)],
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: items,
      ),
    );
  }
}

class _PathHeader extends StatelessWidget {
  const _PathHeader({
    required this.learn,
    required this.lessonCount,
    required this.streakCount,
  });

  final LearnState learn;
  final int lessonCount;
  final int streakCount;

  @override
  Widget build(BuildContext context) {
    final done = learn.starsByLesson.length;
    final progress = lessonCount == 0 ? 0.0 : done / lessonCount;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2ECB70), Color(0xFF27AE60)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF27AE60).withOpacity(0.35),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.school_rounded, color: Colors.white, size: 30),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Elifba Yolculuğu',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Text('🔥', style: TextStyle(fontSize: 15)),
                    const SizedBox(width: 3),
                    Text(
                      '$streakCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.star_rounded,
                        color: GamePalette.accentGold, size: 18),
                    const SizedBox(width: 4),
                    Text(
                      '${learn.totalStars}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                padding: EdgeInsets.zero,
                constraints:
                    const BoxConstraints(minWidth: 36, minHeight: 36),
                tooltip: 'Harfler',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        appBar: AppBar(
                          title: const Text('Harfler Kütüphanesi',
                              style: TextStyle(fontWeight: FontWeight.w900)),
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.black87,
                          elevation: 0,
                        ),
                        body: const HomeScreen(),
                      ),
                    ),
                  );
                },
                icon: const Icon(
                  Icons.abc_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 12,
              backgroundColor: Colors.black.withOpacity(0.18),
              color: GamePalette.accentGold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$done / $lessonCount ders tamamlandı · ${learn.totalLessonXp} XP',
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

/// Sure Yolculuğu'na giriş kartı (shell'e dokunmadan erişim).
class _SurahEntryCard extends StatelessWidget {
  const _SurahEntryCard();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SurahPathScreen()),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFF00A8A8).withOpacity(0.45),
                width: 2,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00BFB3), Color(0xFF00A8A8)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.auto_stories_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Sure Yolculuğu',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        'Fatiha, İhlas, Felak, Nas ve Kevser\'i öğren!',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          color: Colors.black.withOpacity(0.5),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.black.withOpacity(0.4),
                  size: 28,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LettersEntryCard extends StatelessWidget {
  const _LettersEntryCard();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => Scaffold(
                  appBar: AppBar(
                    title: const Text('Harfler Kütüphanesi',
                        style: TextStyle(fontWeight: FontWeight.w900)),
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.black87,
                    elevation: 0,
                  ),
                  body: const HomeScreen(),
                ),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFF5B8CFF).withOpacity(0.45),
                width: 2,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF5B8CFF), Color(0xFFB388FF)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.abc_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Harfler Kütüphanesi',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '28 harfi keşfet, dinle, incele',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.black.withOpacity(0.4),
                  size: 28,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UnitBanner extends StatelessWidget {
  const _UnitBanner({required this.unit});

  final LearnUnit unit;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: unit.color.withOpacity(0.14),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: unit.color.withOpacity(0.45), width: 1.5),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: unit.color,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Text(
                '${unit.index + 1}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    unit.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    unit.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      color: Colors.black.withOpacity(0.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _NodeState { locked, current, done }

class _LessonNode extends StatefulWidget {
  const _LessonNode({
    required this.lesson,
    required this.unit,
    required this.alignment,
    required this.state,
    required this.stars,
    required this.onTap,
  });

  final Lesson lesson;
  final LearnUnit unit;
  final Alignment alignment;
  final _NodeState state;
  final int stars;
  final VoidCallback onTap;

  @override
  State<_LessonNode> createState() => _LessonNodeState();
}

class _LessonNodeState extends State<_LessonNode>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
      lowerBound: 0.96,
      upperBound: 1.06,
    );
    if (widget.state == _NodeState.current) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _LessonNode old) {
    super.didUpdateWidget(old);
    if (widget.state == _NodeState.current && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (widget.state != _NodeState.current && _pulse.isAnimating) {
      _pulse.stop();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = switch (widget.state) {
      _NodeState.locked => const Color(0xFFB9BFCC),
      _ => widget.unit.color,
    };

    final node = GestureDetector(
      onTap: widget.onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScaleTransition(
            scale: widget.state == _NodeState.current
                ? _pulse
                : const AlwaysStoppedAnimation(1),
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [color, Color.lerp(color, Colors.black, 0.25)!],
                ),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 4),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(
                        widget.state == _NodeState.current ? 0.55 : 0.3),
                    blurRadius:
                        widget.state == _NodeState.current ? 18 : 8,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Icon(
                switch (widget.state) {
                  _NodeState.locked => Icons.lock_rounded,
                  _NodeState.done => Icons.check_rounded,
                  _NodeState.current => widget.lesson.icon,
                },
                color: Colors.white,
                size: 32,
              ),
            ),
          ),
          const SizedBox(height: 4),
          // Yıldızlar
          if (widget.state == _NodeState.done)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                return Icon(
                  Icons.star_rounded,
                  size: 16,
                  color: i < widget.stars
                      ? GamePalette.accentGold
                      : Colors.black.withOpacity(0.15),
                );
              }),
            )
          else
            Text(
              widget.lesson.title,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 11,
                color: widget.state == _NodeState.locked
                    ? Colors.black.withOpacity(0.35)
                    : Colors.black.withOpacity(0.65),
              ),
            ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SizedBox(
        height: 100,
        child: Align(alignment: widget.alignment, child: node),
      ),
    );
  }
}

/// Yol çizgisi için hafif nokta deseni (dekoratif).
class PathDotsPainter extends CustomPainter {
  PathDotsPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final rng = Random(7);
    for (var i = 0; i < 12; i++) {
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        2,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant PathDotsPainter old) => old.color != color;
}

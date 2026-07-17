import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/surah_controller.dart';
import '../../core/theme/arabic_text.dart';
import '../../core/theme/game_palette.dart';
import '../../data/surah_database.dart';
import 'surah_lesson_screen.dart';
import 'surah_memorize_screen.dart';

/// Duolingo tarzı sure yolu: her sure bir ünite, ayet dersleri düğümler,
/// sonda "Tekrar" düğümü sureyi tamamlar.
class SurahPathScreen extends ConsumerWidget {
  const SurahPathScreen({super.key});

  static const _unitColors = [
    Color(0xFF00A8A8),
    Color(0xFFFF9F43),
    Color(0xFF8E7CC3),
    Color(0xFF5B8CFF),
    Color(0xFFFF6B9D),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final surahState = ref.watch(surahProvider);

    final items = <Widget>[];
    items.add(_PathHeader(state: surahState));
    items.add(
      Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const SurahMemorizePickerScreen(),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFF8E7CC3).withOpacity(0.45),
                  width: 1.5,
                ),
              ),
              child: const Row(
                children: [
                  Text('🧠', style: TextStyle(fontSize: 22)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sure ezber modu',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          'Parçala · ezberle · birleştir',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: Colors.black45),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    for (var s = 0; s < SurahDatabase.all.length; s++) {
      final surah = SurahDatabase.all[s];
      final color = _unitColors[s % _unitColors.length];
      final surahUnlocked = surahState.isSurahUnlocked(s);
      final unlockedNode = surahState.unlockedNodeOf(surah.id);

      items.add(_SurahBanner(
        surah: surah,
        color: color,
        stars: surahState.starsOf(surah.id),
        locked: !surahUnlocked,
      ));

      final nodeCount = surah.ayahCount + 1; // ayetler + tekrar
      for (var n = 0; n < nodeCount; n++) {
        final isFinal = n == surah.ayahCount;
        final nodeState = !surahUnlocked || n > unlockedNode
            ? _NodeState.locked
            : n < unlockedNode
                ? _NodeState.done
                : _NodeState.current;
        items.add(
          _AyahNode(
            label: isFinal ? 'Tekrar' : 'Ayet ${n + 1}',
            icon: isFinal
                ? Icons.workspace_premium_rounded
                : Icons.menu_book_rounded,
            color: color,
            state: nodeState,
            alignment: switch (n % 4) {
              0 => const Alignment(-0.45, 0),
              1 => const Alignment(0.45, 0),
              2 => const Alignment(0.7, 0),
              _ => const Alignment(-0.2, 0),
            },
            onTap: () {
              if (nodeState == _NodeState.locked) return;
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SurahLessonScreen(
                    surah: surah,
                    nodeIndex: n,
                  ),
                ),
              );
            },
          ),
        );
      }
    }
    items.add(const SizedBox(height: 32));

    return Scaffold(
      body: SafeArea(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFE8FBF9), Color(0xFFFDF6EC)],
            ),
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            children: items,
          ),
        ),
      ),
    );
  }
}

class _PathHeader extends StatelessWidget {
  const _PathHeader({required this.state});

  final SurahState state;

  @override
  Widget build(BuildContext context) {
    final total = SurahDatabase.all.length;
    final done = state.completedCount;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF00BFB3), Color(0xFF00A8A8)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00A8A8).withOpacity(0.35),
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
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded,
                    color: Colors.white, size: 26),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.auto_stories_rounded,
                  color: Colors.white, size: 30),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Sure Yolculuğu',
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
                    const Icon(Icons.star_rounded,
                        color: GamePalette.accentGold, size: 18),
                    const SizedBox(width: 4),
                    Text(
                      '${state.starsBySurah.values.fold(0, (a, b) => a + b)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : done / total,
              minHeight: 12,
              backgroundColor: Colors.black.withOpacity(0.18),
              color: GamePalette.accentGold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$done / $total sure tamamlandı',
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

class _SurahBanner extends StatelessWidget {
  const _SurahBanner({
    required this.surah,
    required this.color,
    required this.stars,
    required this.locked,
  });

  final Surah surah;
  final Color color;
  final int stars;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Opacity(
        opacity: locked ? 0.55 : 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.14),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withOpacity(0.45), width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  locked ? '🔒' : surah.emoji,
                  style: const TextStyle(fontSize: 22),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      surah.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      surah.subtitle,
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
              const SizedBox(width: 8),
              if (stars > 0)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (i) {
                    return Icon(
                      Icons.star_rounded,
                      size: 18,
                      color: i < stars
                          ? GamePalette.accentGold
                          : Colors.black.withOpacity(0.15),
                    );
                  }),
                )
              else
                Text(
                  surah.arabicName,
                  textDirection: TextDirection.rtl,
                  style: arabicLetterStyle(
                    fontSize: 20,
                    color: color,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _NodeState { locked, current, done }

class _AyahNode extends StatefulWidget {
  const _AyahNode({
    required this.label,
    required this.icon,
    required this.color,
    required this.state,
    required this.alignment,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final _NodeState state;
  final Alignment alignment;
  final VoidCallback onTap;

  @override
  State<_AyahNode> createState() => _AyahNodeState();
}

class _AyahNodeState extends State<_AyahNode>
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
  void didUpdateWidget(covariant _AyahNode old) {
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
      _ => widget.color,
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
              width: 68,
              height: 68,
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
                    blurRadius: widget.state == _NodeState.current ? 18 : 8,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Icon(
                switch (widget.state) {
                  _NodeState.locked => Icons.lock_rounded,
                  _NodeState.done => Icons.check_rounded,
                  _NodeState.current => widget.icon,
                },
                color: Colors.white,
                size: 30,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.label,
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
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: SizedBox(
        height: 96,
        child: Align(alignment: widget.alignment, child: node),
      ),
    );
  }
}

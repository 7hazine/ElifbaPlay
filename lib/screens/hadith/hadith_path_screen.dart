import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/hadith_controller.dart';
import '../../core/theme/game_palette.dart';
import '../../data/hadith_database.dart';
import 'hadith_lesson_screen.dart';

/// Hadis yolu — bitimsiz Duolingo tarzı dikey ders yolu.
class HadithPathScreen extends ConsumerWidget {
  const HadithPathScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(hadithProvider);
    final nodes = HadithDatabase.visibleNodes(progress.unlockedIndex);
    final catalogSize = HadithDatabase.catalog.length;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE0F7F4), Color(0xFFFDF6EC)],
        ),
      ),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: nodes.length + 2,
        itemBuilder: (context, i) {
          if (i == 0) {
            return _Header(
              completed: progress.completedCount,
              catalogSize: catalogSize,
              unlocked: progress.unlockedIndex,
            );
          }
          if (i == nodes.length + 1) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Column(
                children: [
                  Text(
                    '∞ Devam ediyor…',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      color: Color(0xFF16A085),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Yeni hadisler ve tekrarlar seni bekliyor',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      color: Colors.black45,
                    ),
                  ),
                ],
              ),
            );
          }
          final node = nodes[i - 1];
          final idx = node.index;
          return Align(
            alignment: switch (idx % 4) {
              0 => const Alignment(-0.5, 0),
              1 => const Alignment(0.35, 0),
              2 => const Alignment(0.65, 0),
              _ => const Alignment(-0.25, 0),
            },
            child: _HadithNode(
              index: idx,
              emoji: node.emoji,
              title: node.title,
              isReview: node.isReview,
              unlocked: progress.isUnlocked(idx),
              completed: progress.isCompleted(idx),
              stars: progress.starsOf(idx),
              onTap: () {
                if (!progress.isUnlocked(idx)) return;
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => HadithLessonScreen(lessonIndex: idx),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.completed,
    required this.catalogSize,
    required this.unlocked,
  });

  final int completed;
  final int catalogSize;
  final int unlocked;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF16A085).withOpacity(0.25),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/hadith_banner.png',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Colors.black.withOpacity(0.45),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hadis Bahçesi',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 26,
                    shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Peygamberimizin sözlerini tamamla, ezberle!\n'
                  '$completed / ∞ tamamlandı · $catalogSize temel hadis · yol devam ediyor',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.95),
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    height: 1.4,
                    shadows: const [
                      Shadow(color: Colors.black54, blurRadius: 6)
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HadithNode extends StatelessWidget {
  const _HadithNode({
    required this.index,
    required this.emoji,
    required this.title,
    required this.isReview,
    required this.unlocked,
    required this.completed,
    required this.stars,
    required this.onTap,
  });

  final int index;
  final String emoji;
  final String title;
  final bool isReview;
  final bool unlocked;
  final bool completed;
  final int stars;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = completed
        ? const Color(0xFF2ECB70)
        : unlocked
            ? (isReview ? const Color(0xFF5B8CFF) : const Color(0xFF16A085))
            : Colors.black26;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: unlocked ? Colors.white : const Color(0xFFEDEDED),
                  border: Border.all(color: color, width: 4),
                  boxShadow: unlocked
                      ? [
                          BoxShadow(
                            color: color.withOpacity(0.35),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: unlocked
                    ? Text(emoji, style: const TextStyle(fontSize: 34))
                    : const Icon(Icons.lock_rounded,
                        color: Colors.black26, size: 30),
              ),
            ),
          ),
          const SizedBox(height: 6),
          if (completed)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                3,
                (i) => Icon(
                  Icons.star_rounded,
                  size: 18,
                  color: i < stars
                      ? GamePalette.accentGold
                      : Colors.black.withOpacity(0.15),
                ),
              ),
            )
          else
            Text(
              isReview
                  ? '$title · ${index + 1}'
                  : 'Hadis ${index + 1} · $title',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12,
                color: unlocked ? const Color(0xFF1B4F4A) : Colors.black38,
              ),
            ),
        ],
      ),
    );
  }
}

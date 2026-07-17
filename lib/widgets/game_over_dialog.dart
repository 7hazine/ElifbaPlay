import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/energy_controller.dart';
import '../controllers/hadith_controller.dart';
import '../controllers/learn_controller.dart';
import '../core/theme/game_palette.dart';
import '../data/lesson_generator.dart';
import '../screens/hadith/hadith_lesson_screen.dart';
import '../screens/learn/lesson_screen.dart';

/// Oyun bitti sonucu.
enum GameOverAction { retry, exit }

/// Oyun sonu diyaloğu — reklam yerine ders yaparak devam sistemi.
///
/// Kaybedince 1 can gider; can/enerji yoksa "Ders Yap" ile +1 can ve
/// +10 dk oyun süresi kazanılır.
Future<GameOverAction> showGameOverDialog(
  BuildContext context,
  WidgetRef ref, {
  required int score,
  String title = 'Oyun Bitti!',
}) async {
  ref.read(energyProvider.notifier).loseHeart();

  final result = await showDialog<GameOverAction>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _GameOverDialog(score: score, title: title),
  );
  return result ?? GameOverAction.exit;
}

/// Enerji/can bittiğinde oyun açılmadan gösterilen kapı diyaloğu.
Future<void> showEnergyEmptyDialog(BuildContext context, WidgetRef ref) {
  return showDialog<void>(
    context: context,
    builder: (_) => const _EnergyEmptyDialog(),
  );
}

class _EnergyEmptyDialog extends ConsumerWidget {
  const _EnergyEmptyDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final energy = ref.watch(energyProvider);
    final noTime = !energy.hasTime;

    return Dialog(
      backgroundColor: GamePalette.panel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              noTime ? '⏰' : '💔',
              style: const TextStyle(fontSize: 44),
            ),
            const SizedBox(height: 8),
            Text(
              noTime ? 'Bugünlük oyun süren doldu!' : 'Canların bitti!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: GamePalette.text,
                fontWeight: FontWeight.w900,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Ders yaparsan +1 ❤ can ve +10 dk oyun süresi kazanırsın.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: GamePalette.textDim,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () async {
                  final learn = ref.read(learnProvider);
                  final hadith = ref.read(hadithProvider);
                  final lessons = LessonGenerator.lessons;
                  final nav = Navigator.of(context);
                  nav.pop();
                  if (learn.unlockedIndex < lessons.length) {
                    await nav.push(
                      MaterialPageRoute(
                        builder: (_) =>
                            LessonScreen(lesson: lessons[learn.unlockedIndex]),
                      ),
                    );
                  } else {
                    await nav.push(
                      MaterialPageRoute(
                        builder: (_) => HadithLessonScreen(
                            lessonIndex: hadith.unlockedIndex),
                      ),
                    );
                  }
                },
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2ECB70),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.school_rounded),
                label: const Text(
                  'Ders Yap → Enerji Kazan',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Vazgeç',
                style: TextStyle(
                  color: GamePalette.textDim,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GameOverDialog extends ConsumerWidget {
  const _GameOverDialog({required this.score, required this.title});

  final int score;
  final String title;

  Future<void> _doLesson(BuildContext context, WidgetRef ref) async {
    // Önce elifba dersi; hepsi bittiyse hadis dersi öner.
    final learn = ref.read(learnProvider);
    final hadith = ref.read(hadithProvider);
    final lessons = LessonGenerator.lessons;

    if (learn.unlockedIndex < lessons.length) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => LessonScreen(lesson: lessons[learn.unlockedIndex]),
        ),
      );
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              HadithLessonScreen(lessonIndex: hadith.unlockedIndex),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final energy = ref.watch(energyProvider);

    return Dialog(
      backgroundColor: GamePalette.panel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: GamePalette.text,
                fontWeight: FontWeight.w900,
                fontSize: 24,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Skor: $score',
              style: const TextStyle(
                color: GamePalette.accentCyan,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 12),
            // Kalan canlar
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                EnergyState.maxHearts,
                (i) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Icon(
                    i < energy.hearts
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: GamePalette.accentPink,
                    size: 26,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              energy.canPlay
                  ? 'Kalan süre: ${energy.remainingMinutes} dk'
                  : energy.hasHearts
                      ? 'Bugünlük oyun süren doldu!'
                      : 'Canların bitti!',
              style: const TextStyle(
                color: GamePalette.textDim,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 18),
            // Ders yap → can + süre kazan
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _doLesson(context, ref),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2ECB70),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.school_rounded),
                label: const Text(
                  'Ders Yap → +1 ❤ ve +10 dk',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: energy.canPlay
                        ? () =>
                            Navigator.pop(context, GameOverAction.retry)
                        : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: GamePalette.accentCyan,
                      side: BorderSide(
                        color: energy.canPlay
                            ? GamePalette.accentCyan
                            : GamePalette.textDim,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Tekrar Oyna',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        Navigator.pop(context, GameOverAction.exit),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: GamePalette.textDim,
                      side: const BorderSide(color: GamePalette.gridLine),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Çıkış',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

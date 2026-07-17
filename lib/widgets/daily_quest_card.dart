import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/daily_quest_controller.dart';
import '../screens/hadith/hadith_path_screen.dart';
import '../screens/surah/surah_memorize_screen.dart';
import '../screens/din/namaz_hub_screen.dart';

/// Günlük 3 görev kartı — Oyunlar hub / Profil üstünde.
class DailyQuestCard extends ConsumerWidget {
  const DailyQuestCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ref.watch(dailyQuestProvider);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF5B8CFF), Color(0xFF7E57C2)],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5B8CFF).withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🎯', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Günlük görevler',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ),
              Text(
                '${q.completedCount}/3',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _QuestRow(
            done: q.hadithDone,
            label: '1 hadis dersi',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const HadithPathScreen()),
            ),
          ),
          _QuestRow(
            done: q.gameDone,
            label: '1 oyun oturumu',
            onTap: null,
          ),
          _QuestRow(
            done: q.faithDone,
            label: 'Namaz adımı veya sure ezber',
            onTap: () {
              showModalBottomSheet<void>(
                context: context,
                shape: const RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(20)),
                ),
                builder: (ctx) => SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        leading: const Icon(Icons.mosque_rounded),
                        title: const Text('Namaz öğren'),
                        onTap: () {
                          Navigator.pop(ctx);
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const NamazHubScreen(),
                            ),
                          );
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.auto_stories_rounded),
                        title: const Text('Sure ezber'),
                        onTap: () {
                          Navigator.pop(ctx);
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const SurahMemorizePickerScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          if (q.allDone) ...[
            const SizedBox(height: 8),
            Text(
              q.rewardClaimed
                  ? 'Bugün tamam! Bonus XP ve can verildi 🌟'
                  : 'Hepsi bitti — ödül yolda!',
              style: TextStyle(
                color: Colors.white.withOpacity(0.95),
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuestRow extends StatelessWidget {
  const _QuestRow({
    required this.done,
    required this.label,
    required this.onTap,
  });

  final bool done;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: done ? null : onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(
              done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
              color: done ? const Color(0xFFB2FF59) : Colors.white70,
              size: 22,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: Colors.white.withOpacity(done ? 0.7 : 1),
                  fontWeight: FontWeight.w700,
                  decoration: done ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
            if (!done && onTap != null)
              Icon(
                Icons.chevron_right_rounded,
                color: Colors.white.withOpacity(0.7),
              ),
          ],
        ),
      ),
    );
  }
}

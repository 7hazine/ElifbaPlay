import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../controllers/score_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/letter_database.dart';
import '../../../models/letter.dart';
import '../../../services/audio_service.dart';

/// Yıldız Yolu — sıradaki harfe dokunarak yolu aydınlat (ilerleme hikâyesi).
class StarPathScreen extends ConsumerStatefulWidget {
  const StarPathScreen({super.key});

  @override
  ConsumerState<StarPathScreen> createState() => _StarPathScreenState();
}

class _StarPathScreenState extends ConsumerState<StarPathScreen> {
  late final List<Letter> _path;
  int _step = 0;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    // Elif → Be → Te… ilk 8 harf yolu
    _path = LetterDatabase.all.take(8).toList();
  }

  Future<void> _tap(int index) async {
    if (_done) return;
    final audio = ref.read(audioServiceProvider);
    if (index != _step) {
      await audio.playSoftTap();
      return;
    }

    await audio.playLetterWithDuck(_path[index].audioPath);
    setState(() => _step++);
    ref.read(scoreProvider.notifier).addInstantPoints(25, stars: 1);

    if (_step >= _path.length) {
      setState(() => _done = true);
      await audio.playReward();
      await audio.playSurahSnippet();
      ref.read(scoreProvider.notifier).addInstantPoints(100, stars: 3);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: const Text('Yıldız Yolu'),
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text(
                _done
                    ? 'Yol tamamlandı! ✨ Kısa ödül dinletisi…'
                    : 'Sıradaki yıldız harfine dokun',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: _step / _path.length,
                minHeight: 10,
                borderRadius: BorderRadius.circular(8),
                backgroundColor: AppColors.softSky,
                color: AppColors.star,
              ),
              const SizedBox(height: 20),
              Expanded(
                child: ListView.separated(
                  itemCount: _path.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final letter = _path[i];
                    final unlocked = i <= _step;
                    final current = i == _step && !_done;
                    final done = i < _step || _done;

                    return GestureDetector(
                      onTap: unlocked ? () => _tap(i) : null,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 280),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: done
                              ? AppColors.successSoft
                              : current
                                  ? AppColors.star.withOpacity(0.45)
                                  : AppColors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: current
                                ? const Color(0xFFE8A317)
                                : done
                                    ? AppColors.success
                                    : AppColors.cardShadow,
                            width: current ? 3 : 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(
                              done
                                  ? '⭐'
                                  : current
                                      ? '🌟'
                                      : '⚪',
                              style: const TextStyle(fontSize: 24),
                            ),
                            const SizedBox(width: 14),
                            Text(
                              letter.arabic,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                                color: unlocked
                                    ? AppColors.textDark
                                    : AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              letter.latin,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: unlocked
                                    ? AppColors.textDark
                                    : AppColors.textMuted,
                              ),
                            ),
                            const Spacer(),
                            if (current)
                              const Icon(Icons.touch_app_rounded,
                                  color: Color(0xFFE8A317)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (_done)
                FilledButton.icon(
                  onPressed: () {
                    setState(() {
                      _step = 0;
                      _done = false;
                    });
                  },
                  icon: const Icon(Icons.replay_rounded),
                  label: const Text('Yolu yeniden gez'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

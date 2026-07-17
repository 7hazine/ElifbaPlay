import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../controllers/score_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/letter_database.dart';
import '../../../models/letter.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/kid_button.dart';

/// Balon Bahçesi — duyulan harfin balonuna dokun (patlama yok, nazik sönme).
class BalloonPopScreen extends ConsumerStatefulWidget {
  const BalloonPopScreen({super.key});

  @override
  ConsumerState<BalloonPopScreen> createState() => _BalloonPopScreenState();
}

class _BalloonPopScreenState extends ConsumerState<BalloonPopScreen> {
  final _rng = Random();
  late Letter _target;
  late List<Letter> _choices;
  String? _message;

  @override
  void initState() {
    super.initState();
    _next();
  }

  void _next() {
    final pool = List<Letter>.from(LetterDatabase.all)..shuffle(_rng);
    _choices = pool.take(4).toList();
    _target = _choices[_rng.nextInt(_choices.length)];
    _message = null;
  }

  Future<void> _playTarget() async {
    await ref.read(audioServiceProvider).playLetterWithDuck(_target.audioPath);
  }

  Future<void> _pick(Letter letter) async {
    final audio = ref.read(audioServiceProvider);
    if (letter.id == _target.id) {
      setState(() => _message = 'Doğru balon! 🌈');
      await audio.playSuccess();
      ref.read(scoreProvider.notifier).addInstantPoints(30, stars: 1);
      await Future.delayed(const Duration(milliseconds: 900));
      if (mounted) setState(_next);
    } else {
      setState(() => _message = 'Başka balonu dene — acele yok');
      await audio.playSoftTap();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.mint,
      appBar: AppBar(
        title: const Text('Balon Bahçesi'),
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Text(
                'Sesi dinle, doğru harf balonuna dokun',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              const SizedBox(height: 16),
              KidButton(
                label: 'Sesi Çal',
                icon: Icons.hearing_rounded,
                color: AppColors.incePrimary,
                onPressed: _playTarget,
              ),
              if (_message != null) ...[
                const SizedBox(height: 12),
                Text(
                  _message!,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
              const SizedBox(height: 24),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                  ),
                  itemCount: _choices.length,
                  itemBuilder: (context, i) {
                    final letter = _choices[i];
                    final colors = [
                      AppColors.inceSoft,
                      AppColors.kalinSoft,
                      AppColors.dinamikSoft,
                      AppColors.peach,
                    ];
                    return GestureDetector(
                      onTap: () => _pick(letter),
                      child: Container(
                        decoration: BoxDecoration(
                          color: colors[i % colors.length],
                          shape: BoxShape.circle,
                          boxShadow: const [
                            BoxShadow(
                              color: AppColors.cardShadow,
                              blurRadius: 10,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('🎈', style: TextStyle(fontSize: 28)),
                            Text(
                              letter.arabic,
                              textDirection: TextDirection.rtl,
                              style: const TextStyle(
                                fontSize: 42,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

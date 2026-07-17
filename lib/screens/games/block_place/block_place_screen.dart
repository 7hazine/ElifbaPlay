import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../controllers/score_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/letter_database.dart';
import '../../../models/letter.dart';
import '../../../models/vowel.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/soft_card.dart';

@immutable
class LetterBlock {
  const LetterBlock({
    required this.letter,
    required this.vowel,
  });

  final Letter letter;
  final Vowel vowel;

  String get glyph => letter.withVowelGlyph(vowel);
  String get key => '${letter.id}_${vowel.type.name}';
}

/// Tetris tarzı ama stresten uzak: doğru bloğu kalıba yerleştir → satır parlar.
class BlockPlaceScreen extends ConsumerStatefulWidget {
  const BlockPlaceScreen({super.key});

  @override
  ConsumerState<BlockPlaceScreen> createState() => _BlockPlaceScreenState();
}

class _BlockPlaceScreenState extends ConsumerState<BlockPlaceScreen> {
  final _rng = Random();
  late LetterBlock _target;
  late List<LetterBlock> _options;
  bool _cleared = false;
  late final ConfettiController _confetti;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 2));
    _nextRound();
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  void _nextRound() {
    final letter =
        LetterDatabase.all[_rng.nextInt(LetterDatabase.all.length)];
    final vowel =
        VowelCatalog.basketVowels[_rng.nextInt(VowelCatalog.basketVowels.length)];
    _target = LetterBlock(letter: letter, vowel: vowel);

    final distractors = <LetterBlock>{};
    while (distractors.length < 2) {
      final l = LetterDatabase.all[_rng.nextInt(LetterDatabase.all.length)];
      final v = VowelCatalog
          .basketVowels[_rng.nextInt(VowelCatalog.basketVowels.length)];
      final b = LetterBlock(letter: l, vowel: v);
      if (b.key != _target.key) distractors.add(b);
    }

    _options = [_target, ...distractors]..shuffle(_rng);
    _cleared = false;
  }

  Future<void> _onDrop(LetterBlock block) async {
    final audio = ref.read(audioServiceProvider);
    if (block.key != _target.key) {
      await audio.playSoftTap();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bu blok değil — nazikçe başka birini dene 💛'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(milliseconds: 1400),
        ),
      );
      return;
    }

    setState(() => _cleared = true);
    _confetti.play();
    await audio.playReward();
    await audio.playSurahSnippet();
    ref.read(scoreProvider.notifier).addInstantPoints(80, stars: 2);

    await Future.delayed(const Duration(milliseconds: 1800));
    if (!mounted) return;
    setState(_nextRound);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softSky,
      appBar: AppBar(
        title: const Text('Blok Bahçesi'),
        backgroundColor: Colors.transparent,
      ),
      body: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  SoftCard(
                    color: AppColors.white,
                    child: Column(
                      children: [
                        const Text(
                          'Bu kalıba doğru bloğu yerleştir',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 16),
                        DragTarget<LetterBlock>(
                          onWillAcceptWithDetails: (_) => true,
                          onAcceptWithDetails: (d) => _onDrop(d.data),
                          builder: (context, candidate, _) {
                            final hot = candidate.isNotEmpty;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              width: double.infinity,
                              height: 100,
                              decoration: BoxDecoration(
                                color: _cleared
                                    ? AppColors.successSoft
                                    : hot
                                        ? AppColors.inceSoft
                                        : AppColors.cream,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: _cleared
                                      ? AppColors.success
                                      : AppColors.incePrimary,
                                  width: 3,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                _cleared ? _target.glyph : '⬚  ${_target.glyph}?',
                                textDirection: TextDirection.rtl,
                                style: TextStyle(
                                  fontSize: _cleared ? 48 : 32,
                                  fontWeight: FontWeight.w700,
                                  color: _cleared
                                      ? AppColors.success
                                      : AppColors.textMuted,
                                ),
                              ),
                            );
                          },
                        ),
                        if (_cleared) ...[
                          const SizedBox(height: 12),
                          const Text(
                            'Satır parladı! Kısa bir ödül dinletisi…',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Bloklar',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.center,
                    children: _options.map((b) {
                      return Draggable<LetterBlock>(
                        data: b,
                        feedback: Material(
                          color: Colors.transparent,
                          child: _BlockChip(block: b, elevated: true),
                        ),
                        childWhenDragging: Opacity(
                          opacity: 0.3,
                          child: _BlockChip(block: b),
                        ),
                        child: _BlockChip(block: b),
                      );
                    }).toList(),
                  ),
                  const Spacer(),
                  const Text(
                    'Yanlış blokta ceza yok — tekrar dene!',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confetti,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [
                AppColors.incePrimary,
                AppColors.kalinPrimary,
                AppColors.success,
                AppColors.star,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BlockChip extends StatelessWidget {
  const _BlockChip({required this.block, this.elevated = false});

  final LetterBlock block;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88,
      height: 88,
      decoration: BoxDecoration(
        color: block.vowel.color.withOpacity(0.25),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: block.vowel.color, width: 2.5),
        boxShadow: elevated
            ? const [
                BoxShadow(
                  color: AppColors.cardShadow,
                  blurRadius: 12,
                  offset: Offset(0, 6),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        block.glyph,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontSize: 36,
          fontWeight: FontWeight.w700,
          color: block.vowel.color,
        ),
      ),
    );
  }
}

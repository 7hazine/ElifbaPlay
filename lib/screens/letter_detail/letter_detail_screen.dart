import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/letter_controller.dart';
import '../../controllers/score_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/arabic_text.dart';
import '../../models/letter_category.dart';
import '../../models/vowel.dart';
import '../../widgets/kid_button.dart';
import '../../widgets/soft_card.dart';

class LetterDetailScreen extends ConsumerWidget {
  const LetterDetailScreen({super.key, required this.letterId});

  final String letterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(letterControllerProvider(letterId));
    final controller = ref.read(letterControllerProvider(letterId).notifier);

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: Text(view.letter.latin),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
              decoration: BoxDecoration(
                color: view.displayColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(
                  color: view.displayColor.withOpacity(0.5),
                  width: 3,
                ),
              ),
              child: Column(
                children: [
                  Text(
                    view.combinedGlyph,
                    textDirection: TextDirection.rtl,
                    style: arabicLetterStyle(
                      fontSize: 96,
                      color: view.displayColor,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    view.phoneticLabel,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                  if (view.letter.isDynamicRa) ...[
                    const SizedBox(height: 8),
                    _RaBadge(category: view.displayCategory),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Hareke seç',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: VowelCatalog.all.map((vowel) {
                      final selected = view.activeVowel?.type == vowel.type;
                      return ChoiceChip(
                        selected: selected,
                        label: Text('${vowel.nameTr} ${vowel.diacritic}'),
                        selectedColor: vowel.color.withOpacity(0.45),
                        onSelected: (_) async {
                          await controller.applyVowel(vowel);
                          ref
                              .read(scoreProvider.notifier)
                              .markLetterHeard(letterId);
                          ref
                              .read(scoreProvider.notifier)
                              .addInstantPoints(10, stars: 1);
                        },
                      );
                    }).toList(),
                  ),
                  if (view.activeVowel != null) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: controller.clearVowel,
                      child: const Text('Harekeyi temizle'),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            KidButton(
              label: 'Dinle',
              icon: Icons.volume_up_rounded,
              color: view.displayColor,
              expanded: true,
              onPressed: () async {
                await controller.playCurrent();
                ref.read(scoreProvider.notifier).markLetterHeard(letterId);
              },
            ),
            if (view.letter.isDynamicRa) ...[
              const SizedBox(height: 16),
              SoftCard(
                color: AppColors.lavender,
                child: Text(
                  'İpucu: Ra + Esre → ince (mavi). '
                  'Ra + Üstün veya Ötre → kalın (turuncu).',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark.withOpacity(0.85),
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RaBadge extends StatelessWidget {
  const _RaBadge({required this.category});

  final LetterCategory category;

  @override
  Widget build(BuildContext context) {
    final label = switch (category) {
      LetterCategory.ince => '🌊 İnce ses',
      LetterCategory.kalin => '☀️ Kalın ses',
      LetterCategory.dinamik => '✨ Dinamik',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.white.withOpacity(0.7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
    );
  }
}

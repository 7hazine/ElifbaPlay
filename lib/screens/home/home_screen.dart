import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/letter_database.dart';
import '../../models/letter.dart';
import '../../models/letter_category.dart';
import '../../services/audio_service.dart';
import '../../widgets/letter_card.dart';
import '../../widgets/mascot.dart';
import '../letter_detail/letter_detail_screen.dart';

/// Ana ekran — 28 harf aynı anda değil; kategori sekmeleri.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: Row(
            children: [
              const Mascot(size: 76),
              const SizedBox(width: 14),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.cardShadow,
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Text(
                    'Merhaba! Ben Hüdhüd 🦉\nBugün hangi harfleri keşfedelim?',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: AppColors.textDark,
                          fontWeight: FontWeight.w800,
                          height: 1.35,
                        ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.cardShadow,
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: TabBar(
              controller: _tabs,
              labelColor: AppColors.textDark,
              unselectedLabelColor: AppColors.textMuted,
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              indicator: BoxDecoration(
                color: AppColors.softSky,
                borderRadius: BorderRadius.circular(18),
              ),
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
              tabs: [
                Tab(text: '${LetterCategory.ince.emoji} İnce'),
                Tab(text: '${LetterCategory.kalin.emoji} Kalın'),
                Tab(text: '${LetterCategory.dinamik.emoji} Özel'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: const [
              _LetterGrid(category: LetterCategory.ince),
              _LetterGrid(category: LetterCategory.kalin),
              _LetterGrid(category: LetterCategory.dinamik),
            ],
          ),
        ),
      ],
    );
  }
}

class _LetterGrid extends ConsumerWidget {
  const _LetterGrid({required this.category});

  final LetterCategory category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final letters = LetterDatabase.byCategory(category);

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: _CategoryBanner(category: category, count: letters.length),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          sliver: LetterGridSliver(
            letters: letters,
            onLetterTap: (letter) async {
              await ref.read(audioServiceProvider).playSoftTap();
              if (!context.mounted) return;
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => LetterDetailScreen(letterId: letter.id),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class LetterGridSliver extends StatelessWidget {
  const LetterGridSliver({
    super.key,
    required this.letters,
    required this.onLetterTap,
  });

  final List<Letter> letters;
  final void Function(Letter letter) onLetterTap;

  @override
  Widget build(BuildContext context) {
    return SliverGrid(
      // Geniş ekranlarda kartların devasa büyümesini önler.
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 150,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.92,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final letter = letters[index];
          return LetterCard(
            letter: letter,
            onTap: () => onLetterTap(letter),
          );
        },
        childCount: letters.length,
      ),
    );
  }
}

class _CategoryBanner extends StatelessWidget {
  const _CategoryBanner({required this.category, required this.count});

  final LetterCategory category;
  final int count;

  Color get _bg {
    switch (category) {
      case LetterCategory.ince:
        return AppColors.softSky;
      case LetterCategory.kalin:
        return AppColors.peach;
      case LetterCategory.dinamik:
        return AppColors.lavender;
    }
  }

  String get _hint {
    switch (category) {
      case LetterCategory.ince:
        return 'Yumuşak ve ferah sesler — mavi dünya';
      case LetterCategory.kalin:
        return 'Sıcak ve dolgun sesler — turuncu dünya';
      case LetterCategory.dinamik:
        return 'Ra harekeye göre incelir veya kalınlaşır!';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Text(category.emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${category.labelTr} ($count)',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _hint,
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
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

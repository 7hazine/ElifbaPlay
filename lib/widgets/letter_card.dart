import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/arabic_text.dart';
import '../models/letter.dart';
import 'soft_card.dart';

class LetterCard extends StatelessWidget {
  const LetterCard({
    super.key,
    required this.letter,
    required this.onTap,
    this.overrideColor,
  });

  final Letter letter;
  final VoidCallback onTap;
  final Color? overrideColor;

  @override
  Widget build(BuildContext context) {
    final color = overrideColor ?? letter.defaultColor;

    return SoftCard(
      onTap: onTap,
      color: color.withOpacity(0.18),
      borderColor: color.withOpacity(0.45),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            letter.arabic,
            textDirection: TextDirection.rtl,
            style: arabicLetterStyle(fontSize: 36, color: color),
          ),
          const SizedBox(height: 6),
          Text(
            letter.latin,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark.withOpacity(0.75),
            ),
          ),
        ],
      ),
    );
  }
}

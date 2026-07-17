import 'package:flutter/material.dart';

import '../core/theme/game_palette.dart';

/// Block Blast tarzı üst skor şeridi: SCORE / BEST / COMBO.
class ScoreHud extends StatelessWidget {
  const ScoreHud({
    super.key,
    required this.score,
    this.best = 0,
    this.combo = 0,
    this.level,
    this.title,
    this.onBack,
  });

  final int score;
  final int best;
  final int combo;
  final int? level;
  final String? title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            if (onBack != null)
              IconButton(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: GamePalette.text, size: 20),
              ),
            if (title != null)
              Expanded(
                child: Text(
                  title!,
                  style: const TextStyle(
                    color: GamePalette.text,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    letterSpacing: 0.3,
                  ),
                ),
              )
            else
              const Spacer(),
            if (level != null)
              _Chip(
                label: 'LV $level',
                color: GamePalette.accentPurple,
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'SCORE',
                value: _format(score),
                highlight: GamePalette.accentCyan,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatCard(
                label: 'BEST',
                value: _format(best),
                highlight: GamePalette.accentGold,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatCard(
                label: 'COMBO',
                value: combo > 1 ? 'x$combo' : '—',
                highlight: combo > 1
                    ? GamePalette.accentPink
                    : GamePalette.textDim,
                pulse: combo > 1,
              ),
            ),
          ],
        ),
      ],
    );
  }

  static String _format(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.highlight,
    this.pulse = false,
  });

  final String label;
  final String value;
  final Color highlight;
  final bool pulse;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: GamePalette.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: pulse ? highlight : GamePalette.gridLine,
          width: pulse ? 2 : 1,
        ),
        boxShadow: pulse
            ? [
                BoxShadow(
                  color: highlight.withOpacity(0.35),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              color: highlight.withOpacity(0.9),
              fontWeight: FontWeight.w800,
              fontSize: 11,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: GamePalette.text,
              fontWeight: FontWeight.w900,
              fontSize: 20,
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.6)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w900,
          fontSize: 12,
        ),
      ),
    );
  }
}

/// Oyun ekranı arka planı.
class GameScaffold extends StatelessWidget {
  const GameScaffold({
    super.key,
    required this.child,
    this.bottom,
  });

  final Widget child;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [GamePalette.bgTop, GamePalette.bgBottom],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(child: child),
              if (bottom != null) bottom!,
            ],
          ),
        ),
      ),
    );
  }
}

/// Büyük skor pop (Clear! +100).
class ScorePopup extends StatelessWidget {
  const ScorePopup({super.key, required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: color,
        fontWeight: FontWeight.w900,
        fontSize: 28,
        shadows: [
          Shadow(color: color.withOpacity(0.6), blurRadius: 16),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

/// Block Blast tarzı oyun paleti — canlı, yüksek kontrast, profesyonel.
abstract final class GamePalette {
  static const bgTop = Color(0xFF1B2140);
  static const bgBottom = Color(0xFF0E1328);
  static const panel = Color(0xFF252B4A);
  static const panelSoft = Color(0xFF2F3658);
  static const gridEmpty = Color(0xFF1A1F38);
  static const gridLine = Color(0xFF343B63);

  static const accentCyan = Color(0xFF4DE1FF);
  static const accentPink = Color(0xFFFF6B9D);
  static const accentOrange = Color(0xFFFF9F43);
  static const accentLime = Color(0xFF7CFF6B);
  static const accentPurple = Color(0xFFB388FF);
  static const accentGold = Color(0xFFFFD54F);
  static const accentBlue = Color(0xFF5B8CFF);

  static const text = Color(0xFFF4F6FF);
  static const textDim = Color(0xFF9AA3C7);

  static const blockColors = [
    accentCyan,
    accentPink,
    accentOrange,
    accentLime,
    accentPurple,
    accentBlue,
    accentGold,
  ];

  static List<Color> gradientBg = const [bgTop, bgBottom];
}

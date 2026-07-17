import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Arapça glifler için Noto Naskh Arabic.
TextStyle arabicLetterStyle({
  double fontSize = 36,
  FontWeight fontWeight = FontWeight.w700,
  Color? color,
  double height = 1.1,
}) {
  return GoogleFonts.notoNaskhArabic(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    height: height,
  );
}

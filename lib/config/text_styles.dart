import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTextStyles {
  static TextStyle _base({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w400,
    double letterSpacing = 0,
  }) {
    return GoogleFonts.scopeOne(
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle get displayLarge =>
      _base(fontSize: 57, letterSpacing: -0.25);

  static TextStyle get displayMedium => _base(fontSize: 45);

  static TextStyle get displaySmall => _base(fontSize: 36);

  static TextStyle get headlineLarge => _base(fontSize: 32);

  static TextStyle get headlineMedium => _base(fontSize: 28);

  static TextStyle get headlineSmall => _base(fontSize: 24);

  static TextStyle get titleLarge => _base(fontSize: 22);

  static TextStyle get titleMedium =>
      _base(fontSize: 16, fontWeight: FontWeight.w500, letterSpacing: 0.15);

  static TextStyle get titleSmall =>
      _base(fontSize: 14, fontWeight: FontWeight.w500, letterSpacing: 0.1);

  static TextStyle get labelLarge =>
      _base(fontSize: 14, fontWeight: FontWeight.w500, letterSpacing: 0.1);

  static TextStyle get labelMedium =>
      _base(fontSize: 12, fontWeight: FontWeight.w500, letterSpacing: 0.5);

  static TextStyle get labelSmall =>
      _base(fontSize: 11, fontWeight: FontWeight.w500, letterSpacing: 0.5);

  static TextStyle get bodyLarge =>
      _base(fontSize: 16, letterSpacing: 0.5);

  static TextStyle get bodyMedium =>
      _base(fontSize: 14, letterSpacing: 0.25);

  static TextStyle get bodySmall =>
      _base(fontSize: 12, letterSpacing: 0.4);
}

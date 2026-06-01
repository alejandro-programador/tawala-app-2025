import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tema global con Scope One (Google Fonts).
class AppTheme {
  static const String fontFamily = 'Scope One';

  static ThemeData get light {
    final base = ThemeData(
      primarySwatch: Colors.pink,
      scaffoldBackgroundColor: Colors.grey[100],
      visualDensity: VisualDensity.adaptivePlatformDensity,
    );

    final textTheme = GoogleFonts.scopeOneTextTheme(base.textTheme);
    final primaryTextTheme =
        GoogleFonts.scopeOneTextTheme(base.primaryTextTheme);

    return base.copyWith(
      textTheme: textTheme,
      primaryTextTheme: primaryTextTheme,
      appBarTheme: base.appBarTheme.copyWith(
        titleTextStyle: GoogleFonts.scopeOne(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Colors.black,
        ),
      ),
      bottomNavigationBarTheme: base.bottomNavigationBarTheme.copyWith(
        selectedLabelStyle: GoogleFonts.scopeOne(fontSize: 12),
        unselectedLabelStyle: GoogleFonts.scopeOne(fontSize: 12),
      ),
      tabBarTheme: base.tabBarTheme.copyWith(
        labelStyle: GoogleFonts.scopeOne(fontWeight: FontWeight.w600),
        unselectedLabelStyle: GoogleFonts.scopeOne(),
      ),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: GoogleFonts.scopeOne(color: Colors.grey),
        labelStyle: GoogleFonts.scopeOne(),
      ),
      snackBarTheme: SnackBarThemeData(
        contentTextStyle: GoogleFonts.scopeOne(color: Colors.white),
      ),
      dialogTheme: DialogThemeData(
        titleTextStyle: GoogleFonts.scopeOne(
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: GoogleFonts.scopeOne(fontSize: 16),
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: GoogleFonts.scopeOne(fontSize: 16),
        subtitleTextStyle: GoogleFonts.scopeOne(
          fontSize: 14,
          color: Colors.grey,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        textStyle: GoogleFonts.scopeOne(),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          textStyle: GoogleFonts.scopeOne(fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: GoogleFonts.scopeOne(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

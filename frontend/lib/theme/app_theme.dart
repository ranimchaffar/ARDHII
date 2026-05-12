import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ArdhiColors {
  // Primary green ramp (matches presentation)
  static const primary900 = Color(0xFF173404);
  static const primary800 = Color(0xFF27500A);
  static const primary700 = Color(0xFF3B6D11);
  static const primary600 = Color(0xFF639922);
  static const primary500 = Color(0xFF7AB82E);
  static const primary400 = Color(0xFF97C459);
  static const primary200 = Color(0xFFC0DD97);
  static const primary100 = Color(0xFFDDEDBB);
  static const primary50  = Color(0xFFEAF3DE);

  // Teal accent
  static const teal600 = Color(0xFF0F6E56);
  static const teal400 = Color(0xFF1D9E75);
  static const teal50  = Color(0xFFE1F5EE);

  // Amber (warnings, confidence low)
  static const amber600 = Color(0xFF854F0B);
  static const amber400 = Color(0xFFBA7517);
  static const amber50  = Color(0xFFFAEEDA);

  // Neutrals
  static const gray900 = Color(0xFF1A1F16);
  static const gray800 = Color(0xFF2C3325);
  static const gray600 = Color(0xFF4A5240);
  static const gray400 = Color(0xFF7A8470);
  static const gray200 = Color(0xFFD1D9C8);
  static const gray100 = Color(0xFFEBEEE6);
  static const gray50  = Color(0xFFF6F8F3);
  static const gray700 = Color(0xFF3A4232);

  static const white = Color(0xFFFFFFFF);
  static const surface = Color(0xFFF8FAF5);
}

class ArdhiTheme {
  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme(
        brightness: Brightness.light,
        primary: ArdhiColors.primary600,
        onPrimary: ArdhiColors.white,
        primaryContainer: ArdhiColors.primary50,
        onPrimaryContainer: ArdhiColors.primary800,
        secondary: ArdhiColors.teal400,
        onSecondary: ArdhiColors.white,
        secondaryContainer: ArdhiColors.teal50,
        onSecondaryContainer: ArdhiColors.teal600,
        tertiary: ArdhiColors.amber400,
        onTertiary: ArdhiColors.white,
        tertiaryContainer: ArdhiColors.amber50,
        onTertiaryContainer: ArdhiColors.amber600,
        error: const Color(0xFFE24B4A),
        onError: ArdhiColors.white,
        errorContainer: const Color(0xFFFCEBEB),
        onErrorContainer: const Color(0xFFA32D2D),
        surface: ArdhiColors.white,
        onSurface: ArdhiColors.gray900,
        surfaceContainerHighest: ArdhiColors.gray100,
        outline: ArdhiColors.gray200,
        outlineVariant: ArdhiColors.gray100,
      ),
      textTheme: GoogleFonts.dmSansTextTheme().copyWith(
        displayLarge: GoogleFonts.dmSerifDisplay(
          fontSize: 32, fontWeight: FontWeight.w400, color: ArdhiColors.gray900,
        ),
        displayMedium: GoogleFonts.dmSerifDisplay(
          fontSize: 26, fontWeight: FontWeight.w400, color: ArdhiColors.gray900,
        ),
        titleLarge: GoogleFonts.dmSans(
          fontSize: 20, fontWeight: FontWeight.w600, color: ArdhiColors.gray900,
        ),
        titleMedium: GoogleFonts.dmSans(
          fontSize: 16, fontWeight: FontWeight.w500, color: ArdhiColors.gray900,
        ),
        bodyLarge: GoogleFonts.dmSans(
          fontSize: 16, fontWeight: FontWeight.w400, color: ArdhiColors.gray800,
        ),
        bodyMedium: GoogleFonts.dmSans(
          fontSize: 14, fontWeight: FontWeight.w400, color: ArdhiColors.gray600,
        ),
        labelLarge: GoogleFonts.dmSans(
          fontSize: 14, fontWeight: FontWeight.w500, color: ArdhiColors.gray900,
        ),
        labelSmall: GoogleFonts.dmSans(
          fontSize: 11, fontWeight: FontWeight.w500,
          letterSpacing: 0.8, color: ArdhiColors.gray400,
        ),
      ),
      scaffoldBackgroundColor: ArdhiColors.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: ArdhiColors.white,
        foregroundColor: ArdhiColors.gray900,
        elevation: 0,
        scrolledUnderElevation: 1,
        shadowColor: ArdhiColors.gray100,
        titleTextStyle: GoogleFonts.dmSans(
          fontSize: 18, fontWeight: FontWeight.w600, color: ArdhiColors.gray900,
        ),
      ),
      cardTheme: CardThemeData(
        color: ArdhiColors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: ArdhiColors.gray100, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ArdhiColors.primary600,
          foregroundColor: ArdhiColors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ArdhiColors.primary600,
          side: const BorderSide(color: ArdhiColors.primary400, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w500),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ArdhiColors.gray50,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: ArdhiColors.gray200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: ArdhiColors.gray200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: ArdhiColors.primary500, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        labelStyle: GoogleFonts.dmSans(fontSize: 14, color: ArdhiColors.gray400),
        hintStyle: GoogleFonts.dmSans(fontSize: 14, color: ArdhiColors.gray400),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: ArdhiColors.primary50,
        labelStyle: GoogleFonts.dmSans(
          fontSize: 12, fontWeight: FontWeight.w500, color: ArdhiColors.primary700,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        side: BorderSide.none,
      ),
      dividerTheme: const DividerThemeData(
        color: ArdhiColors.gray100,
        thickness: 1,
        space: 1,
      ),
    );
  }
}

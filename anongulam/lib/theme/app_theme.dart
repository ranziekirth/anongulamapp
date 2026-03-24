import 'package:flutter/material.dart';

class AppTheme {
  // ── Pink Color Palette ──────────────────────────────────────────
  static const Color primary       = Color(0xFFE8336D); // Medium hot pink
  static const Color primaryLight  = Color(0xFFFF6B9D);
  static const Color primaryDark   = Color(0xFFC01F55);
  static const Color primaryPale   = Color(0xFFFCF0F4);
  static const Color accentPink    = Color(0xFFFFB3CC);
  static const Color pinkGlow      = Color(0xFFFF4D8D);

  // ── Text Colors ─────────────────────────────────────────────────
  static const Color textDark      = Color(0xFF2A1520);
  static const Color textMedium    = Color(0xFF6B4455);
  static const Color textLight     = Color(0xFF9E7588);

  // ── UI Colors ───────────────────────────────────────────────────
  static const Color white         = Colors.white;
  static const Color chipBg        = Color(0xFFFFE4EF);
  static const Color divider       = Color(0xFFFFD6E4);
  static const Color starColor     = Color(0xFFFFB300);
  static const Color greenMatch    = Color(0xFF2ECC71);
  static const Color cardShadow    = Color(0x1FE8336D);

  // ── Gradients ───────────────────────────────────────────────────
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE8336D), Color(0xFFC01F55), Color(0xFF8B0D3A)],
  );

  static const LinearGradient splashGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF6B9D), Color(0xFFE8336D), Color(0xFF8B0D3A)],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE8336D), Color(0xFFFF6B9D)],
  );

  // ── Theme ───────────────────────────────────────────────────────
  static ThemeData get theme => ThemeData(
    useMaterial3: true,
    primaryColor: primary,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      secondary: primaryLight,
      surface: white,
      background: primaryPale,
    ),
    scaffoldBackgroundColor: primaryPale,

    appBarTheme: const AppBarTheme(
      backgroundColor: primary,
      foregroundColor: white,
      elevation: 0,
      centerTitle: true,
      surfaceTintColor: Colors.transparent,
      iconTheme: IconThemeData(color: white),
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: white,
        letterSpacing: 0.5,
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: white,
        elevation: 4,
        shadowColor: primary.withOpacity(0.45),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
        ),
        padding:
        const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primary,
        side: const BorderSide(color: primary, width: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
        ),
        padding:
        const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      ),
    ),

    cardTheme: CardThemeData(
      elevation: 4,
      shadowColor: cardShadow,
      shape:
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: white,
      surfaceTintColor: Colors.transparent,
    ),

    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: white,
      selectedItemColor: primary,
      unselectedItemColor: Color(0xFF9E7588),
      type: BottomNavigationBarType.fixed,
      elevation: 16,
      selectedLabelStyle:
      TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
      unselectedLabelStyle:
      TextStyle(fontWeight: FontWeight.w500, fontSize: 12),
    ),

    chipTheme: ChipThemeData(
      backgroundColor: chipBg,
      selectedColor: primary,
      disabledColor: chipBg,
      labelStyle: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: textMedium,
      ),
      secondaryLabelStyle: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: white,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      side: BorderSide.none,
      padding:
      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      showCheckmark: false,
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: divider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primary, width: 2),
      ),
    ),
  );
}
import 'package:flutter/material.dart';

class AppTheme {
  // ── Warm "Sizzling Orange" Palette ──────────────────────────────
  // Appetite-stimulating warm tones — the color language of food:
  // tomato-orange primary, cream backgrounds, golden star accents.
  static const Color primary       = Color(0xFFE64A19); // Sizzling tomato-orange
  static const Color primaryLight  = Color(0xFFFF8A50);
  static const Color primaryDark   = Color(0xFFC0390B);
  static const Color primaryPale   = Color(0xFFFFF6F0); // Warm cream background
  static const Color accentSoft    = Color(0xFFFFC9AB); // Soft peach borders
  static const Color primaryGlow   = Color(0xFFFF7A3D);

  // ── Text Colors ─────────────────────────────────────────────────
  static const Color textDark      = Color(0xFF2C1810); // Warm espresso
  static const Color textMedium    = Color(0xFF6B4A3A);
  static const Color textLight     = Color(0xFFA08373);

  // ── UI Colors ───────────────────────────────────────────────────
  static const Color white         = Colors.white;
  static const Color chipBg        = Color(0xFFFFE9DB);
  static const Color divider       = Color(0xFFFFD9C4);
  static const Color cardShadow    = Color(0x1FE64A19);

  // ── Shape ───────────────────────────────────────────────────────
  // One radius for every button in the app. Softly rounded rather than a full
  // pill — it sits closer to the 12–16 radius the cards and inputs already
  // use, so a button no longer looks like a different design language.
  static const double buttonRadius = 14;

  // ── Gradients ───────────────────────────────────────────────────
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE64A19), Color(0xFFC0390B), Color(0xFF7E2508)],
  );

  static const LinearGradient splashGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF8A50), Color(0xFFE64A19), Color(0xFF7E2508)],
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
          borderRadius: BorderRadius.circular(buttonRadius),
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
          borderRadius: BorderRadius.circular(buttonRadius),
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
      unselectedItemColor: Color(0xFFA08373),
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

    snackBarTheme: SnackBarThemeData(
      backgroundColor: textDark,
      contentTextStyle: const TextStyle(
        color: white,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    ),

    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: primary,
      foregroundColor: white,
      elevation: 6,
    ),

    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: primary,
    ),
  );
}

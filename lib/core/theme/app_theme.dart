import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Apple-inspired Monochrome & Minimalist Theme System for «МоиТренировки»
class AppTheme {
  // ─── Apple Monochrome Tokens ─────────────────────────────────────────────
  static const Color appleBlack = Color(0xFF000000);
  static const Color appleWhite = Color(0xFFFFFFFF);
  static const Color appleDarkSurface = Color(0xFF1C1C1E);
  static const Color appleDarkElevated = Color(0xFF2C2C2E);
  static const Color appleDarkBorder = Color(0xFF38383A);
  static const Color appleLightBg = Color(0xFFF2F2F7);
  static const Color appleLightSurface = Color(0xFFFFFFFF);
  static const Color appleLightBorder = Color(0xFFE5E5EA);
  static const Color appleGray = Color(0xFF8E8E93);
  static const Color appleSystemGray = Color(0xFF8E8E93);
  static const Color appleSecondaryGray = Color(0xFF636366);
  static const Color darkBackground = Color(0xFF000000);
  static const Color lightBackground = Color(0xFFF2F2F7);

  // Backward-compatible tokens mapped to Apple Monochrome palette
  static const Color voltLime = Color(0xFFFFFFFF);
  static const Color neonGreen = Color(0xFFFFFFFF);
  static const Color brandingOrange = Color(0xFFFFFFFF);
  static const Color flameOrange = Color(0xFF8E8E93);
  static const Color fireRed = Color(0xFFFF453A);
  static const Color pastelYellow = Color(0xFFF2F2F7);
  static const Color electricCyan = Color(0xFFE5E5EA);
  static const Color cyberViolet = Color(0xFFD1D1D6);
  static const Color electricYellow = Color(0xFFFFFFFF);
  static const Color neonPink = Color(0xFFFFFFFF);

  static const Color accent = appleGray;
  static const Color accentYellow = appleLightBg;
  static const Color accentGreen = appleWhite;
  static const Color accentCyan = appleLightBorder;
  static const Color accentPurple = appleDarkElevated;

  // Dark Theme Colors (Deep Apple OLED & Graphite)
  static const Color _darkBg = Color(0xFF000000);
  static const Color _darkSurface = Color(0xFF1C1C1E);
  static const Color _darkCard = Color(0xFF1C1C1E);
  static const Color darkCardElevated = Color(0xFF2C2C2E);
  static const Color _darkBorder = Color(0xFF38383A);
  static const Color _darkText = Color(0xFFFFFFFF);
  static const Color _darkTextSecondary = Color(0xFF8E8E93);

  // Light Theme Colors (Crisp Apple Clean & Snow)
  static const Color _lightBg = Color(0xFFF2F2F7);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _lightCard = Color(0xFFFFFFFF);
  static const Color lightCardElevated = Color(0xFFE5E5EA);
  static const Color _lightBorder = Color(0xFFE5E5EA);
  static const Color _lightText = Color(0xFF000000);
  static const Color _lightTextSecondary = Color(0xFF8E8E93);

  // ─── Subtle Monochrome Gradients ─────────────────────────────────────────
  static const LinearGradient brandingFireGradient = LinearGradient(
    colors: [Color(0xFF2C2C2E), Color(0xFF1C1C1E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient voltLimeGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFE5E5EA)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFE5E5EA)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient flameGradient = LinearGradient(
    colors: [Color(0xFF3A3A3C), Color(0xFF2C2C2E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient violetGradient = LinearGradient(
    colors: [Color(0xFF2C2C2E), Color(0xFF1C1C1E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkCardGradient = LinearGradient(
    colors: [Color(0xFF1C1C1E), Color(0xFF161618)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient lightCardGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFF7F7F9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ─── Apple Continuous Squircles & Radius ───────────────────────────────────
  static const double borderWidth = 0.0;
  static const double borderRadiusValue = 20.0;
  static const Radius radius = Radius.circular(borderRadiusValue);
  static const BorderRadius borderRadius = BorderRadius.all(radius);
  static const BorderRadius borderRadiusSmall = BorderRadius.all(Radius.circular(12));
  static const BorderRadius borderRadiusLarge = BorderRadius.all(Radius.circular(28));
  static const double shadowOffset = 2.0;

  // ─── Light & Transparent Glass Decoration (No Borders) ───────────────────
  static BoxDecoration glassBoxDecoration({
    required BuildContext context,
    double radius = borderRadiusValue,
    Color? customColor,
    List<BoxShadow>? shadows,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: customColor ??
          (isDark
              ? const Color(0xFF1C1C1E).withValues(alpha: 0.65)
              : Colors.white.withValues(alpha: 0.85)),
      borderRadius: BorderRadius.circular(radius),
      boxShadow: shadows ??
          [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
              blurRadius: 18,
              offset: const Offset(0, 4),
            ),
          ],
    );
  }

  // ─── Apple SF Pro Style Typography (Inter) ────────────────────────────────
  static TextTheme _textTheme(Color primary, Color secondary) {
    return TextTheme(
      displayLarge: GoogleFonts.inter(
        fontSize: 36,
        fontWeight: FontWeight.w800,
        color: primary,
        letterSpacing: -1.0,
        height: 1.15,
      ),
      displayMedium: GoogleFonts.inter(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: primary,
        letterSpacing: -0.8,
        height: 1.2,
      ),
      displaySmall: GoogleFonts.inter(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: primary,
        letterSpacing: -0.5,
      ),
      headlineLarge: GoogleFonts.inter(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: primary,
        letterSpacing: -0.4,
      ),
      headlineMedium: GoogleFonts.inter(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: primary,
        letterSpacing: -0.2,
      ),
      headlineSmall: GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      titleLarge: GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      titleMedium: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      titleSmall: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: secondary,
        letterSpacing: 0.1,
      ),
      bodyLarge: GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: primary,
        height: 1.45,
      ),
      bodyMedium: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: primary,
        height: 1.45,
      ),
      bodySmall: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: secondary,
      ),
      labelLarge: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: primary,
        letterSpacing: 0.2,
      ),
      labelMedium: GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: secondary,
        letterSpacing: 0.3,
      ),
      labelSmall: GoogleFonts.inter(
        fontSize: 10,
        fontWeight: FontWeight.w500,
        color: secondary,
        letterSpacing: 0.5,
      ),
    );
  }

  // ─── Light Theme ────────────────────────────────────────────────────────
  static ThemeData light() {
    const colorScheme = ColorScheme.light(
      primary: Color(0xFF000000),
      onPrimary: Colors.white,
      secondary: Color(0xFF2C2C2E),
      onSecondary: Colors.white,
      tertiary: Color(0xFF8E8E93),
      surface: _lightSurface,
      onSurface: _lightText,
      error: Color(0xFFFF3B30),
      onError: Colors.white,
      outline: Colors.transparent,
    );

    return ThemeData(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFFF7F8FA),
      textTheme: _textTheme(_lightText, _lightTextSecondary),
      useMaterial3: true,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: _lightText,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: _lightText,
        ),
        iconTheme: const IconThemeData(color: _lightText),
        actionsIconTheme: const IconThemeData(color: _lightText),
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: Colors.white.withValues(alpha: 0.88),
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: borderRadius,
          side: BorderSide.none,
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: borderRadius,
            side: BorderSide.none,
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: _lightText,
          backgroundColor: Colors.black.withValues(alpha: 0.05),
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: borderRadius,
            side: BorderSide.none,
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.black.withValues(alpha: 0.04),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: const OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide.none,
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide.none,
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide.none,
        ),
        hintStyle: GoogleFonts.inter(color: _lightTextSecondary, fontSize: 14),
        labelStyle: GoogleFonts.inter(color: _lightText, fontSize: 13, fontWeight: FontWeight.w500),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.black.withValues(alpha: 0.05),
        selectedColor: Colors.black,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide.none,
        ),
        labelStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      ),
      dividerTheme: DividerThemeData(
        color: Colors.black.withValues(alpha: 0.05),
        thickness: 0.8,
        space: 1,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          side: BorderSide.none,
        ),
      ),
    );
  }

  // ─── Dark Theme ──────────────────────────────────────────────────────────
  static ThemeData dark() {
    const colorScheme = ColorScheme.dark(
      primary: Color(0xFFFFFFFF),
      onPrimary: Color(0xFF000000),
      secondary: Color(0xFFE5E5EA),
      onSecondary: Color(0xFF000000),
      tertiary: Color(0xFF8E8E93),
      surface: _darkSurface,
      onSurface: _darkText,
      error: Color(0xFFFF453A),
      onError: Colors.white,
      outline: Colors.transparent,
    );

    return ThemeData(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFF0E0E11),
      textTheme: _textTheme(_darkText, _darkTextSecondary),
      useMaterial3: true,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: _darkText,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: _darkText,
        ),
        iconTheme: const IconThemeData(color: _darkText),
        actionsIconTheme: const IconThemeData(color: _darkText),
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF1C1C1E).withValues(alpha: 0.7),
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: borderRadius,
          side: BorderSide.none,
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: borderRadius,
            side: BorderSide.none,
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: _darkText,
          backgroundColor: Colors.white.withValues(alpha: 0.08),
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: borderRadius,
            side: BorderSide.none,
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.07),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: const OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide.none,
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide.none,
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide.none,
        ),
        hintStyle: GoogleFonts.inter(color: _darkTextSecondary, fontSize: 14),
        labelStyle: GoogleFonts.inter(color: _darkText, fontSize: 13, fontWeight: FontWeight.w500),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white.withValues(alpha: 0.08),
        selectedColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide.none,
        ),
        labelStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      ),
      dividerTheme: DividerThemeData(
        color: Colors.white.withValues(alpha: 0.06),
        thickness: 0.8,
        space: 1,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Color(0xFF1C1C1E),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          side: BorderSide.none,
        ),
      ),
    );
  }
}


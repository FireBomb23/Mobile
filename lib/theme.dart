import 'package:flutter/material.dart';

/// Paleta e tema visual LabCD (sem dependências externas não dadas em ADM).
class LcdColors {
  static const Color background = Color(0xFF0E1117);
  static const Color bgElevated = Color(0xFF161B22);
  static const Color panel = Color(0xFF161B22);
  static const Color surface = Color(0xFF161B22);
  static const Color surfaceAlt = Color(0xFF1F2630);
  static const Color border = Color(0xFF2D3644);
  static const Color line = Color(0xFF2D3644);
  static const Color navyBorder = Color(0xFF2D3644);
  static const Color gold = Color(0xFFB89647);
  static const Color goldLight = Color(0xFFD6B972);
  static const Color cream = Color(0xFFF3F4F6);
  static const Color ink = Color(0xFF0E1117);
  static const Color textPrimary = Color(0xFFF3F4F6);
  static const Color textMuted = Color(0xFF9CA3AF);
  static const Color muted = Color(0xFF9CA3AF);
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
}

class LcdTheme {
  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: LcdColors.gold,
      secondary: LcdColors.goldLight,
      surface: LcdColors.surface,
      error: LcdColors.danger,
      onPrimary: Color(0xFF0E1117),
      onSurface: LcdColors.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: LcdColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: LcdColors.surface,
        foregroundColor: LcdColors.textPrimary,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: LcdColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: LcdColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: LcdColors.surfaceAlt,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: LcdColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: LcdColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: LcdColors.gold, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: LcdColors.gold,
          foregroundColor: const Color(0xFF0E1117),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: LcdColors.surface,
        indicatorColor: Color(0x33B89647),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

/// الهوية البصرية والألوان لتطبيق "صوتي إشارة" مع لمسة الهوية الوطنية الجزائرية.
abstract final class AppTheme {
  static const Color navyDark = Color(0xFF0F2C59);
  static const Color tealPrimary = Color(0xFF1B6B93);
  static const Color aquaAccent = Color(0xFF4FC0D0);

  // ألوان العلم الجزائري الرسمية
  static const Color algeriaGreen = Color(0xFF006233);
  static const Color algeriaRed = Color(0xFFD21034);
  static const Color algeriaWhite = Color(0xFFFFFFFF);

  static const Color surfaceLight = Color(0xFFF3F8F5);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF0E223D);
  static const Color textSecondary = Color(0xFF4A607A);

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [navyDark, tealPrimary],
  );

  /// خلفية هادئة لمنصة الأفاتار تمزج الأزرق العميق بالأخضر الجزائري لوضوح ممتاز لليدين.
  static const LinearGradient avatarStageGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF0A3A28), Color(0xFF0D2F4C), Color(0xFF0B233D)],
  );

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: tealPrimary,
      primary: navyDark,
      secondary: algeriaGreen,
      tertiary: aquaAccent,
      surface: surfaceLight,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surfaceLight,
      appBarTheme: const AppBarTheme(
        backgroundColor: navyDark,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: cardWhite.withValues(alpha: 0.96),
        elevation: 2,
        shadowColor: algeriaGreen.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: algeriaGreen.withValues(alpha: 0.10)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: navyDark,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.bold,
          color: textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        bodyLarge: TextStyle(fontSize: 16, color: textPrimary),
        bodyMedium: TextStyle(fontSize: 14, color: textSecondary),
      ),
    );
  }
}

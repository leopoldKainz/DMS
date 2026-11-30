import 'package:material_ui/material_ui.dart';

/// Color tokens matching `DMS.Web/src/index.css`.
class AppColors {
  AppColors._();

  static const Color ablage = Color(0xFFEEF0F1);
  static const Color papier = Color(0xFFFBFBF9);
  static const Color graphit = Color(0xFF23272E);
  static const Color bleistift = Color(0xFF5F656E);
  static const Color linie = Color(0xFFDCDFE3);
  static const Color reiter = Color(0xFFE2E5E8);
  static const Color mappe = Color(0xFF2F6B55);

  static const Color typRot = Color(0xFFC8402F);
  static const Color typBlau = Color(0xFF2F5DA8);
  static const Color typGruen = Color(0xFF357A45);
  static const Color typOcker = Color(0xFFC99A2E);
  static const Color typGrau = Color(0xFF8A9099);
}

/// Material 3 theme styled after the paper-and-folder DMS web interface.
class AppTheme {
  AppTheme._();

  static ThemeData light() {
    const colorScheme = ColorScheme.light(
      primary: AppColors.mappe,
      onPrimary: Colors.white,
      secondary: AppColors.graphit,
      onSecondary: Colors.white,
      surface: AppColors.papier,
      onSurface: AppColors.graphit,
      surfaceContainerHighest: AppColors.reiter,
      error: AppColors.typRot,
      onError: Colors.white,
      outline: AppColors.linie,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.ablage,
      dividerColor: AppColors.linie,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.papier,
        foregroundColor: AppColors.graphit,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: Border(
          bottom: BorderSide(color: AppColors.linie),
        ),
        titleTextStyle: TextStyle(
          color: AppColors.graphit,
          fontSize: 19,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.papier,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: AppColors.linie),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.papier,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        hintStyle: TextStyle(color: AppColors.bleistift.withValues(alpha: 0.7)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: AppColors.linie),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: AppColors.linie),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: AppColors.mappe, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: AppColors.typRot),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: AppColors.typRot, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.mappe,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.graphit,
          side: const BorderSide(color: AppColors.linie),
          minimumSize: const Size(0, 42),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.bleistift,
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.graphit,
        contentTextStyle: TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

/// Sky-blue design palette and Material theme for MacPanel AI.
abstract final class AppColors {
  static const Color skyDeep = Color(0xFF0369A1);
  static const Color skyPrimary = Color(0xFF0284C7);
  static const Color skyBright = Color(0xFF0EA5E9);
  static const Color skyLight = Color(0xFF38BDF8);
  static const Color skySoft = Color(0xFFBAE6FD);
  static const Color skyTint = Color(0xFFE0F2FE);

  static const Color bgTop = Color(0xFFE6F4FE);
  static const Color bgMiddle = Color(0xFFF3F9FE);
  static const Color bgBottom = Color(0xFFD8EEFC);

  static const Color surface = Color(0xF5FFFFFF);
  static const Color surfaceBorder = Color(0xFFCDE5F8);

  static const Color textPrimary = Color(0xFF0C2A42);
  static const Color textSecondary = Color(0xFF4B6D88);
  static const Color textMuted = Color(0xFF7B9AB2);

  static const Color online = Color(0xFF0D9488);
  static const Color onlineBg = Color(0xFFCCFBF1);
  static const Color warning = Color(0xFFD97706);
  static const Color warningBg = Color(0xFFFEF3C7);
  static const Color danger = Color(0xFFE11D48);
  static const Color dangerBg = Color(0xFFFFE4E6);
  static const Color upload = Color(0xFF0EA5E9);
  static const Color download = Color(0xFF0369A1);
}

abstract final class AppTheme {
  static ThemeData get skyLight {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.skyBright,
      primary: AppColors.skyPrimary,
      onPrimary: Colors.white,
      secondary: AppColors.skyLight,
      surface: Colors.white,
      onSurface: AppColors.textPrimary,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.bgMiddle,
      fontFamily: null,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.skyPrimary,
        inactiveTrackColor: AppColors.skyTint,
        thumbColor: AppColors.skyDeep,
        overlayColor: AppColors.skyLight.withValues(alpha: 0.2),
        trackHeight: 6,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white.withValues(alpha: 0.94),
        indicatorColor: AppColors.skyTint,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? AppColors.skyDeep : AppColors.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected ? AppColors.skyDeep : AppColors.textSecondary,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textPrimary,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  /// Standard frosted card decoration used across the sky-blue dashboard.
  static BoxDecoration cardDecoration({double radius = 22}) {
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: AppColors.surfaceBorder, width: 1),
      boxShadow: [
        BoxShadow(
          color: AppColors.skyPrimary.withValues(alpha: 0.08),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  /// Full-screen vertical sky gradient backdrop.
  static const LinearGradient skyBackground = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.bgTop, AppColors.bgMiddle, AppColors.bgBottom],
  );

  /// Selectable sky-blue background presets for dashboard customization.
  static LinearGradient backgroundForTheme(String themeId) {
    return switch (themeId) {
      'ice_breeze' => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF0F9FF), Color(0xFFE0F2FE), Color(0xFFBAE6FD)],
        ),
      'ocean_sky' => const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFCDE9FB), Color(0xFFE2F2FE), Color(0xFFAEDDF9)],
        ),
      _ => skyBackground,
    };
  }
}

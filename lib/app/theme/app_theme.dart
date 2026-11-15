import 'package:flutter/material.dart';

import 'app_colors.dart';

ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.midnight,
    colorScheme: const ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.violet,
      onPrimary: AppColors.midnight,
      secondary: AppColors.teal,
      onSecondary: AppColors.midnight,
      tertiary: AppColors.gold,
      onTertiary: AppColors.midnight,
      surface: Color(0xFF1F1B31),
      onSurface: AppColors.white,
      error: Color(0xFFEF4444),
      onError: AppColors.white,
      primaryContainer: AppColors.violet,
      onPrimaryContainer: AppColors.white,
      secondaryContainer: Color(0xFF0F172A),
      onSecondaryContainer: AppColors.teal,
      tertiaryContainer: AppColors.gold,
      onTertiaryContainer: AppColors.midnight,
      surfaceContainerHighest: Color(0xFF1E293B),
      outline: Color(0xFF475569),
      shadow: Color(0xFF020617),
      scrim: Color(0xFF020617),
      inverseSurface: AppColors.white,
      onInverseSurface: AppColors.midnight,
      inversePrimary: AppColors.violet,
      surfaceTint: AppColors.violet,
    ),
    textTheme: ThemeData.dark().textTheme.apply(
      bodyColor: AppColors.white,
      displayColor: AppColors.white,
    ),
    cardTheme: const CardThemeData(
      color: Color(0xFF1F1B31),
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.midnight,
      foregroundColor: AppColors.white,
      elevation: 0,
      centerTitle: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xFF1A162C),
      indicatorColor: AppColors.violet.withValues(alpha: 0.22),
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      iconTheme: WidgetStateProperty.all(
        const IconThemeData(color: AppColors.white),
      ),
    ),
  );

  return base.copyWith(
    dividerColor: const Color(0xFF2A2540),
    listTileTheme: const ListTileThemeData(
      textColor: AppColors.white,
      iconColor: AppColors.gray,
    ),
  );
}

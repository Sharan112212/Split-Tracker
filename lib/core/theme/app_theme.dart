import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_shapes.dart';
import 'app_typography.dart';

/// Constructs the paired Dark and Light Charcoal & Rose [ThemeData].
abstract final class AppTheme {
  static ThemeData dark() => _build(TripSplitColors.dark);

  static ThemeData light() => _build(TripSplitColors.light);

  static ThemeData _build(TripSplitColors palette) {
    final brightness = palette.isDark ? Brightness.dark : Brightness.light;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: palette.primary,
      onPrimary: palette.onPrimary,
      primaryContainer: palette.primaryContainer,
      onPrimaryContainer: palette.onPrimaryContainer,
      secondary: palette.accent,
      onSecondary: palette.onAccent,
      secondaryContainer: palette.surfaceElevated,
      onSecondaryContainer: palette.onSurfaceElevated,
      tertiary: palette.getsBack,
      onTertiary: palette.onGetsBack,
      error: palette.owes,
      onError: palette.onOwes,
      surface: palette.surface,
      onSurface: palette.onSurface,
      onSurfaceVariant: palette.onSurfaceMuted,
      surfaceContainerLowest: palette.surfaceInset,
      surfaceContainerLow: palette.surface,
      surfaceContainer: palette.surfaceRaised,
      surfaceContainerHigh: palette.surfaceElevated,
      surfaceContainerHighest: palette.surfaceElevated,
      outline: palette.outline,
      outlineVariant: palette.outlineVariant,
      shadow: palette.cardShadow,
    );

    final textTheme = AppTypography.buildTextTheme(
      palette.onSurface,
      palette.onSurfaceMuted,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      fontFamily: AppTypography.bodyFamily,
      textTheme: textTheme,
      scaffoldBackgroundColor: palette.surface,
      canvasColor: palette.surface,
      dividerColor: palette.outlineVariant,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      extensions: <ThemeExtension<dynamic>>[palette],
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: palette.onSurface,
        systemOverlayStyle: palette.isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: palette.surfaceRaised,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: AppShapes.card(
          side: BorderSide(color: palette.outlineVariant, width: 1),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedSuperellipseBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.xl),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        shape: AppShapes.hero(
          side: BorderSide(color: palette.outlineVariant),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.surfaceElevated,
        contentTextStyle: textTheme.labelLarge?.copyWith(
          color: palette.onSurfaceElevated,
        ),
        behavior: SnackBarBehavior.floating,
        shape: AppShapes.card(),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surfaceInset,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        hintStyle: textTheme.bodyLarge?.copyWith(
          color: palette.onSurfaceMuted.withValues(alpha: 0.72),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(color: palette.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(color: palette.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(color: palette.primaryLight, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(color: palette.owes, width: 1.5),
        ),
      ),
    );
  }
}

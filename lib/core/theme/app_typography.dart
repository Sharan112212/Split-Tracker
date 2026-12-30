import 'package:material_ui/material_ui.dart';

/// Bundled typography pairing Oswald (condensed tabular numerals) with Manrope.
abstract final class AppTypography {
  static const String displayFamily = 'Oswald';
  static const String bodyFamily = 'Manrope';

  static const List<FontFeature> tabularNums = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static TextStyle displayLg(Color color) => TextStyle(
    fontFamily: displayFamily,
    fontSize: 44,
    fontWeight: FontWeight.w600,
    height: 46 / 44,
    letterSpacing: -0.5,
    color: color,
    fontFeatures: tabularNums,
  );

  static TextStyle displayLgMobile(Color color) => TextStyle(
    fontFamily: displayFamily,
    fontSize: 32,
    fontWeight: FontWeight.w600,
    height: 36 / 32,
    letterSpacing: -0.25,
    color: color,
    fontFeatures: tabularNums,
  );

  static TextStyle displayMdMobile(Color color) => TextStyle(
    fontFamily: displayFamily,
    fontSize: 24,
    fontWeight: FontWeight.w600,
    height: 28 / 24,
    letterSpacing: 0,
    color: color,
    fontFeatures: tabularNums,
  );

  static TextStyle amountSm(Color color) => TextStyle(
    fontFamily: displayFamily,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 24 / 20,
    letterSpacing: 0,
    color: color,
    fontFeatures: tabularNums,
  );

  static TextTheme buildTextTheme(Color primaryColor, Color mutedColor) {
    return TextTheme(
      displayLarge: displayLg(primaryColor),
      displayMedium: displayLgMobile(primaryColor),
      displaySmall: displayMdMobile(primaryColor),
      headlineLarge: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 30 / 24,
        letterSpacing: -0.3,
        color: primaryColor,
      ),
      headlineMedium: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 26 / 20,
        letterSpacing: -0.2,
        color: primaryColor,
      ),
      titleLarge: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 24 / 18,
        letterSpacing: -0.1,
        color: primaryColor,
      ),
      titleMedium: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 22 / 16,
        letterSpacing: 0,
        color: primaryColor,
      ),
      bodyLarge: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 15,
        fontWeight: FontWeight.w500,
        height: 22 / 15,
        letterSpacing: 0,
        color: primaryColor,
      ),
      bodyMedium: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 20 / 14,
        letterSpacing: 0,
        color: mutedColor,
      ),
      labelLarge: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 18 / 14,
        letterSpacing: 0.1,
        color: primaryColor,
      ),
      labelMedium: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 16 / 12,
        letterSpacing: 0.2,
        color: primaryColor,
      ),
      labelSmall: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 14 / 12,
        letterSpacing: 0.2,
        color: mutedColor,
      ),
    );
  }
}

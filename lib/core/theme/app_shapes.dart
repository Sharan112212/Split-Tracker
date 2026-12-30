import 'package:material_ui/material_ui.dart';

/// 8pt spacing grid with 4px micro-step matching the TripSplit design system.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double section = 32;
  static const double pageMargin = 16;
}

/// Corner radii for Apple-style continuous superellipse corners.
abstract final class AppRadii {
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double pill = 999;
}

/// Helpers returning [RoundedSuperellipseBorder] consistently across the app.
abstract final class AppShapes {
  static RoundedSuperellipseBorder superellipse(
    double radius, {
    BorderSide side = BorderSide.none,
  }) {
    return RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(radius),
      side: side,
    );
  }

  static RoundedSuperellipseBorder card({BorderSide side = BorderSide.none}) =>
      superellipse(AppRadii.lg, side: side);

  static RoundedSuperellipseBorder hero({BorderSide side = BorderSide.none}) =>
      superellipse(AppRadii.xl, side: side);

  static RoundedSuperellipseBorder input({BorderSide side = BorderSide.none}) =>
      superellipse(AppRadii.md, side: side);

  static RoundedSuperellipseBorder tile({BorderSide side = BorderSide.none}) =>
      superellipse(AppRadii.md, side: side);

  static StadiumBorder pill({BorderSide side = BorderSide.none}) =>
      StadiumBorder(side: side);
}

/// Motion tokens respecting the system reduced-motion preference.
abstract final class AppMotion {
  static const Duration stateChange = Duration(milliseconds: 120);
  static const Duration surfaceEnter = Duration(milliseconds: 220);
  static const Duration surfaceExit = Duration(milliseconds: 160);
  static const Duration amountChange = Duration(milliseconds: 360);

  static const Curve enterCurve = Cubic(0.2, 0.0, 0.0, 1.0);
  static const Curve exitCurve = Cubic(0.3, 0.0, 1.0, 1.0);

  static Duration effective(BuildContext context, Duration duration) {
    final disable = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return disable ? Duration.zero : duration;
  }
}

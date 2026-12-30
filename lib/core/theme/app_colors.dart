import 'package:material_ui/material_ui.dart';

/// Semantic Charcoal & Rose color tokens for TripSplit (Dark & Light).
@immutable
class TripSplitColors extends ThemeExtension<TripSplitColors> {
  const TripSplitColors({
    required this.isDark,
    required this.surface,
    required this.onSurface,
    required this.onSurfaceMuted,
    required this.surfaceRaised,
    required this.onSurfaceRaised,
    required this.surfaceInset,
    required this.surfaceElevated,
    required this.onSurfaceElevated,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.onAccent,
    required this.primaryLight,
    required this.primaryGlow,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.getsBack,
    required this.onGetsBack,
    required this.owes,
    required this.onOwes,
    required this.neutral,
    required this.outline,
    required this.outlineVariant,
    required this.catStayBg,
    required this.catStayFg,
    required this.catFoodBg,
    required this.catFoodFg,
    required this.catTravelBg,
    required this.catTravelFg,
    required this.catActivitiesBg,
    required this.catActivitiesFg,
    required this.glassFill,
    required this.glassBorder,
    required this.glassActivePill,
    required this.glassActiveTint,
    required this.heroDashedBorder,
    required this.heroWaveStroke,
    required this.heroTickColor,
    required this.heroKpiPillFill,
    required this.heroKpiPillBorder,
    required this.cardShadow,
    required this.heroShadow,
    required this.donutTrack,
  });

  final bool isDark;
  final Color surface;
  final Color onSurface;
  final Color onSurfaceMuted;
  final Color surfaceRaised;
  final Color onSurfaceRaised;
  final Color surfaceInset;
  final Color surfaceElevated;
  final Color onSurfaceElevated;
  final Color primary;
  final Color onPrimary;
  final Color accent;
  final Color onAccent;
  final Color primaryLight;
  final Color primaryGlow;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color getsBack;
  final Color onGetsBack;
  final Color owes;
  final Color onOwes;
  final Color neutral;
  final Color outline;
  final Color outlineVariant;
  final Color catStayBg;
  final Color catStayFg;
  final Color catFoodBg;
  final Color catFoodFg;
  final Color catTravelBg;
  final Color catTravelFg;
  final Color catActivitiesBg;
  final Color catActivitiesFg;
  final Color glassFill;
  final Color glassBorder;
  final Color glassActivePill;
  final Color glassActiveTint;
  final Color heroDashedBorder;
  final Color heroWaveStroke;
  final Color heroTickColor;
  final Color heroKpiPillFill;
  final Color heroKpiPillBorder;
  final Color cardShadow;
  final Color heroShadow;
  final Color donutTrack;

  /// Muted member avatar palette shared across Dark and Light themes.
  static const List<Color> avatarBackgrounds = <Color>[
    Color(0xFFC97A8E), // Rose (Arjun)
    Color(0xFF7D5683), // Plum (Priya)
    Color(0xFFB38C8E), // Mauve (Rahul)
    Color(0xFF6F9E9B), // Teal (Karthik)
    Color(0xFF7A94B3), // Dusty Blue (Sneha)
    Color(0xFF9C7B99), // Soft Orchid
    Color(0xFF8AA18E), // Sage
    Color(0xFFB8927A), // Warm Terracotta
  ];

  static const List<Color> avatarForegrounds = <Color>[
    Color(0xFF1C1C1C),
    Color(0xFFFFFFFF),
    Color(0xFF1C1C1C),
    Color(0xFF1C1C1C),
    Color(0xFF1C1C1C),
    Color(0xFFFFFFFF),
    Color(0xFF1C1C1C),
    Color(0xFF1C1C1C),
  ];

  static Color avatarBg(int index) =>
      avatarBackgrounds[index.abs() % avatarBackgrounds.length];

  static Color avatarFg(int index) =>
      avatarForegrounds[index.abs() % avatarForegrounds.length];

  static const TripSplitColors dark = TripSplitColors(
    isDark: true,
    surface: Color(0xFF1C1C1C),
    onSurface: Color(0xFFEDE4E3),
    onSurfaceMuted: Color(0xFFB5AAA9),
    surfaceRaised: Color(0xFF2A2626),
    onSurfaceRaised: Color(0xFFEDE4E3),
    surfaceInset: Color(0xFF151313),
    surfaceElevated: Color(0xFF463032),
    onSurfaceElevated: Color(0xFFEDE4E3),
    primary: Color(0xFFC4516A),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFC4516A),
    onAccent: Color(0xFFFFFFFF),
    primaryLight: Color(0xFFE08A9C),
    primaryGlow: Color(0x66C4516A),
    primaryContainer: Color(0xFF463032),
    onPrimaryContainer: Color(0xFFEDE4E3),
    getsBack: Color(0xFF7FBFA8),
    onGetsBack: Color(0xFF1C1C1C),
    owes: Color(0xFFF08070),
    onOwes: Color(0xFF1C1C1C),
    neutral: Color(0xFF7F7F7F),
    outline: Color(0xFF7F7F7F),
    outlineVariant: Color(0xFF3B3435),
    catStayBg: Color(0xFF463032),
    catStayFg: Color(0xFFE08A9C),
    catFoodBg: Color(0xFF362938),
    catFoodFg: Color(0xFFC79AD0),
    catTravelBg: Color(0xFF233635),
    catTravelFg: Color(0xFF7FBFA8),
    catActivitiesBg: Color(0xFF27313D),
    catActivitiesFg: Color(0xFF8FB0D6),
    glassFill: Color(0x8C4B4848), // rgba(75,72,72,0.55)
    glassBorder: Color(0x14FFFFFF), // faint 8% edge only
    glassActivePill: Color(0x1FFFFFFF), // plain translucent lighter capsule
    glassActiveTint: Color(0xFFF5B0BE),
    heroDashedBorder: Color(0x59E08A9C),
    heroWaveStroke: Color(0x4DE08A9C),
    heroTickColor: Color(0xBF9A8E8E),
    heroKpiPillFill: Color(0x802A2022),
    heroKpiPillBorder: Color(0x2EEDE4E3),
    cardShadow: Color(0x73000000),
    heroShadow: Color(0x8C000000),
    donutTrack: Color(0xFF1C1C1E),
  );

  static const TripSplitColors light = TripSplitColors(
    isDark: false,
    surface: Color(0xFFEDE4E3),
    onSurface: Color(0xFF1C1C1C),
    onSurfaceMuted: Color(0xFF625858),
    surfaceRaised: Color(0xFFFFFFFF),
    onSurfaceRaised: Color(0xFF1C1C1C),
    surfaceInset: Color(0xFFF4ECEB),
    surfaceElevated: Color(0xFF463032),
    onSurfaceElevated: Color(0xFFEDE4E3),
    primary: Color(0xFF463032),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFA83D56),
    onAccent: Color(0xFFFFFFFF),
    primaryLight: Color(0xFFA83D56),
    primaryGlow: Color(0x33463032),
    primaryContainer: Color(0xFF463032),
    onPrimaryContainer: Color(0xFFEDE4E3),
    getsBack: Color(0xFF2F6F5C),
    onGetsBack: Color(0xFFFFFFFF),
    owes: Color(0xFFB03A2E),
    onOwes: Color(0xFFFFFFFF),
    neutral: Color(0xFF7F7F7F),
    outline: Color(0xFF7F7F7F),
    outlineVariant: Color(0xFFD9CECD),
    catStayBg: Color(0xFFF3E2E4),
    catStayFg: Color(0xFFA83D56),
    catFoodBg: Color(0xFFEDE4F0),
    catFoodFg: Color(0xFF6E4678),
    catTravelBg: Color(0xFFE1EFEA),
    catTravelFg: Color(0xFF2F6F5C),
    catActivitiesBg: Color(0xFFE3EAF2),
    catActivitiesFg: Color(0xFF3D5A80),
    glassFill: Color(0x8CFFFFFF), // rgba(255,255,255,0.55)
    glassBorder: Color(0x0F000000), // faint 6% edge only
    glassActivePill: Color(0x85FFFFFF), // plain translucent lighter capsule
    glassActiveTint: Color(0xFFA83D56),
    heroDashedBorder: Color(0x59E08A9C),
    heroWaveStroke: Color(0x4DE08A9C),
    heroTickColor: Color(0x99EDE4E3),
    heroKpiPillFill: Color(0xF5FFFFFF),
    heroKpiPillBorder: Color(0x1A1C1C1C),
    cardShadow: Color(0x141C1C1C),
    heroShadow: Color(0x2E1C1C1C),
    donutTrack: Color(0xFFE7DFDE),
  );

  @override
  TripSplitColors copyWith({
    bool? isDark,
    Color? surface,
    Color? onSurface,
    Color? onSurfaceMuted,
    Color? surfaceRaised,
    Color? onSurfaceRaised,
    Color? surfaceInset,
    Color? surfaceElevated,
    Color? onSurfaceElevated,
    Color? primary,
    Color? onPrimary,
    Color? accent,
    Color? onAccent,
    Color? primaryLight,
    Color? primaryGlow,
    Color? primaryContainer,
    Color? onPrimaryContainer,
    Color? getsBack,
    Color? onGetsBack,
    Color? owes,
    Color? onOwes,
    Color? neutral,
    Color? outline,
    Color? outlineVariant,
    Color? catStayBg,
    Color? catStayFg,
    Color? catFoodBg,
    Color? catFoodFg,
    Color? catTravelBg,
    Color? catTravelFg,
    Color? catActivitiesBg,
    Color? catActivitiesFg,
    Color? glassFill,
    Color? glassBorder,
    Color? glassActivePill,
    Color? glassActiveTint,
    Color? heroDashedBorder,
    Color? heroWaveStroke,
    Color? heroTickColor,
    Color? heroKpiPillFill,
    Color? heroKpiPillBorder,
    Color? cardShadow,
    Color? heroShadow,
    Color? donutTrack,
  }) {
    return TripSplitColors(
      isDark: isDark ?? this.isDark,
      surface: surface ?? this.surface,
      onSurface: onSurface ?? this.onSurface,
      onSurfaceMuted: onSurfaceMuted ?? this.onSurfaceMuted,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      onSurfaceRaised: onSurfaceRaised ?? this.onSurfaceRaised,
      surfaceInset: surfaceInset ?? this.surfaceInset,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      onSurfaceElevated: onSurfaceElevated ?? this.onSurfaceElevated,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      primaryLight: primaryLight ?? this.primaryLight,
      primaryGlow: primaryGlow ?? this.primaryGlow,
      primaryContainer: primaryContainer ?? this.primaryContainer,
      onPrimaryContainer: onPrimaryContainer ?? this.onPrimaryContainer,
      getsBack: getsBack ?? this.getsBack,
      onGetsBack: onGetsBack ?? this.onGetsBack,
      owes: owes ?? this.owes,
      onOwes: onOwes ?? this.onOwes,
      neutral: neutral ?? this.neutral,
      outline: outline ?? this.outline,
      outlineVariant: outlineVariant ?? this.outlineVariant,
      catStayBg: catStayBg ?? this.catStayBg,
      catStayFg: catStayFg ?? this.catStayFg,
      catFoodBg: catFoodBg ?? this.catFoodBg,
      catFoodFg: catFoodFg ?? this.catFoodFg,
      catTravelBg: catTravelBg ?? this.catTravelBg,
      catTravelFg: catTravelFg ?? this.catTravelFg,
      catActivitiesBg: catActivitiesBg ?? this.catActivitiesBg,
      catActivitiesFg: catActivitiesFg ?? this.catActivitiesFg,
      glassFill: glassFill ?? this.glassFill,
      glassBorder: glassBorder ?? this.glassBorder,
      glassActivePill: glassActivePill ?? this.glassActivePill,
      glassActiveTint: glassActiveTint ?? this.glassActiveTint,
      heroDashedBorder: heroDashedBorder ?? this.heroDashedBorder,
      heroWaveStroke: heroWaveStroke ?? this.heroWaveStroke,
      heroTickColor: heroTickColor ?? this.heroTickColor,
      heroKpiPillFill: heroKpiPillFill ?? this.heroKpiPillFill,
      heroKpiPillBorder: heroKpiPillBorder ?? this.heroKpiPillBorder,
      cardShadow: cardShadow ?? this.cardShadow,
      heroShadow: heroShadow ?? this.heroShadow,
      donutTrack: donutTrack ?? this.donutTrack,
    );
  }

  @override
  TripSplitColors lerp(ThemeExtension<TripSplitColors>? other, double t) {
    if (other is! TripSplitColors) return this;
    return TripSplitColors(
      isDark: t < 0.5 ? isDark : other.isDark,
      surface: Color.lerp(surface, other.surface, t)!,
      onSurface: Color.lerp(onSurface, other.onSurface, t)!,
      onSurfaceMuted: Color.lerp(onSurfaceMuted, other.onSurfaceMuted, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      onSurfaceRaised: Color.lerp(onSurfaceRaised, other.onSurfaceRaised, t)!,
      surfaceInset: Color.lerp(surfaceInset, other.surfaceInset, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      onSurfaceElevated:
          Color.lerp(onSurfaceElevated, other.onSurfaceElevated, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      primaryLight: Color.lerp(primaryLight, other.primaryLight, t)!,
      primaryGlow: Color.lerp(primaryGlow, other.primaryGlow, t)!,
      primaryContainer:
          Color.lerp(primaryContainer, other.primaryContainer, t)!,
      onPrimaryContainer:
          Color.lerp(onPrimaryContainer, other.onPrimaryContainer, t)!,
      getsBack: Color.lerp(getsBack, other.getsBack, t)!,
      onGetsBack: Color.lerp(onGetsBack, other.onGetsBack, t)!,
      owes: Color.lerp(owes, other.owes, t)!,
      onOwes: Color.lerp(onOwes, other.onOwes, t)!,
      neutral: Color.lerp(neutral, other.neutral, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      outlineVariant: Color.lerp(outlineVariant, other.outlineVariant, t)!,
      catStayBg: Color.lerp(catStayBg, other.catStayBg, t)!,
      catStayFg: Color.lerp(catStayFg, other.catStayFg, t)!,
      catFoodBg: Color.lerp(catFoodBg, other.catFoodBg, t)!,
      catFoodFg: Color.lerp(catFoodFg, other.catFoodFg, t)!,
      catTravelBg: Color.lerp(catTravelBg, other.catTravelBg, t)!,
      catTravelFg: Color.lerp(catTravelFg, other.catTravelFg, t)!,
      catActivitiesBg: Color.lerp(catActivitiesBg, other.catActivitiesBg, t)!,
      catActivitiesFg: Color.lerp(catActivitiesFg, other.catActivitiesFg, t)!,
      glassFill: Color.lerp(glassFill, other.glassFill, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      glassActivePill: Color.lerp(glassActivePill, other.glassActivePill, t)!,
      glassActiveTint: Color.lerp(glassActiveTint, other.glassActiveTint, t)!,
      heroDashedBorder:
          Color.lerp(heroDashedBorder, other.heroDashedBorder, t)!,
      heroWaveStroke: Color.lerp(heroWaveStroke, other.heroWaveStroke, t)!,
      heroTickColor: Color.lerp(heroTickColor, other.heroTickColor, t)!,
      heroKpiPillFill: Color.lerp(heroKpiPillFill, other.heroKpiPillFill, t)!,
      heroKpiPillBorder:
          Color.lerp(heroKpiPillBorder, other.heroKpiPillBorder, t)!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
      heroShadow: Color.lerp(heroShadow, other.heroShadow, t)!,
      donutTrack: Color.lerp(donutTrack, other.donutTrack, t)!,
    );
  }
}

extension TripSplitThemeContext on BuildContext {
  TripSplitColors get colors =>
      Theme.of(this).extension<TripSplitColors>() ?? TripSplitColors.dark;
}

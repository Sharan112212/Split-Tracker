import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import 'hero_wave_painter.dart';
import 'pressable_scale.dart';

/// Standard TripSplit card using Apple-style continuous superellipse corners.
class SquircleCard extends StatelessWidget {
  const SquircleCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.radius = AppRadii.lg,
    this.backgroundColor,
    this.borderColor,
    this.borderWidth = 1,
    this.showShadow = true,
    this.onTap,
    this.onLongPress,
    this.overlay,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final bool showShadow;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bg = backgroundColor ?? c.surfaceRaised;
    final border = borderColor ?? c.outlineVariant;

    Widget card = DecoratedBox(
      decoration: ShapeDecoration(
        color: bg,
        shape: AppShapes.superellipse(
          radius,
          side: BorderSide(color: border, width: borderWidth),
        ),
        shadows: showShadow
            ? <BoxShadow>[
                BoxShadow(
                  color: c.cardShadow,
                  blurRadius: c.isDark ? 24 : 20,
                  offset: Offset(0, c.isDark ? 10 : 8),
                ),
              ]
            : null,
      ),
      child: ClipRSuperellipse(
        borderRadius: BorderRadius.circular(radius),
        child: overlay == null
            ? Padding(padding: padding, child: child)
            : Stack(
                children: <Widget>[
                  Positioned.fill(child: overlay!),
                  Padding(padding: padding, child: child),
                ],
              ),
      ),
    );

    if (onTap != null || onLongPress != null) {
      card = PressableScale(
        onTap: onTap,
        onLongPress: onLongPress,
        child: card,
      );
    }

    return card;
  }
}

/// Elevated `#463032` hero balance card with wavy contours and dashed inner frame.
class HeroBalanceCard extends StatelessWidget {
  const HeroBalanceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.showDashedBorder = true,
    this.showWaves = true,
    this.showTicks = false,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool showDashedBorder;
  final bool showWaves;
  final bool showTicks;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    Widget body = child;
    if (showDashedBorder) {
      body = CustomPaint(
        painter: DashedSuperellipseBorderPainter(
          color: c.heroDashedBorder,
          radius: AppRadii.lg,
          strokeWidth: 1,
          dashLength: 5,
          gapLength: 4,
        ),
        child: Padding(padding: padding, child: body),
      );
    } else {
      body = Padding(padding: padding, child: body);
    }

    Widget card = DecoratedBox(
      decoration: ShapeDecoration(
        color: c.surfaceElevated,
        shape: AppShapes.hero(
          side: BorderSide(
            color: c.isDark
                ? Colors.white.withValues(alpha: 0.06)
                : c.surfaceElevated.withValues(alpha: 0.15),
          ),
        ),
        shadows: <BoxShadow>[
          BoxShadow(
            color: c.heroShadow,
            blurRadius: c.isDark ? 34 : 26,
            offset: Offset(0, c.isDark ? 16 : 12),
          ),
        ],
      ),
      child: ClipRSuperellipse(
        borderRadius: BorderRadius.circular(AppRadii.xl),
        child: Stack(
          children: <Widget>[
            if (showWaves)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: HeroWavePainter(strokeColor: c.heroWaveStroke),
                  ),
                ),
              ),
            if (showTicks)
              Positioned(
                left: AppSpacing.md + 10,
                bottom: AppSpacing.md + 22,
                width: 128,
                height: 16,
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: TickBarcodePainter(color: c.heroTickColor),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(6),
              child: body,
            ),
          ],
        ),
      ),
    );

    if (onTap != null) {
      card = PressableScale(onTap: onTap, child: card);
    }

    return card;
  }
}

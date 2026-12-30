import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_typography.dart';

class FrostedNavItem {
  const FrostedNavItem({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;
}

/// Smooth, smoky matte frosted bottom navigation panel using one single
/// [BackdropFilter] layer with heavy blur (`sigmaX/sigmaY = 40`).
///
/// No outer shadow, no second dark backing shape, no glossy highlight, and at
/// most one very faint translucent edge. Exposes geometry helpers so floating
/// buttons, scrolling lists, and snackbars stay clear across gesture nav,
/// three-button nav, and large accessibility text scales.
class FrostedBottomBar extends StatelessWidget {
  const FrostedBottomBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.blurSigma = 40,
  });

  final List<FrostedNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final double blurSigma;

  static const double innerPadding = 6;
  static const double _baseLabelSize = 12;
  static const double _iconSize = 21;
  static const double _iconLabelGap = 3;
  static const double _minContentHeight = 58;
  static const double _verticalTabPadding = 8;

  /// Exact content height inside the bar, growing cleanly for large text scales.
  static double contentHeight(BuildContext context) {
    final scaledLabelHeight =
        MediaQuery.textScalerOf(context).scale(_baseLabelSize) * 1.25;
    final needed =
        _verticalTabPadding * 2 + _iconSize + _iconLabelGap + scaledLabelHeight;
    return math.max(_minContentHeight, needed);
  }

  /// Exact rendered height of the frosted capsule itself.
  static double barHeight(BuildContext context) =>
      innerPadding * 2 + contentHeight(context);

  /// Distance between the screen bottom edge and the bottom of the frosted bar.
  /// Handles both gesture navigation bars and taller 3-button system bars.
  static double bottomMargin(BuildContext context) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    return safeBottom > 0 ? safeBottom + 8 : AppSpacing.md;
  }

  /// Total vertical height occupied by the bar + its bottom safe-area margin.
  static double occupiedHeight(BuildContext context) =>
      bottomMargin(context) + barHeight(context);

  /// Exact `bottom` offset for a floating pill button so it sits completely
  /// above the frosted bar with at least [gap] logical pixels between them.
  static double fabBottomOffset(BuildContext context, {double gap = 16}) =>
      occupiedHeight(context) + gap;

  /// Bottom scroll padding so the last item scrolls clear of both the frosted
  /// bar and any optional floating button above it.
  static double listBottomPadding(
    BuildContext context, {
    bool hasFloatingButton = false,
    double fabHeight = 52,
    double gap = 16,
  }) {
    final base = occupiedHeight(context);
    if (hasFloatingButton) {
      return base + gap + fabHeight + 20;
    }
    return base + 24;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final duration = AppMotion.effective(context, AppMotion.surfaceEnter);
    final height = contentHeight(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        0,
        AppSpacing.pageMargin,
        bottomMargin(context),
      ),
      child: ClipRSuperellipse(
        borderRadius: BorderRadius.circular(AppRadii.xl),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            padding: const EdgeInsets.all(innerPadding),
            decoration: ShapeDecoration(
              color: c.glassFill,
              shape: AppShapes.hero(
                side: BorderSide(color: c.glassBorder, width: 0.8),
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth = constraints.maxWidth / items.length;
                return SizedBox(
                  height: height,
                  child: Stack(
                    children: <Widget>[
                      AnimatedPositioned(
                        duration: duration,
                        curve: AppMotion.enterCurve,
                        left: itemWidth * currentIndex,
                        top: 0,
                        bottom: 0,
                        width: itemWidth,
                        child: DecoratedBox(
                          decoration: ShapeDecoration(
                            color: c.glassActivePill,
                            shape: AppShapes.card(),
                          ),
                        ),
                      ),
                      Row(
                        children: List<Widget>.generate(items.length, (i) {
                          final item = items[i];
                          final selected = i == currentIndex;
                          final fg =
                              selected ? c.glassActiveTint : c.onSurfaceMuted;

                          return Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => onTap(i),
                              child: Semantics(
                                button: true,
                                selected: selected,
                                label: item.label,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: <Widget>[
                                      AnimatedScale(
                                        scale: selected ? 1.05 : 1.0,
                                        duration: duration,
                                        curve: AppMotion.enterCurve,
                                        child: Icon(
                                          item.icon,
                                          size: _iconSize,
                                          color: fg,
                                        ),
                                      ),
                                      const SizedBox(height: _iconLabelGap),
                                      AnimatedDefaultTextStyle(
                                        duration: duration,
                                        curve: AppMotion.enterCurve,
                                        style: TextStyle(
                                          fontFamily: AppTypography.bodyFamily,
                                          fontSize: _baseLabelSize,
                                          fontWeight: selected
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                          height: 1.2,
                                          color: fg,
                                        ),
                                        child: Text(
                                          item.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

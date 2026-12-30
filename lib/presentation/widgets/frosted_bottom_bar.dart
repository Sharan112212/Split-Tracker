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

/// Floating matte frosted glass bottom navigation bar using [BackdropFilter].
///
/// Place inside a `Scaffold` with `extendBody: true` so list content scrolls
/// smoothly behind the translucent glass capsule.
class FrostedBottomBar extends StatelessWidget {
  const FrostedBottomBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.blurSigma = 28,
  });

  final List<FrostedNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final double blurSigma;

  /// Extra bottom scroll padding so the last item scrolls above this bar.
  static const double scrollClearance = 108;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final duration = AppMotion.effective(context, AppMotion.surfaceEnter);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        0,
        AppSpacing.pageMargin,
        (bottomInset > 0 ? bottomInset : AppSpacing.md) + 4,
      ),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: AppShapes.hero(
            side: BorderSide(color: c.glassBorder, width: 1),
          ),
          shadows: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: c.isDark ? 0.42 : 0.10),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRSuperellipse(
          borderRadius: BorderRadius.circular(AppRadii.xl),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: ShapeDecoration(
                color: c.glassFill,
                shape: AppShapes.hero(
                  side: BorderSide(color: c.glassBorder, width: 1),
                ),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final itemWidth = constraints.maxWidth / items.length;
                  return SizedBox(
                    height: 58,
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
                            final fg = selected
                                ? c.glassActiveTint
                                : c.onSurfaceMuted;

                            return Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => onTap(i),
                                child: Semantics(
                                  button: true,
                                  selected: selected,
                                  label: item.label,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: <Widget>[
                                      AnimatedScale(
                                        scale: selected ? 1.06 : 1.0,
                                        duration: duration,
                                        curve: AppMotion.enterCurve,
                                        child: Icon(
                                          item.icon,
                                          size: 21,
                                          color: fg,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      AnimatedDefaultTextStyle(
                                        duration: duration,
                                        curve: AppMotion.enterCurve,
                                        style: TextStyle(
                                          fontFamily: AppTypography.bodyFamily,
                                          fontSize: 12,
                                          fontWeight: selected
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                          height: 1.15,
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
      ),
    );
  }
}

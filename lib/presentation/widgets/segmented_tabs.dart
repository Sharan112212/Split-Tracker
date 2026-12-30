import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_typography.dart';

class SegmentedTabItem<T> {
  const SegmentedTabItem({
    required this.value,
    required this.label,
    this.icon,
  });

  final T value;
  final String label;
  final IconData? icon;
}

/// Animated pill segmented control (e.g., Equally | Exact | % | Shares, Dark | Light).
class SegmentedTabs<T> extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.items,
    required this.selectedValue,
    required this.onChanged,
    this.compact = false,
  });

  final List<SegmentedTabItem<T>> items;
  final T selectedValue;
  final ValueChanged<T> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final selectedIndex = items
        .indexWhere((item) => item.value == selectedValue)
        .clamp(0, items.length - 1);
    final duration = AppMotion.effective(context, AppMotion.surfaceEnter);
    final height = compact ? 36.0 : 42.0;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: ShapeDecoration(
        color: c.surfaceRaised,
        shape: AppShapes.pill(
          side: BorderSide(color: c.outlineVariant),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabWidth = constraints.maxWidth / items.length;
          return SizedBox(
            height: height,
            child: Stack(
              children: <Widget>[
                AnimatedPositioned(
                  duration: duration,
                  curve: AppMotion.enterCurve,
                  left: tabWidth * selectedIndex,
                  top: 0,
                  bottom: 0,
                  width: tabWidth,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: c.primary,
                      shape: AppShapes.pill(),
                      shadows: <BoxShadow>[
                        BoxShadow(
                          color: c.primaryGlow.withValues(alpha: 0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: items.map((item) {
                    final isSelected = item.value == selectedValue;
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(item.value),
                        child: Semantics(
                          button: true,
                          selected: isSelected,
                          label: item.label,
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: duration,
                              curve: AppMotion.enterCurve,
                              style: TextStyle(
                                fontFamily: AppTypography.bodyFamily,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.15,
                                color: isSelected
                                    ? Colors.white
                                    : c.onSurfaceMuted,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  if (item.icon != null) ...<Widget>[
                                    Icon(
                                      item.icon,
                                      size: 15,
                                      color: isSelected
                                          ? Colors.white
                                          : c.onSurfaceMuted,
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  Flexible(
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
                      ),
                    );
                  }).toList(growable: false),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

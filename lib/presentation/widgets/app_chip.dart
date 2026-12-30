import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_typography.dart';
import 'pressable_scale.dart';

enum AppChipStyle {
  /// Standard neutral pill chip.
  neutral,

  /// Selected filter chip (primary fill + white semi-bold text).
  selected,

  /// Rose badge chip (accent rose + white semi-bold text).
  roseBadge,

  /// Positive status tint ("Gets back", "Settled").
  getsBack,

  /// Negative status tint ("Owes").
  owes,
}

/// Versatile TripSplit pill chip (action, filter, status badge, removable member).
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.style = AppChipStyle.neutral,
    this.leading,
    this.icon,
    this.onTap,
    this.onRemove,
    this.compact = false,
  });

  final String label;
  final AppChipStyle style;
  final Widget? leading;
  final IconData? icon;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final Color bg;
    final Color fg;
    final BorderSide side;

    switch (style) {
      case AppChipStyle.neutral:
        bg = c.surfaceRaised;
        fg = c.onSurfaceMuted;
        side = BorderSide(color: c.outlineVariant);
      case AppChipStyle.selected:
        bg = c.primary;
        fg = Colors.white;
        side = BorderSide.none;
      case AppChipStyle.roseBadge:
        bg = c.accent;
        fg = Colors.white;
        side = BorderSide.none;
      case AppChipStyle.getsBack:
        bg = c.getsBack.withValues(alpha: c.isDark ? 0.16 : 0.12);
        fg = c.getsBack;
        side = BorderSide(color: c.getsBack.withValues(alpha: 0.25));
      case AppChipStyle.owes:
        bg = c.owes.withValues(alpha: c.isDark ? 0.16 : 0.12);
        fg = c.owes;
        side = BorderSide(color: c.owes.withValues(alpha: 0.25));
    }

    final padH = compact ? 10.0 : 14.0;
    final padV = compact ? 5.0 : 8.0;

    Widget chip = AnimatedContainer(
      duration: AppMotion.effective(context, AppMotion.stateChange),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(
        left: leading != null ? 5 : padH,
        right: onRemove != null ? 6 : padH,
        top: padV,
        bottom: padV,
      ),
      decoration: ShapeDecoration(
        color: bg,
        shape: AppShapes.pill(side: side),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (leading != null) ...<Widget>[
            leading!,
            const SizedBox(width: 6),
          ] else if (icon != null) ...<Widget>[
            Icon(icon, size: compact ? 14 : 16, color: fg),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppTypography.bodyFamily,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.2,
                letterSpacing: 0.15,
                color: fg,
                fontFeatures: AppTypography.tabularNums,
              ),
            ),
          ),
          if (onRemove != null) ...<Widget>[
            const SizedBox(width: 6),
            GestureDetector(
              onTap: onRemove,
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: style == AppChipStyle.neutral
                      ? c.surfaceElevated.withValues(alpha: c.isDark ? 0.9 : 0.12)
                      : Colors.white.withValues(alpha: 0.22),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.close_rounded,
                  size: 12,
                  color: style == AppChipStyle.neutral ? c.onSurfaceMuted : Colors.white,
                ),
              ),
            ),
          ],
        ],
      ),
    );

    if (onTap != null) {
      chip = PressableScale(
        onTap: onTap,
        pressedScale: 0.96,
        semanticLabel: label,
        semanticButton: true,
        child: chip,
      );
    }

    return chip;
  }
}

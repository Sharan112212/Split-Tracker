import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_typography.dart';
import 'pressable_scale.dart';

enum PillButtonVariant {
  /// Primary action button (Dark: rose `#C4516A` + white semi-bold; Light: `#463032` + white semi-bold).
  primary,

  /// Always rose accent button (`#C4516A` Dark / `#A83D56` Light) with white semi-bold text.
  rose,

  /// Raised surface button with subtle outline.
  secondary,

  /// Destructive confirmation button (owes coral/red).
  destructive,
}

/// Full-pill tactile action button with crisp 120ms press feedback.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = PillButtonVariant.primary,
    this.expand = false,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final PillButtonVariant variant;
  final bool expand;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onPressed != null;

    final Color bg;
    final Color fg;
    final BorderSide side;
    final List<BoxShadow>? shadows;

    switch (variant) {
      case PillButtonVariant.primary:
        bg = enabled ? c.primary : c.surfaceElevated.withValues(alpha: 0.65);
        fg = enabled ? Colors.white : c.onSurfaceMuted;
        side = BorderSide.none;
        shadows = enabled
            ? <BoxShadow>[
                BoxShadow(
                  color: c.primaryGlow,
                  blurRadius: c.isDark ? 20 : 14,
                  offset: const Offset(0, 6),
                ),
              ]
            : null;
      case PillButtonVariant.rose:
        bg = enabled ? c.accent : c.surfaceElevated.withValues(alpha: 0.65);
        fg = enabled ? Colors.white : c.onSurfaceMuted;
        side = BorderSide.none;
        shadows = enabled
            ? <BoxShadow>[
                BoxShadow(
                  color: c.accent.withValues(alpha: c.isDark ? 0.40 : 0.28),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : null;
      case PillButtonVariant.secondary:
        bg = c.surfaceRaised;
        fg = enabled ? c.onSurfaceRaised : c.onSurfaceMuted;
        side = BorderSide(color: c.outlineVariant);
        shadows = null;
      case PillButtonVariant.destructive:
        bg = enabled ? c.owes : c.surfaceElevated.withValues(alpha: 0.65);
        fg = enabled ? c.onOwes : c.onSurfaceMuted;
        side = BorderSide.none;
        shadows = null;
    }

    final content = AnimatedContainer(
      duration: AppMotion.effective(context, AppMotion.stateChange),
      curve: Curves.easeOut,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.md : AppSpacing.lg,
        vertical: compact ? 10 : 14,
      ),
      decoration: ShapeDecoration(
        color: bg,
        shape: AppShapes.pill(side: side),
        shadows: shadows,
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: compact ? 17 : 20, color: fg),
            const SizedBox(width: AppSpacing.sm),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppTypography.bodyFamily,
                fontSize: compact ? 13 : 14,
                fontWeight: FontWeight.w600,
                height: 1.25,
                letterSpacing: 0.1,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );

    return PressableScale(
      onTap: enabled ? onPressed : null,
      semanticLabel: label,
      semanticButton: true,
      child: expand ? SizedBox(width: double.infinity, child: content) : content,
    );
  }
}

/// 40×40 circular header icon button (Back, Close, Settings).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.backgroundColor,
    this.iconColor,
    this.size = 40,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final Color? backgroundColor;
  final Color? iconColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tooltip(
      message: tooltip,
      child: PressableScale(
        onTap: onPressed,
        pressedScale: 0.94,
        semanticLabel: tooltip,
        semanticButton: true,
        child: Container(
          width: size,
          height: size,
          decoration: ShapeDecoration(
            color: backgroundColor ?? c.surfaceRaised,
            shape: AppShapes.pill(
              side: BorderSide(color: c.outlineVariant),
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: size * 0.5,
            color: iconColor ?? c.onSurfaceRaised,
          ),
        ),
      ),
    );
  }
}

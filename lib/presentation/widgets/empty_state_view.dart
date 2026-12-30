import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_typography.dart';
import 'pill_button.dart';
import 'squircle_card.dart';

/// Empty and "everyone settled" card matching the Stitch States screen.
class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.iconBackground,
    this.iconColor,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final Color? iconBackground;
  final Color? iconColor;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return SquircleCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 56,
            height: 56,
            decoration: ShapeDecoration(
              color: iconBackground ?? c.catStayBg,
              shape: AppShapes.superellipse(18),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: 26,
              color: iconColor ?? c.catStayFg,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTypography.bodyFamily,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: c.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTypography.bodyFamily,
              fontSize: 14,
              fontWeight: FontWeight.w400,
              height: 1.45,
              color: c.onSurfaceMuted,
            ),
          ),
          if (actionLabel != null && onAction != null) ...<Widget>[
            const SizedBox(height: AppSpacing.lg),
            PillButton(
              label: actionLabel!,
              icon: actionIcon ?? Icons.add_rounded,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}

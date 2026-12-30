import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_typography.dart';
import 'pill_button.dart';

/// Displays the TripSplit continuous-corner delete confirmation bottom sheet.
Future<bool> showConfirmDeleteSheet({
  required BuildContext context,
  required String title,
  required String message,
  String cancelLabel = 'Cancel',
  String confirmLabel = 'Delete',
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) => ConfirmDeleteSheet(
      title: title,
      message: message,
      cancelLabel: cancelLabel,
      confirmLabel: confirmLabel,
    ),
  );
  return result ?? false;
}

class ConfirmDeleteSheet extends StatelessWidget {
  const ConfirmDeleteSheet({
    super.key,
    required this.title,
    required this.message,
    this.cancelLabel = 'Cancel',
    this.confirmLabel = 'Delete',
  });

  final String title;
  final String message;
  final String cancelLabel;
  final String confirmLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        0,
        AppSpacing.pageMargin,
        bottomInset + AppSpacing.md,
      ),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: c.surfaceRaised,
          shape: AppShapes.hero(
            side: BorderSide(color: c.outlineVariant),
          ),
          shadows: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: c.isDark ? 0.55 : 0.16),
              blurRadius: 32,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: ShapeDecoration(
                      color: c.owes.withValues(alpha: c.isDark ? 0.16 : 0.12),
                      shape: AppShapes.superellipse(14),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.delete_forever_rounded,
                      size: 22,
                      color: c.owes,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          title,
                          style: TextStyle(
                            fontFamily: AppTypography.bodyFamily,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: c.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          message,
                          style: TextStyle(
                            fontFamily: AppTypography.bodyFamily,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w400,
                            height: 1.4,
                            color: c.onSurfaceMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: <Widget>[
                  Expanded(
                    child: PillButton(
                      label: cancelLabel,
                      variant: PillButtonVariant.secondary,
                      expand: true,
                      compact: true,
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm + 4),
                  Expanded(
                    child: PillButton(
                      label: confirmLabel,
                      variant: PillButtonVariant.destructive,
                      expand: true,
                      compact: true,
                      onPressed: () => Navigator.of(context).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

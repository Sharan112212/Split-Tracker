import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_typography.dart';
import 'app_text_field.dart';
import 'pill_button.dart';

/// Prompts to rename a member cleanly inside a continuous-corner sheet.
Future<String?> showRenameMemberSheet({
  required BuildContext context,
  required String currentName,
}) async {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _RenameMemberSheet(currentName: currentName),
  );
}

class _RenameMemberSheet extends StatefulWidget {
  const _RenameMemberSheet({required this.currentName});

  final String currentName;

  @override
  State<_RenameMemberSheet> createState() => _RenameMemberSheetState();
}

class _RenameMemberSheetState extends State<_RenameMemberSheet> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.currentName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _controller.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _error = 'Enter a member name.');
      return;
    }
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        0,
        AppSpacing.pageMargin,
        viewInsets + bottomPadding + AppSpacing.md,
      ),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: c.surfaceRaised,
          shape: AppShapes.hero(side: BorderSide(color: c.outlineVariant)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Rename member',
                style: TextStyle(
                  fontFamily: AppTypography.bodyFamily,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: c.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Past expenses and settlements will update automatically.',
                style: TextStyle(
                  fontFamily: AppTypography.bodyFamily,
                  fontSize: 13,
                  color: c.onSurfaceMuted,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: 'Member name',
                hint: 'Enter name',
                controller: _controller,
                errorText: _error,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: <Widget>[
                  Expanded(
                    child: PillButton(
                      label: 'Cancel',
                      variant: PillButtonVariant.secondary,
                      expand: true,
                      compact: true,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm + 4),
                  Expanded(
                    child: PillButton(
                      label: 'Save name',
                      expand: true,
                      compact: true,
                      onPressed: _submit,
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

/// Shows a clean discard-unsaved-changes confirmation sheet when navigating back.
Future<bool> showDiscardChangesSheet({
  required BuildContext context,
  String title = 'Discard unsaved expense?',
  String message = 'Your changes haven\'t been saved yet and will be lost.',
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final c = ctx.colors;
      final bottom = MediaQuery.paddingOf(ctx).bottom;
      return Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.pageMargin,
          0,
          AppSpacing.pageMargin,
          bottom + AppSpacing.md,
        ),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: c.surfaceRaised,
            shape: AppShapes.hero(side: BorderSide(color: c.outlineVariant)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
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
                const SizedBox(height: 6),
                Text(
                  message,
                  style: TextStyle(
                    fontFamily: AppTypography.bodyFamily,
                    fontSize: 13.5,
                    height: 1.4,
                    color: c.onSurfaceMuted,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: PillButton(
                        label: 'Keep editing',
                        variant: PillButtonVariant.secondary,
                        expand: true,
                        compact: true,
                        onPressed: () => Navigator.of(ctx).pop(false),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm + 4),
                    Expanded(
                      child: PillButton(
                        label: 'Discard',
                        variant: PillButtonVariant.destructive,
                        expand: true,
                        compact: true,
                        onPressed: () => Navigator.of(ctx).pop(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return result ?? false;
}

/// Shows an informational continuous-corner sheet/dialog (e.g. blocked member deletion).
Future<void> showInfoAlertSheet({
  required BuildContext context,
  required String title,
  required String message,
  IconData icon = Icons.info_outline_rounded,
  String buttonLabel = 'Got it',
}) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final c = ctx.colors;
      final bottom = MediaQuery.paddingOf(ctx).bottom;
      return Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.pageMargin,
          0,
          AppSpacing.pageMargin,
          bottom + AppSpacing.md,
        ),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: c.surfaceRaised,
            shape: AppShapes.hero(side: BorderSide(color: c.outlineVariant)),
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
                      child: Icon(icon, size: 22, color: c.owes),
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
                PillButton(
                  label: buttonLabel,
                  expand: true,
                  compact: true,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/repositories/backup_repository.dart';
import '../../../services/backup_service.dart';
import '../../controllers/app_settings_controller.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/confirm_delete_sheet.dart';
import '../../widgets/member_dialogs.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/segmented_tabs.dart';
import '../../widgets/squircle_card.dart';

/// Offline preferences and validated JSON backup export/import screen.
class SettingsBackupScreen extends StatefulWidget {
  const SettingsBackupScreen({
    super.key,
    required this.settingsController,
    this.backupRepository,
    this.backupService,
  });

  final AppSettingsController settingsController;
  final BackupRepository? backupRepository;
  final BackupService? backupService;

  @override
  State<SettingsBackupScreen> createState() => _SettingsBackupScreenState();
}

class _SettingsBackupScreenState extends State<SettingsBackupScreen> {
  bool _exporting = false;
  bool _importing = false;

  Future<void> _exportBackup() async {
    final service = widget.backupService;
    if (service == null) return;
    setState(() => _exporting = true);
    try {
      final fileName = await service.exportAndShare();
      if (!mounted) return;
      showAppSnackBar(context, message: 'Exported $fileName');
    } catch (e) {
      if (!mounted) return;
      await showInfoAlertSheet(
        context: context,
        title: 'Export failed',
        message: 'Could not export backup: $e',
        icon: Icons.error_outline_rounded,
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _importBackup() async {
    final service = widget.backupService;
    final repo = widget.backupRepository;
    if (service == null || repo == null) return;

    setState(() => _importing = true);
    try {
      final validated = await service.pickAndValidateBackup();
      if (validated == null || !mounted) return;

      final current = await repo.currentCounts();
      if (!mounted) return;

      final p = validated.preview;
      final confirmMessage = current.trips > 0 || current.expenses > 0
          ? 'This will replace your current data '
              '(${current.trips} trips, ${current.expenses} expenses) with '
              '${p.tripCount} trips, ${p.expenseCount} expenses, and '
              '${p.settlementCount} settlements from the backup.'
          : 'Restore ${p.tripCount} trips, ${p.expenseCount} expenses, and '
              '${p.settlementCount} settlements from this backup?';

      final confirmed = await showConfirmDeleteSheet(
        context: context,
        title: 'Replace existing data?',
        message: confirmMessage,
        cancelLabel: 'Cancel',
        confirmLabel: 'Restore',
      );
      if (!confirmed || !mounted) return;

      await repo.restoreValidated(validated);
      if (!mounted) return;
      showAppSnackBar(
        context,
        message:
            'Restored ${p.tripCount} ${p.tripCount == 1 ? 'trip' : 'trips'} '
            'and ${p.expenseCount} ${p.expenseCount == 1 ? 'expense' : 'expenses'}.',
      );
    } on BackupValidationException catch (e) {
      if (!mounted) return;
      await showInfoAlertSheet(
        context: context,
        title: 'Invalid backup file',
        message: '${e.message}\n\nYour existing data was not changed.',
        icon: Icons.error_outline_rounded,
      );
    } catch (e) {
      if (!mounted) return;
      await showInfoAlertSheet(
        context: context,
        title: 'Import failed',
        message: 'Could not restore backup: $e\n\nYour existing data was not changed.',
        icon: Icons.error_outline_rounded,
      );
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final settingsController = widget.settingsController;

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: settingsController,
          builder: (context, _) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageMargin,
                AppSpacing.lg,
                AppSpacing.pageMargin,
                AppSpacing.xl,
              ),
              children: <Widget>[
                ScreenHeader(
                  title: 'Settings & Backup',
                  subtitle: 'Offline preferences · On this phone',
                  onBack: () => Navigator.of(context).pop(),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Preferences',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: c.onSurfaceMuted,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SquircleCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 40,
                            height: 40,
                            decoration: ShapeDecoration(
                              color: c.catFoodBg,
                              shape: AppShapes.superellipse(12),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              settingsController.isDark
                                  ? Icons.dark_mode_rounded
                                  : Icons.light_mode_rounded,
                              size: 20,
                              color: c.catFoodFg,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'App theme',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                Text(
                                  settingsController.isDark
                                      ? 'Charcoal & Rose Dark'
                                      : 'Charcoal & Rose Light',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm + 4),
                      SegmentedTabs<bool>(
                        compact: true,
                        selectedValue: settingsController.isDark,
                        onChanged: settingsController.setDarkMode,
                        items: const <SegmentedTabItem<bool>>[
                          SegmentedTabItem(value: true, label: 'Dark'),
                          SegmentedTabItem(value: false, label: 'Light'),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Divider(color: c.outlineVariant, height: 1),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: <Widget>[
                          Container(
                            width: 40,
                            height: 40,
                            decoration: ShapeDecoration(
                              color: c.catTravelBg,
                              shape: AppShapes.superellipse(12),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.currency_rupee_rounded,
                              size: 20,
                              color: c.catTravelFg,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Default currency',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                Text(
                                  '${settingsController.defaultCurrency.code} (${settingsController.defaultCurrency.symbol}) · ${settingsController.defaultCurrency.label}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm + 4),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: AppCurrency.values.map((curr) {
                          final selected =
                              curr == settingsController.defaultCurrency;
                          return AppChip(
                            label: curr.chipLabel,
                            style: selected
                                ? AppChipStyle.selected
                                : AppChipStyle.neutral,
                            compact: true,
                            onTap: () =>
                                settingsController.setDefaultCurrency(curr),
                          );
                        }).toList(growable: false),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Local backup',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: c.onSurfaceMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    const AppChip(
                      label: 'Saved to device',
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                SquircleCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 40,
                            height: 40,
                            decoration: ShapeDecoration(
                              color: c.catStayBg,
                              shape: AppShapes.superellipse(12),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.upload_file_rounded,
                              size: 20,
                              color: c.catStayFg,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Export backup',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                Text(
                                  'Save all trips & expenses as a JSON file',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm + 4),
                      PillButton(
                        label: _exporting
                            ? 'Exporting...'
                            : 'Export backup (.json)',
                        icon: Icons.download_rounded,
                        expand: true,
                        compact: true,
                        onPressed:
                            _exporting || widget.backupService == null
                                ? null
                                : _exportBackup,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Divider(color: c.outlineVariant, height: 1),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: <Widget>[
                          Container(
                            width: 40,
                            height: 40,
                            decoration: ShapeDecoration(
                              color: c.catActivitiesBg,
                              shape: AppShapes.superellipse(12),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.restore_page_rounded,
                              size: 20,
                              color: c.catActivitiesFg,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Import backup',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                Text(
                                  'Validate and restore from a saved file',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm + 4),
                      PillButton(
                        label: _importing
                            ? 'Checking file...'
                            : 'Choose backup file',
                        icon: Icons.folder_open_rounded,
                        variant: PillButtonVariant.secondary,
                        expand: true,
                        compact: true,
                        onPressed:
                            _importing || widget.backupService == null
                                ? null
                                : _importBackup,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                HeroBalanceCard(
                  showWaves: false,
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.verified_user_rounded,
                        size: 22,
                        color: c.getsBack,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '100% offline. No account, no login, and no cloud sync — everything stays on your phone.',
                          style: TextStyle(
                            fontFamily: AppTypography.bodyFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            height: 1.4,
                            color: c.onSurfaceElevated,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

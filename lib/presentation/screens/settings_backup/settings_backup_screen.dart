import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../controllers/app_settings_controller.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/segmented_tabs.dart';
import '../../widgets/squircle_card.dart';

/// Offline preferences and local backup screen.
class SettingsBackupScreen extends StatelessWidget {
  const SettingsBackupScreen({
    super.key,
    required this.settingsController,
  });

  final AppSettingsController settingsController;

  void _showStage4Notice(BuildContext context, String label) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label is coming in Stage 4.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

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
                    Text(
                      'Local backup',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: c.onSurfaceMuted,
                      ),
                    ),
                    const Spacer(),
                    const AppChip(
                      label: 'Coming in Stage 4',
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
                                  'Save all trips & expenses as a file (Stage 4)',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm + 4),
                      PillButton(
                        label: 'Export backup (.json)',
                        icon: Icons.download_rounded,
                        expand: true,
                        compact: true,
                        onPressed: () =>
                            _showStage4Notice(context, 'Backup export'),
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
                                  'Restore trips from a saved file (Stage 4)',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm + 4),
                      PillButton(
                        label: 'Choose backup file',
                        icon: Icons.folder_open_rounded,
                        variant: PillButtonVariant.secondary,
                        expand: true,
                        compact: true,
                        onPressed: () =>
                            _showStage4Notice(context, 'Backup import'),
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

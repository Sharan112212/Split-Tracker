import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/models/enums.dart';
import '../../widgets/animated_amount.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/category_tile.dart';
import '../../widgets/confirm_delete_sheet.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/frosted_bottom_bar.dart';
import '../../widgets/hero_wave_painter.dart';
import '../../widgets/member_avatar.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/segmented_tabs.dart';
import '../../widgets/squircle_card.dart';
import '../../widgets/summary_charts.dart';

/// Interactive Stage 1 design-system preview for phone verification.
///
/// Will be replaced by the real `MyTripsScreen` in Stage 3.
class ComponentGalleryScreen extends StatefulWidget {
  const ComponentGalleryScreen({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<ComponentGalleryScreen> createState() => _ComponentGalleryScreenState();
}

class _ComponentGalleryScreenState extends State<ComponentGalleryScreen> {
  int _navIndex = 0;
  SplitType _splitType = SplitType.equal;
  AppCurrency _currency = AppCurrency.inr;
  int _heroAmount = 2110000;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final keyboardOpen = bottomInset > 0;

    return Scaffold(
      extendBody: true,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: <Widget>[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageMargin,
                AppSpacing.lg,
                AppSpacing.pageMargin,
                AppSpacing.md,
              ),
              sliver: SliverToBoxAdapter(
                child: _buildHeader(context),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageMargin,
              ),
              sliver: SliverList.list(
                children: <Widget>[
                  _sectionLabel(context, 'Theme & Currency'),
                  SegmentedTabs<ThemeMode>(
                    selectedValue: widget.themeMode,
                    onChanged: widget.onThemeModeChanged,
                    items: const <SegmentedTabItem<ThemeMode>>[
                      SegmentedTabItem(
                        value: ThemeMode.dark,
                        label: 'Dark',
                        icon: Icons.dark_mode_rounded,
                      ),
                      SegmentedTabItem(
                        value: ThemeMode.light,
                        label: 'Light',
                        icon: Icons.light_mode_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm + 4),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: AppCurrency.values.map((curr) {
                      return AppChip(
                        label: curr.chipLabel,
                        style: curr == _currency
                            ? AppChipStyle.roseBadge
                            : AppChipStyle.neutral,
                        onTap: () => setState(() => _currency = curr),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  _sectionLabel(context, 'Hero Balance Card'),
                  HeroBalanceCard(
                    showTicks: true,
                    onTap: () => setState(
                      () => _heroAmount =
                          _heroAmount == 2110000 ? 1284550 : 2110000,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Total trip spend (tap to animate)',
                                    style: TextStyle(
                                      fontFamily: AppTypography.bodyFamily,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: c.onSurfaceElevated
                                          .withValues(alpha: 0.78),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  AnimatedAmount(
                                    amountPaise: _heroAmount,
                                    currency: _currency,
                                    style: AppTypography.displayLg(
                                      c.onSurfaceElevated,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: ShapeDecoration(
                                color: c.heroKpiPillFill,
                                shape: AppShapes.superellipse(
                                  AppRadii.md,
                                  side: BorderSide(color: c.heroKpiPillBorder),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: <Widget>[
                                  Text(
                                    'Your balance',
                                    style: TextStyle(
                                      fontFamily: AppTypography.bodyFamily,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: c.isDark
                                          ? c.onSurfaceMuted
                                          : const Color(0xFF625858),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _currency.format(750000, showSign: true),
                                    style: AppTypography.displayMdMobile(
                                      c.getsBack,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        AppProgressBar(
                          value: 0.68,
                          color: c.isDark
                              ? c.primaryLight
                              : const Color(0xFFE08A9C),
                          trackColor: Colors.white.withValues(alpha: 0.14),
                          height: 6,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  _sectionLabel(context, 'Buttons (white semi-bold on rose)'),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: <Widget>[
                      PillButton(
                        label: 'Add Expense',
                        icon: Icons.add_rounded,
                        onPressed: () {},
                      ),
                      PillButton(
                        label: 'Rose Action',
                        icon: Icons.handshake_rounded,
                        variant: PillButtonVariant.rose,
                        onPressed: () {},
                      ),
                      PillButton(
                        label: 'Secondary',
                        variant: PillButtonVariant.secondary,
                        onPressed: () {},
                      ),
                      PillButton(
                        label: 'Delete',
                        icon: Icons.delete_rounded,
                        variant: PillButtonVariant.destructive,
                        onPressed: () => _showDeleteDemo(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  _sectionLabel(context, 'Split Segmented Tabs'),
                  SegmentedTabs<SplitType>(
                    selectedValue: _splitType,
                    onChanged: (v) => setState(() => _splitType = v),
                    items: SplitType.values
                        .map(
                          (s) => SegmentedTabItem<SplitType>(
                            value: s,
                            label: s.label,
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  _sectionLabel(context, 'Chips & Avatars'),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: const <Widget>[
                      AppChip(
                        label: 'Active trip',
                        style: AppChipStyle.roseBadge,
                        compact: true,
                      ),
                      AppChip(
                        label: 'Selected',
                        style: AppChipStyle.selected,
                        icon: Icons.check_rounded,
                        compact: true,
                      ),
                      AppChip(
                        label: 'Gets back',
                        style: AppChipStyle.getsBack,
                        icon: Icons.south_west_rounded,
                        compact: true,
                      ),
                      AppChip(
                        label: 'Owes',
                        style: AppChipStyle.owes,
                        compact: true,
                      ),
                      AppChip(
                        label: 'On device',
                        icon: Icons.offline_pin_rounded,
                        compact: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SquircleCard(
                    child: Row(
                      children: <Widget>[
                        const AvatarStack(
                          maxVisible: 3,
                          members: <AvatarMemberData>[
                            AvatarMemberData(name: 'A', colorIndex: 0),
                            AvatarMemberData(name: 'B', colorIndex: 1),
                            AvatarMemberData(name: 'C', colorIndex: 2),
                            AvatarMemberData(name: 'D', colorIndex: 3),
                            AvatarMemberData(name: 'E', colorIndex: 4),
                          ],
                        ),
                        const Spacer(),
                        ...ExpenseCategory.values.map(
                          (cat) => Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: CategoryIconTile(category: cat, size: 38),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  _sectionLabel(context, 'Motif Cards'),
                  SquircleCard(
                    overlay: CustomPaint(
                      painter: TripCardMotifPainter(
                        motif: TripCardMotif.beachWave,
                        isDark: c.isDark,
                      ),
                    ),
                    onTap: () {},
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              'Card Surface',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            Text(
                              _currency.format(2110000),
                              style: AppTypography.displayMdMobile(
                                c.primaryLight,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Continuous superellipse corners & soft vector motif',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 12),
                        AppProgressBar(value: 0.72, color: c.accent, height: 5),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SquircleCard(
                    overlay: CustomPaint(
                      painter: TripCardMotifPainter(
                        motif: TripCardMotif.mountain,
                        isDark: c.isDark,
                      ),
                    ),
                    onTap: () {},
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Category Summary Ring',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Animated Oswald tabular center value and dark/light paired slices.',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        CategoryDonutChart(
                          size: 112,
                          strokeWidth: 16,
                          totalPaise: 2110000,
                          currency: _currency,
                          slices: const <CategoryChartSlice>[
                            CategoryChartSlice(
                              category: ExpenseCategory.stay,
                              amountPaise: 1200000,
                            ),
                            CategoryChartSlice(
                              category: ExpenseCategory.activities,
                              amountPaise: 450000,
                            ),
                            CategoryChartSlice(
                              category: ExpenseCategory.food,
                              amountPaise: 300000,
                            ),
                            CategoryChartSlice(
                              category: ExpenseCategory.travel,
                              amountPaise: 160000,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  _sectionLabel(context, 'Inputs (Keyboard Check)'),
                  SquircleCard(
                    child: Column(
                      children: <Widget>[
                        AppTextField(
                          label: 'Trip name',
                          hint: 'Enter trip name',
                          controller: _nameController,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          label: 'Friend name',
                          hint: 'Enter name',
                          leadingIcon: Icons.person_add_rounded,
                          controller: _noteController,
                          textInputAction: TextInputAction.done,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        PillButton(
                          label: 'Test Save Visibility',
                          expand: true,
                          onPressed: () {
                            FocusScope.of(context).unfocus();
                            showAppSnackBar(
                              context,
                              message: 'Stage 1 button & keyboard OK',
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  _sectionLabel(context, 'Empty State Preview'),
                  EmptyStateView(
                    icon: Icons.luggage_rounded,
                    title: 'No trips yet',
                    message:
                        'Start a trip to track shared stays, food, and rides offline.',
                    actionLabel: 'Preview Delete Sheet',
                    actionIcon: Icons.delete_outline_rounded,
                    onAction: () => _showDeleteDemo(context),
                  ),
                  SizedBox(
                    height: keyboardOpen
                        ? AppSpacing.xl
                        : FrostedBottomBar.listBottomPadding(
                            context,
                            hasFloatingButton: false,
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: keyboardOpen
          ? null
          : FrostedBottomBar(
              currentIndex: _navIndex,
              onTap: (index) => setState(() => _navIndex = index),
              items: const <FrostedNavItem>[
                FrostedNavItem(
                  icon: Icons.receipt_long_rounded,
                  label: 'Expenses',
                ),
                FrostedNavItem(
                  icon: Icons.account_balance_wallet_rounded,
                  label: 'Balances',
                ),
                FrostedNavItem(
                  icon: Icons.donut_large_rounded,
                  label: 'Summary',
                ),
              ],
            ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final c = context.colors;
    return Row(
      children: <Widget>[
        Container(
          width: 42,
          height: 42,
          decoration: ShapeDecoration(
            color: c.primary,
            shape: AppShapes.tile(),
            shadows: <BoxShadow>[
              BoxShadow(
                color: c.primaryGlow,
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: const Icon(Icons.luggage_rounded, size: 22, color: Colors.white),
        ),
        const SizedBox(width: AppSpacing.sm + 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'TripSplit',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              Text(
                'Stage 1 · Theme & Components',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
        CircleIconButton(
          icon: c.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
          tooltip: 'Toggle theme',
          onPressed: () => widget.onThemeModeChanged(
            c.isDark ? ThemeMode.light : ThemeMode.dark,
          ),
        ),
      ],
    );
  }

  Widget _sectionLabel(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: context.colors.onSurfaceMuted,
        ),
      ),
    );
  }

  Future<void> _showDeleteDemo(BuildContext context) async {
    final confirmed = await showConfirmDeleteSheet(
      context: context,
      title: 'Delete preview item?',
      message: 'This verifies the continuous-corner confirmation sheet.',
    );
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      message: confirmed ? 'Confirmed delete' : 'Cancelled',
    );
  }
}

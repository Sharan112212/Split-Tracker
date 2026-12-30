import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../domain/logic/summary_calculator.dart';
import '../../../domain/models/trip_models.dart';
import '../../../services/image_report_service.dart';
import '../../../services/pdf_report_service.dart';
import '../../widgets/animated_amount.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/frosted_bottom_bar.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/squircle_card.dart';
import '../../widgets/summary_charts.dart';

/// Trip Summary tab inside [TripShellScreen] with real PDF & PNG report sharing.
class SummaryTab extends StatefulWidget {
  const SummaryTab({
    super.key,
    required this.bundle,
    required this.onAddExpense,
  });

  final TripBundle bundle;
  final VoidCallback onAddExpense;

  @override
  State<SummaryTab> createState() => _SummaryTabState();
}

class _SummaryTabState extends State<SummaryTab> {
  bool _sharingPdf = false;
  bool _sharingImage = false;

  Future<void> _sharePdf() async {
    setState(() => _sharingPdf = true);
    try {
      final bytes = await PdfReportService.buildTripPdf(widget.bundle);
      await ImageReportService.sharePdfBytes(
        tripName: widget.bundle.trip.name,
        bytes: bytes,
      );
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, message: 'Could not share PDF: $e');
    } finally {
      if (mounted) setState(() => _sharingPdf = false);
    }
  }

  Future<void> _shareImage() async {
    setState(() => _sharingImage = true);
    try {
      await ImageReportService.shareTripImage(
        context: context,
        bundle: widget.bundle,
      );
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, message: 'Could not share image: $e');
    } finally {
      if (mounted) setState(() => _sharingImage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bundle = widget.bundle;
    final currency = bundle.trip.currency;
    final summary = SummaryCalculator.calculate(bundle);
    final maxDaily = summary.dailyTotals.fold<int>(
      1,
      (m, d) => math.max(m, d.amountPaise),
    );

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        0,
        AppSpacing.pageMargin,
        FrostedBottomBar.listBottomPadding(
          context,
          hasFloatingButton: false,
        ),
      ),
      children: <Widget>[
        HeroBalanceCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Total trip spend',
                      style: TextStyle(
                        fontFamily: AppTypography.bodyFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: c.onSurfaceElevated.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: AnimatedAmount(
                        amountPaise: summary.totalSpentPaise,
                        currency: currency,
                        style: AppTypography.displayLg(c.onSurfaceElevated),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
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
                      'Avg / person',
                      style: TextStyle(
                        fontFamily: AppTypography.bodyFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: c.isDark
                            ? c.onSurfaceMuted
                            : const Color(0xFF625858),
                      ),
                    ),
                    Text(
                      currency.format(summary.averagePerPersonPaise),
                      style: AppTypography.displayMdMobile(
                        c.isDark ? c.onSurface : const Color(0xFF1C1C1C),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (bundle.expenses.isEmpty)
          EmptyStateView(
            icon: Icons.donut_large_rounded,
            title: 'Nothing to summarize yet',
            message:
                'Add expenses to see category breakdowns and daily spending.',
            actionLabel: 'Add Expense',
            actionIcon: Icons.add_rounded,
            onAction: widget.onAddExpense,
          )
        else ...<Widget>[
          // Category breakdown card
          SquircleCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Category breakdown',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      summary.categories.length == 1
                          ? '1 category'
                          : '${summary.categories.length} categories',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Builder(
                  builder: (context) {
                    final donut = CategoryDonutChart(
                      size: 120,
                      strokeWidth: 17,
                      totalPaise: summary.totalSpentPaise,
                      currency: currency,
                      slices: summary.categories
                          .map(
                            (item) => CategoryChartSlice(
                              category: item.category,
                              amountPaise: item.amountPaise,
                            ),
                          )
                          .toList(growable: false),
                    );
                    final legend = Column(
                      children: summary.categories.map((item) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: <Widget>[
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: item.category.chartColor(c),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  item.category.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyLarge
                                      ?.copyWith(fontSize: 13.5),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  currency.format(item.amountPaise),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.right,
                                  style: AppTypography.amountSm(c.onSurface)
                                      .copyWith(fontSize: 15),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(growable: false),
                    );

                    final textScale =
                        MediaQuery.textScalerOf(context).scale(14) / 14;
                    if (textScale >= 1.3) {
                      return Column(
                        children: <Widget>[
                          donut,
                          const SizedBox(height: AppSpacing.md),
                          legend,
                        ],
                      );
                    }
                    return Row(
                      children: <Widget>[
                        donut,
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: legend),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Daily spending card
          SquircleCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Daily spending',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      summary.dailyTotals.length == 1
                          ? '1 active day'
                          : '${summary.dailyTotals.length} active days',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                ...summary.dailyTotals.map((day) {
                  final ratio = day.amountPaise / maxDaily;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                DateFormatters.dayHeader(day.date),
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                            ),
                            Text(
                              currency.format(day.amountPaise),
                              style: AppTypography.displayMdMobile(
                                c.primaryLight,
                              ).copyWith(fontSize: 18),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        AppProgressBar(
                          value: ratio,
                          color: c.accent,
                          height: 6,
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Share report card
          SquircleCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Share report',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    const AppChip(
                      label: 'Report ready',
                      style: AppChipStyle.getsBack,
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs + 2),
                Text(
                  'Share expenses, balances, and who pays whom offline.',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: PillButton(
                        label: _sharingPdf ? 'Creating...' : 'Share PDF',
                        icon: Icons.picture_as_pdf_rounded,
                        expand: true,
                        compact: true,
                        onPressed:
                            _sharingPdf || _sharingImage ? null : _sharePdf,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm + 4),
                    Expanded(
                      child: PillButton(
                        label: _sharingImage ? 'Creating...' : 'Share Image',
                        icon: Icons.image_rounded,
                        variant: PillButtonVariant.secondary,
                        expand: true,
                        compact: true,
                        onPressed:
                            _sharingPdf || _sharingImage ? null : _shareImage,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

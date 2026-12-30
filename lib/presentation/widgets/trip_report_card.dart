import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/date_formatters.dart';
import '../../domain/logic/balance_calculator.dart';
import '../../domain/logic/summary_calculator.dart';
import '../../domain/models/trip_models.dart';

/// Shareable Charcoal & Rose TripSplit report card rendered cleanly to PNG.
///
/// Includes trip metadata, total spend, who pays whom, balances, category
/// summary, and expenses (gracefully summarizing overflow on very long trips).
class TripReportCard extends StatelessWidget {
  const TripReportCard({
    super.key,
    required this.bundle,
    this.maxExpensesShown = 12,
  });

  final TripBundle bundle;
  final int maxExpensesShown;

  @override
  Widget build(BuildContext context) {
    const c = TripSplitColors.dark;
    final currency = bundle.trip.currency;
    final balances = BalanceCalculator.calculateBalances(bundle);
    final suggestions = BalanceCalculator.suggestSettlements(balances);
    final summary = SummaryCalculator.calculate(bundle);

    final sortedExpenses = List<ExpenseRecord>.from(bundle.expenses)
      ..sort((a, b) {
        final d = b.expenseDate.compareTo(a.expenseDate);
        return d != 0 ? d : b.createdAt.compareTo(a.createdAt);
      });
    final shownExpenses = sortedExpenses.take(maxExpensesShown).toList();
    final hiddenExpenses = sortedExpenses.length - shownExpenses.length;

    return Container(
      width: 440,
      color: c.surface,
      padding: const EdgeInsets.all(20),
      child: DefaultTextStyle(
        style: const TextStyle(
          fontFamily: AppTypography.bodyFamily,
          color: Color(0xFFEDE4E3),
          decoration: TextDecoration.none,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Header card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: ShapeDecoration(
                color: c.surfaceElevated,
                shape: AppShapes.hero(),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 28,
                        height: 28,
                        decoration: ShapeDecoration(
                          color: c.primary,
                          shape: AppShapes.superellipse(9),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.luggage_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'TRIPSPLIT REPORT',
                        style: TextStyle(
                          fontFamily: AppTypography.bodyFamily,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.4,
                          color: c.primaryLight,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    bundle.trip.name,
                    style: const TextStyle(
                      fontFamily: AppTypography.bodyFamily,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${DateFormatters.tripRange(bundle.trip.startDate, bundle.trip.endDate)} · '
                    '${bundle.members.length} members',
                    style: TextStyle(
                      fontFamily: AppTypography.bodyFamily,
                      fontSize: 12,
                      color: c.onSurfaceElevated.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Total spent',
                              style: TextStyle(
                                fontSize: 11,
                                color: c.onSurfaceElevated.withValues(alpha: 0.75),
                              ),
                            ),
                            Text(
                              currency.format(summary.totalSpentPaise),
                              style: AppTypography.displayLg(Colors.white),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Text(
                            'Avg / person',
                            style: TextStyle(
                              fontSize: 11,
                              color: c.onSurfaceElevated.withValues(alpha: 0.75),
                            ),
                          ),
                          Text(
                            currency.format(summary.averagePerPersonPaise),
                            style: AppTypography.displayMdMobile(c.primaryLight),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Who pays whom
            _sectionCard(
              title: 'Who pays whom',
              colors: c,
              child: suggestions.isEmpty
                  ? Text(
                      'Everyone is settled! ${currency.format(0)} owed.',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: c.getsBack,
                      ),
                    )
                  : Column(
                      children: suggestions
                          .map(
                            (s) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      '${s.fromMember.name} pays ${s.toMember.name}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    currency.format(s.amountPaise),
                                    style: AppTypography.amountSm(c.primaryLight),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(growable: false),
                    ),
            ),
            const SizedBox(height: 12),

            // Balances
            _sectionCard(
              title: 'Balances',
              colors: c,
              child: Column(
                children: balances
                    .map(
                      (b) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3.5),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                b.member.displayName,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Text(
                              b.isSettled
                                  ? 'Settled'
                                  : currency.format(b.netPaise, showSign: true),
                              style: AppTypography.amountSm(
                                b.getsBack
                                    ? c.getsBack
                                    : (b.owes ? c.owes : c.onSurfaceMuted),
                              ).copyWith(fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(growable: false),
              ),
            ),
            if (shownExpenses.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              _sectionCard(
                title: 'Expenses (${bundle.expenses.length})',
                colors: c,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    ...shownExpenses.map((e) {
                      final payerLabel = e.payers.length == 1
                          ? (bundle.memberById(e.payers.first.memberId)?.name ??
                              'Member')
                          : '${e.payers.length} payers';
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3.5),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    e.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${DateFormatters.dayHeader(e.expenseDate)} · $payerLabel',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: c.onSurfaceMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              currency.format(e.amountPaise),
                              style: AppTypography.amountSm(c.onSurface)
                                  .copyWith(fontSize: 15),
                            ),
                          ],
                        ),
                      );
                    }),
                    if (hiddenExpenses > 0) ...<Widget>[
                      const SizedBox(height: 6),
                      Text(
                        '+ $hiddenExpenses more expenses — share PDF for the complete list.',
                        style: TextStyle(
                          fontSize: 11,
                          fontStyle: FontStyle.italic,
                          color: c.onSurfaceMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'Generated offline by TripSplit',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10, color: c.onSurfaceMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required TripSplitColors colors,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: ShapeDecoration(
        color: colors.surfaceRaised,
        shape: AppShapes.card(
          side: BorderSide(color: colors.outlineVariant),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: colors.onSurfaceMuted,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

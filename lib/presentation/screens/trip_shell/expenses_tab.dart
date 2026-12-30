import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../domain/logic/balance_calculator.dart';
import '../../../domain/models/trip_models.dart';
import '../../widgets/animated_amount.dart';
import '../../widgets/category_tile.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/frosted_bottom_bar.dart';
import '../../widgets/squircle_card.dart';
import '../../widgets/summary_charts.dart';

/// Trip Dashboard (Expenses tab) inside [TripShellScreen].
class ExpensesTab extends StatelessWidget {
  const ExpensesTab({
    super.key,
    required this.bundle,
    required this.onAddExpense,
    required this.onOpenExpense,
  });

  final TripBundle bundle;
  final VoidCallback onAddExpense;
  final ValueChanged<ExpenseRecord> onOpenExpense;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final currency = bundle.trip.currency;
    final balances = BalanceCalculator.calculateBalances(bundle);
    final self = bundle.selfMember;
    final selfBalance = self == null
        ? 0
        : balances
            .firstWhere(
              (b) => b.member.id == self.id,
              orElse: () => balances.first,
            )
            .netPaise;

    // Group expenses by local calendar day key (newest day first).
    final dayGroups = <String, List<ExpenseRecord>>{};
    for (final e in bundle.expenses) {
      final key = DateFormatters.dayKey(e.expenseDate);
      dayGroups.putIfAbsent(key, () => <ExpenseRecord>[]).add(e);
    }
    final sortedDays = dayGroups.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        0,
        AppSpacing.pageMargin,
        FrostedBottomBar.listBottomPadding(
          context,
          hasFloatingButton: bundle.expenses.isNotEmpty,
        ),
      ),
      children: <Widget>[
        HeroBalanceCard(
          showTicks: true,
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
                            amountPaise: bundle.totalSpentPaise,
                            currency: currency,
                            style: AppTypography.displayLg(
                              c.onSurfaceElevated,
                            ),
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
                          currency.format(selfBalance, showSign: true),
                          style: AppTypography.displayMdMobile(
                            selfBalance > 0
                                ? c.getsBack
                                : (selfBalance < 0
                                    ? c.owes
                                    : (c.isDark
                                        ? c.onSurface
                                        : const Color(0xFF1C1C1C))),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              AppProgressBar(
                value: bundle.expenses.isEmpty
                    ? 0.0
                    : (BalanceCalculator.isAllSettled(balances) ? 1.0 : 0.72),
                color: BalanceCalculator.isAllSettled(balances) &&
                        bundle.expenses.isNotEmpty
                    ? c.getsBack
                    : const Color(0xFFE08A9C),
                trackColor: Colors.white.withValues(alpha: 0.14),
                height: 6,
              ),
              const SizedBox(height: 8),
              Text(
                self == null || bundle.expenses.isEmpty
                    ? 'Add your first bill to start splitting'
                    : (selfBalance > 0
                        ? '${self.displayName} gets back ${currency.format(selfBalance)}'
                        : (selfBalance < 0
                            ? '${self.displayName} owes ${currency.format(-selfBalance)}'
                            : '${self.displayName} is all squared up')),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTypography.bodyFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: c.onSurfaceElevated.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (bundle.expenses.isEmpty)
          EmptyStateView(
            icon: Icons.receipt_long_rounded,
            title: 'No expenses yet',
            message:
                'Add your first bill for ${bundle.trip.name} to split with friends.',
            actionLabel: 'Add Expense',
            actionIcon: Icons.add_rounded,
            onAction: onAddExpense,
          )
        else
          ...sortedDays.expand((dayKey) {
            final items = dayGroups[dayKey]!;
            final dayTotal = items.fold<int>(0, (s, e) => s + e.amountPaise);
            return <Widget>[
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        DateFormatters.dayHeader(
                          DateFormatters.parseDayKey(dayKey),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: c.onSurfaceMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        currency.format(dayTotal),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: AppTypography.amountSm(c.onSurfaceMuted)
                            .copyWith(fontSize: 15),
                      ),
                    ),
                  ],
                ),
              ),
              ...items.map(
                (expense) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
                  child: _ExpenseCard(
                    bundle: bundle,
                    expense: expense,
                    selfId: self?.id,
                    onTap: () => onOpenExpense(expense),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ];
          }),
      ],
    );
  }
}

class _ExpenseCard extends StatelessWidget {
  const _ExpenseCard({
    required this.bundle,
    required this.expense,
    required this.selfId,
    required this.onTap,
  });

  final TripBundle bundle;
  final ExpenseRecord expense;
  final String? selfId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final currency = bundle.trip.currency;

    final String payerLabel;
    if (expense.payers.length == 1) {
      payerLabel =
          bundle.memberById(expense.payers.first.memberId)?.name ?? 'Member';
    } else {
      payerLabel = '${expense.payers.length} payers';
    }

    final String splitLabel;
    if (expense.splits.length == bundle.members.length &&
        expense.splitType.id == 'equal') {
      splitLabel = 'All ${bundle.members.length} equally';
    } else {
      splitLabel = expense.splits
          .take(3)
          .map((s) => bundle.memberById(s.memberId)?.name ?? '?')
          .join(', ');
    }

    // Compute self delta for this expense.
    var selfPaid = 0;
    var selfShare = 0;
    var selfInvolved = false;
    if (selfId != null) {
      for (final p in expense.payers) {
        if (p.memberId == selfId) {
          selfPaid += p.paidPaise;
          selfInvolved = true;
        }
      }
      for (final s in expense.splits) {
        if (s.memberId == selfId) {
          selfShare += s.sharePaise;
          if (s.sharePaise > 0) selfInvolved = true;
        }
      }
    }
    final selfDelta = selfPaid - selfShare;

    final String statusText;
    final Color statusColor;
    if (!selfInvolved) {
      statusText = 'Not involved';
      statusColor = c.onSurfaceMuted;
    } else if (selfDelta > 0) {
      statusText = 'You lent ${currency.format(selfDelta)}';
      statusColor = c.getsBack;
    } else if (selfDelta < 0) {
      statusText = 'You owe ${currency.format(-selfDelta)}';
      statusColor = c.owes;
    } else {
      statusText = 'Even';
      statusColor = c.onSurfaceMuted;
    }

    return SquircleCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: <Widget>[
          CategoryIconTile(category: expense.category, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  expense.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  'Paid by $payerLabel · $splitLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                currency.format(expense.amountPaise),
                style: AppTypography.amountSm(c.primaryLight),
              ),
              const SizedBox(height: 2),
              Text(
                statusText,
                style: TextStyle(
                  fontFamily: AppTypography.bodyFamily,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: statusColor,
                  fontFeatures: AppTypography.tabularNums,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

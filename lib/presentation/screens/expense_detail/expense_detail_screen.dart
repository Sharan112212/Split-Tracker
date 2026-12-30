import 'package:material_ui/material_ui.dart';

import '../../../core/money/money_input.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../data/repositories/trip_repository.dart';
import '../../../domain/models/enums.dart';
import '../../../domain/models/trip_models.dart';
import '../../widgets/category_tile.dart';
import '../../widgets/confirm_delete_sheet.dart';
import '../../widgets/member_avatar.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/squircle_card.dart';
import '../add_expense/add_expense_screen.dart';

/// Expense breakdown screen showing payers, individual shares, Edit & Delete.
class ExpenseDetailScreen extends StatelessWidget {
  const ExpenseDetailScreen({
    super.key,
    required this.tripId,
    required this.expenseId,
    required this.tripRepository,
  });

  final String tripId;
  final String expenseId;
  final TripRepository tripRepository;

  Future<void> _edit(
    BuildContext context,
    TripBundle bundle,
    ExpenseRecord expense,
  ) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AddExpenseScreen(
          bundle: bundle,
          tripRepository: tripRepository,
          editingExpense: expense,
        ),
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    TripBundle bundle,
    ExpenseRecord expense,
  ) async {
    final confirmed = await showConfirmDeleteSheet(
      context: context,
      title: 'Delete "${expense.title}"?',
      message:
          'This removes the ${bundle.trip.currency.format(expense.amountPaise)} expense '
          'and updates balances for all ${bundle.members.length} members.',
    );
    if (!confirmed || !context.mounted) return;
    await tripRepository.deleteExpense(expense.id);
    if (!context.mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<TripBundle?>(
          stream: tripRepository.watchTripBundle(tripId),
          builder: (context, snapshot) {
            final bundle = snapshot.data;
            if (bundle == null) {
              return const Center(child: CircularProgressIndicator());
            }
            ExpenseRecord? expense;
            for (final e in bundle.expenses) {
              if (e.id == expenseId) {
                expense = e;
                break;
              }
            }
            if (expense == null) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      'Expense removed',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PillButton(
                      label: 'Go back',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              );
            }

            final currentExpense = expense;
            final currency = bundle.trip.currency;
            final splitCount = currentExpense.splits.length;
            final perPerson = splitCount > 0
                ? currentExpense.amountPaise ~/ splitCount
                : 0;

            return Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageMargin,
                    AppSpacing.lg,
                    AppSpacing.pageMargin,
                    AppSpacing.md,
                  ),
                  child: ScreenHeader(
                    title: 'Expense Detail',
                    subtitle:
                        '${bundle.trip.name} · ${DateFormatters.dayHeader(currentExpense.expenseDate)}',
                    onBack: () => Navigator.of(context).pop(),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageMargin,
                      0,
                      AppSpacing.pageMargin,
                      AppSpacing.lg,
                    ),
                    children: <Widget>[
                      HeroBalanceCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                CategoryIconTile(
                                  category: currentExpense.category,
                                  size: 46,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        currentExpense.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: AppTypography.bodyFamily,
                                          fontSize: 19,
                                          fontWeight: FontWeight.w700,
                                          color: c.onSurfaceElevated,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${currentExpense.category.label} · ${DateFormatters.fullDayDate(currentExpense.expenseDate)}',
                                        style: TextStyle(
                                          fontFamily: AppTypography.bodyFamily,
                                          fontSize: 12,
                                          color: c.onSurfaceElevated
                                              .withValues(alpha: 0.78),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: <Widget>[
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      currency.format(currentExpense.amountPaise),
                                      style: AppTypography.displayLg(
                                        c.onSurfaceElevated,
                                      ),
                                    ),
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
                                        currentExpense.splitType ==
                                                SplitType.equal
                                            ? 'Per person'
                                            : 'Avg share',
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
                                        currency.format(perPerson),
                                        style: AppTypography.displayMdMobile(
                                          c.isDark
                                              ? c.onSurface
                                              : const Color(0xFF1C1C1C),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'Paid by',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: c.onSurfaceMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SquircleCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Column(
                          children: currentExpense.payers.map((p) {
                            final m = bundle.memberById(p.memberId);
                            final name = m?.displayName ?? 'Member';
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                children: <Widget>[
                                  MemberAvatar(
                                    name: m?.name ?? '?',
                                    colorIndex: m?.colorIndex ?? 0,
                                    size: 36,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                  ),
                                  Text(
                                    currency.format(p.paidPaise),
                                    style: AppTypography.displayMdMobile(
                                      c.getsBack,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(growable: false),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: <Widget>[
                          Text(
                            'Split ${currentExpense.splitType.label.toLowerCase()} · $splitCount ${splitCount == 1 ? 'person' : 'people'}',
                            style:
                                Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: c.onSurfaceMuted,
                            ),
                          ),
                          const Spacer(),
                          if (currentExpense.splitType == SplitType.equal)
                            Text(
                              '${currency.format(perPerson)} each',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SquircleCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        child: Column(
                          children: currentExpense.splits.map((s) {
                            final m = bundle.memberById(s.memberId);
                            final sub = switch (currentExpense.splitType) {
                              SplitType.equal => 'Equal share',
                              SplitType.exact => 'Exact amount',
                              SplitType.percent =>
                                MoneyInput.formatPercent(s.rawInput ?? 0),
                              SplitType.shares =>
                                '${s.rawInput ?? 0} ${(s.rawInput ?? 0) == 1 ? 'share' : 'shares'}',
                            };
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: <Widget>[
                                  MemberAvatar(
                                    name: m?.name ?? '?',
                                    colorIndex: m?.colorIndex ?? 0,
                                    size: 34,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          m?.displayName ?? 'Member',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                        Text(
                                          sub,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    currency.format(s.sharePaise),
                                    style: AppTypography.amountSm(c.onSurface),
                                  ),
                                ],
                              ),
                            );
                          }).toList(growable: false),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageMargin,
                    AppSpacing.sm,
                    AppSpacing.pageMargin,
                    AppSpacing.md,
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: PillButton(
                          label: 'Edit',
                          icon: Icons.edit_rounded,
                          expand: true,
                          onPressed: () => _edit(context, bundle, currentExpense),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm + 4),
                      Expanded(
                        child: PillButton(
                          label: 'Delete',
                          icon: Icons.delete_rounded,
                          variant: PillButtonVariant.secondary,
                          expand: true,
                          onPressed: () =>
                              _delete(context, bundle, currentExpense),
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

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/logic/balance_calculator.dart';
import '../../../domain/models/balance_models.dart';
import '../../../domain/models/trip_models.dart';
import '../../widgets/animated_amount.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/frosted_bottom_bar.dart';
import '../../widgets/member_avatar.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/squircle_card.dart';
import '../../widgets/summary_charts.dart';

/// Balances tab inside [TripShellScreen].
class BalancesTab extends StatelessWidget {
  const BalancesTab({
    super.key,
    required this.bundle,
    required this.onOpenMember,
    this.onUndoSettlement,
  });

  final TripBundle bundle;
  final ValueChanged<MemberRecord> onOpenMember;
  final ValueChanged<SettlementRecord>? onUndoSettlement;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final currency = bundle.trip.currency;
    final balances = BalanceCalculator.calculateBalances(bundle);
    final suggestions = BalanceCalculator.suggestSettlements(balances);
    final self = bundle.selfMember;
    final selfNet = self == null
        ? 0
        : balances
            .firstWhere(
              (b) => b.member.id == self.id,
              orElse: () => balances.first,
            )
            .netPaise;

    final settledCount = balances.where((b) => b.isSettled).length;
    final owedCount = balances.where((b) => b.owes).length;
    final maxAbsNet = balances.fold<int>(
      1,
      (m, b) => math.max(m, b.netPaise.abs()),
    );

    final sortedBalances = List<MemberBalance>.from(balances)
      ..sort((a, b) {
        if (a.member.id == self?.id) return -1;
        if (b.member.id == self?.id) return 1;
        return a.netPaise.compareTo(b.netPaise);
      });

    final allSettled =
        bundle.expenses.isNotEmpty && BalanceCalculator.isAllSettled(balances);
    final paidSettlements =
        bundle.settlements.where((s) => s.isPaid).toList(growable: false);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        0,
        AppSpacing.pageMargin,
        FrostedBottomBar.listBottomPadding(
          context,
          hasFloatingButton: true,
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
                          selfNet > 0
                              ? 'You get back'
                              : (selfNet < 0 ? 'You owe' : 'Your balance'),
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
                            amountPaise: selfNet,
                            currency: currency,
                            showSign: true,
                            style: AppTypography.displayLg(
                              selfNet > 0
                                  ? c.getsBack
                                  : (selfNet < 0
                                      ? c.owes
                                      : c.onSurfaceElevated),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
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
                          'Transfers',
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
                          '${suggestions.length}',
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
              const SizedBox(height: 24),
              AppProgressBar(
                value: balances.isEmpty ? 0 : settledCount / balances.length,
                color: c.getsBack,
                trackColor: Colors.white.withValues(alpha: 0.14),
                height: 6,
              ),
              const SizedBox(height: 8),
              Text(
                '$settledCount settled · $owedCount owe',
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
        if (allSettled) ...<Widget>[
          EmptyStateView(
            icon: Icons.verified_rounded,
            iconBackground: c.getsBack.withValues(alpha: c.isDark ? 0.18 : 0.14),
            iconColor: c.getsBack,
            title: 'Everyone is settled!',
            message:
                'All ${currency.format(bundle.totalSpentPaise)} in ${bundle.trip.name} is balanced. ${currency.format(0)} owed.',
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Group balances',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                'Total ${currency.format(bundle.totalSpentPaise)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontFeatures: AppTypography.tabularNums,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm + 4),
        ...sortedBalances.map((b) {
          final color = b.getsBack
              ? c.getsBack
              : (b.owes ? c.owes : c.onSurfaceMuted);
          final label = b.getsBack
              ? 'Gets back'
              : (b.owes ? 'Owes' : 'Settled');
          final ratio = b.isSettled ? 0.0 : b.netPaise.abs() / maxAbsNet;

          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
            child: SquircleCard(
              onTap: () => onOpenMember(b.member),
              padding: const EdgeInsets.all(14),
              child: Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      MemberAvatar(
                        name: b.member.name,
                        colorIndex: b.member.colorIndex,
                        size: 38,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              b.member.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 1),
                            Row(
                              children: <Widget>[
                                if (b.isSettled) ...<Widget>[
                                  Icon(
                                    Icons.check_circle_rounded,
                                    size: 13,
                                    color: c.getsBack,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Flexible(
                                  child: Text(
                                    label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: AppTypography.bodyFamily,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: b.isSettled
                                          ? c.getsBack
                                          : c.onSurfaceMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        currency.format(b.netPaise, showSign: !b.isSettled),
                        style: AppTypography.displayMdMobile(color),
                      ),
                    ],
                  ),
                  if (!b.isSettled) ...<Widget>[
                    const SizedBox(height: 10),
                    AppProgressBar(
                      value: ratio,
                      color: color,
                      height: 5,
                    ),
                  ],
                ],
              ),
            ),
          );
        }),
        if (paidSettlements.isNotEmpty && onUndoSettlement != null) ...<Widget>[
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Settled payments',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm + 4),
          ...paidSettlements.map((st) {
            final from = bundle.memberById(st.fromMemberId)?.name ?? 'Member';
            final to = bundle.memberById(st.toMemberId)?.name ?? 'Member';
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
              child: SquircleCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: c.getsBack
                            .withValues(alpha: c.isDark ? 0.16 : 0.12),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: c.getsBack,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '$from paid $to',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            currency.format(st.amountPaise),
                            style: AppTypography.amountSm(c.getsBack)
                                .copyWith(fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    PillButton(
                      label: 'Undo',
                      icon: Icons.undo_rounded,
                      variant: PillButtonVariant.secondary,
                      compact: true,
                      onPressed: () => onUndoSettlement!(st),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}

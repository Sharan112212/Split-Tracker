import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/repositories/trip_repository.dart';
import '../../../domain/logic/balance_calculator.dart';
import '../../../domain/models/trip_models.dart';
import '../../widgets/animated_amount.dart';
import '../../widgets/category_tile.dart';
import '../../widgets/member_avatar.dart';
import '../../widgets/member_dialogs.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/squircle_card.dart';
import '../expense_detail/expense_detail_screen.dart';
import '../settle_up/settle_up_screen.dart';

/// Individual member breakdown with expenses, rename, guarded remove, and settle action.
class MemberDetailScreen extends StatelessWidget {
  const MemberDetailScreen({
    super.key,
    required this.tripId,
    required this.memberId,
    required this.tripRepository,
  });

  final String tripId;
  final String memberId;
  final TripRepository tripRepository;

  Future<void> _rename(BuildContext context, MemberRecord member) async {
    final updated = await showRenameMemberSheet(
      context: context,
      currentName: member.name,
    );
    if (updated == null || updated == member.name || !context.mounted) return;
    await tripRepository.renameMember(memberId: member.id, newName: updated);
  }

  Future<void> _remove(BuildContext context, MemberRecord member) async {
    try {
      await tripRepository.deleteMember(member.id);
      if (!context.mounted) return;
      Navigator.of(context).pop();
    } on MemberDeletionBlockedException catch (e) {
      if (!context.mounted) return;
      await showInfoAlertSheet(
        context: context,
        title: 'Can\'t remove ${member.name}',
        message: e.message,
        icon: Icons.block_rounded,
      );
    }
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
            final member = bundle.memberById(memberId);
            if (member == null) {
              return Center(
                child: PillButton(
                  label: 'Go back',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              );
            }

            final currency = bundle.trip.currency;
            final balances = BalanceCalculator.calculateBalances(bundle);
            final memberBalance =
                balances.firstWhere((b) => b.member.id == member.id);

            final memberExpenses = bundle.expenses.where((e) {
              final isPayer = e.payers.any((p) => p.memberId == member.id);
              final isSplit = e.splits.any((s) => s.memberId == member.id);
              return isPayer || isSplit;
            }).toList(growable: false);

            final statusHeadline = memberBalance.getsBack
                ? '${member.name} gets back'
                : (memberBalance.owes
                    ? '${member.name} owes'
                    : '${member.name} is settled');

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
                    title: member.name,
                    subtitle: '${bundle.trip.name} · Member breakdown',
                    onBack: () => Navigator.of(context).pop(),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        CircleIconButton(
                          icon: Icons.edit_rounded,
                          tooltip: 'Rename member',
                          onPressed: () => _rename(context, member),
                        ),
                        const SizedBox(width: 8),
                        CircleIconButton(
                          icon: Icons.person_remove_rounded,
                          tooltip: 'Remove member',
                          onPressed: () => _remove(context, member),
                        ),
                      ],
                    ),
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
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        statusHeadline,
                                        style: TextStyle(
                                          fontFamily: AppTypography.bodyFamily,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: c.onSurfaceElevated
                                              .withValues(alpha: 0.8),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: AnimatedAmount(
                                          amountPaise:
                                              memberBalance.netPaise.abs(),
                                          currency: currency,
                                          style: AppTypography.displayLg(
                                            memberBalance.getsBack
                                                ? c.getsBack
                                                : (memberBalance.owes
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
                                        'Expenses',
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
                                        '${memberBalance.expenseCount}',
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
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: _MiniStatPill(
                                    label: 'Total paid',
                                    value: currency
                                        .format(memberBalance.totalPaidPaise),
                                    valueColor: c.getsBack,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm + 4),
                                Expanded(
                                  child: _MiniStatPill(
                                    label: 'Total share',
                                    value: currency
                                        .format(memberBalance.totalSharePaise),
                                    valueColor: c.isDark
                                        ? c.primaryLight
                                        : c.accent,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: <Widget>[
                          Text(
                            'Part of ${memberExpenses.length} ${memberExpenses.length == 1 ? 'expense' : 'expenses'}',
                            style:
                                Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: c.onSurfaceMuted,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Share ${currency.format(memberBalance.totalSharePaise)}',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm + 2),
                      if (memberExpenses.isEmpty)
                        SquircleCard(
                          child: Row(
                            children: <Widget>[
                              MemberAvatar(
                                name: member.name,
                                colorIndex: member.colorIndex,
                                size: 36,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  '${member.name} hasn\'t appeared in any expenses yet.',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        ...memberExpenses.map((e) {
                          final paid = e.payers
                              .where((p) => p.memberId == member.id)
                              .fold<int>(0, (s, p) => s + p.paidPaise);
                          final share = e.splits
                              .where((s) => s.memberId == member.id)
                              .fold<int>(0, (s, x) => s + x.sharePaise);
                          final payerLabel = e.payers.length == 1
                              ? (bundle
                                      .memberById(e.payers.first.memberId)
                                      ?.name ??
                                  'Member')
                              : '${e.payers.length} payers';
                          return Padding(
                            padding:
                                const EdgeInsets.only(bottom: AppSpacing.sm + 2),
                            child: SquircleCard(
                              onTap: () => Navigator.of(context).push<void>(
                                MaterialPageRoute<void>(
                                  builder: (_) => ExpenseDetailScreen(
                                    tripId: tripId,
                                    expenseId: e.id,
                                    tripRepository: tripRepository,
                                  ),
                                ),
                              ),
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: <Widget>[
                                  CategoryIconTile(category: e.category, size: 42),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          e.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                        Text(
                                          'Paid by $payerLabel · Total ${currency.format(e.amountPaise)}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: <Widget>[
                                      Text(
                                        currency.format(share),
                                        style: AppTypography.amountSm(
                                          paid > 0 ? c.getsBack : c.owes,
                                        ),
                                      ),
                                      Text(
                                        paid > 0
                                            ? 'Paid ${currency.format(paid)}'
                                            : 'Share',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
                if (!memberBalance.isSettled)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageMargin,
                      AppSpacing.sm,
                      AppSpacing.pageMargin,
                      AppSpacing.md,
                    ),
                    child: PillButton(
                      label:
                          'Settle ${currency.format(memberBalance.netPaise.abs())}',
                      icon: Icons.handshake_rounded,
                      expand: true,
                      onPressed: () => Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => SettleUpScreen(
                            tripId: tripId,
                            tripRepository: tripRepository,
                          ),
                        ),
                      ),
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

class _MiniStatPill extends StatelessWidget {
  const _MiniStatPill({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: ShapeDecoration(
        color: c.heroKpiPillFill,
        shape: AppShapes.superellipse(
          AppRadii.md,
          side: BorderSide(color: c.heroKpiPillBorder),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: TextStyle(
              fontFamily: AppTypography.bodyFamily,
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: c.isDark ? c.onSurfaceMuted : const Color(0xFF625858),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTypography.displayMdMobile(valueColor),
            ),
          ),
        ],
      ),
    );
  }
}

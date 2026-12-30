import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/repositories/trip_repository.dart';
import '../../../domain/logic/balance_calculator.dart';
import '../../../domain/models/balance_models.dart';
import '../../../domain/models/trip_models.dart';
import '../../widgets/animated_amount.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/member_avatar.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/squircle_card.dart';
import '../../widgets/summary_charts.dart';

/// Offline settlement screen showing suggested minimal transfers,
/// "Mark as paid", and "Undo" for recorded payments.
class SettleUpScreen extends StatelessWidget {
  const SettleUpScreen({
    super.key,
    required this.tripId,
    required this.tripRepository,
  });

  final String tripId;
  final TripRepository tripRepository;

  Future<void> _markPaid(
    BuildContext context,
    TripBundle bundle,
    SettlementSuggestion suggestion,
  ) async {
    final recorded = await tripRepository.recordSettlement(
      tripId: bundle.trip.id,
      fromMemberId: suggestion.fromMember.id,
      toMemberId: suggestion.toMember.id,
      amountPaise: suggestion.amountPaise,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Marked ${bundle.trip.currency.format(recorded.amountPaise)} paid',
        ),
        action: SnackBarAction(
          label: 'Undo',
          textColor: context.colors.primaryLight,
          onPressed: () => tripRepository.deleteSettlement(recorded.id),
        ),
      ),
    );
  }

  Future<void> _undoSettlement(
    BuildContext context,
    SettlementRecord settlement,
  ) async {
    await tripRepository.deleteSettlement(settlement.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Payment undone. Balances updated.')),
    );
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

            final currency = bundle.trip.currency;
            final balances = BalanceCalculator.calculateBalances(bundle);
            final suggestions = BalanceCalculator.suggestSettlements(balances);
            final remaining = BalanceCalculator.totalRemainingToSettle(balances);
            final paidSettlements =
                bundle.settlements.where((s) => s.isPaid).toList();
            final totalSteps = paidSettlements.length + suggestions.length;
            final progress =
                totalSteps == 0 ? 1.0 : paidSettlements.length / totalSteps;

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
                    title: 'Settle Up',
                    subtitle: '${bundle.trip.name} · Offline settlement',
                    onBack: () => Navigator.of(context).pop(),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageMargin,
                      0,
                      AppSpacing.pageMargin,
                      AppSpacing.xl,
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
                                        'Remaining to settle',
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
                                          amountPaise: remaining,
                                          currency: currency,
                                          style: AppTypography.displayLg(
                                            remaining == 0
                                                ? c.getsBack
                                                : c.onSurfaceElevated,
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
                                        'Settled',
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
                                        '${paidSettlements.length} / $totalSteps',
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
                            AppProgressBar(
                              value: progress,
                              color: c.getsBack,
                              trackColor: Colors.white.withValues(alpha: 0.14),
                              height: 6,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      if (suggestions.isEmpty)
                        EmptyStateView(
                          icon: Icons.verified_rounded,
                          iconBackground:
                              c.getsBack.withValues(alpha: c.isDark ? 0.18 : 0.14),
                          iconColor: c.getsBack,
                          title: 'Everyone is settled!',
                          message:
                              'All ${currency.format(bundle.totalSpentPaise)} in ${bundle.trip.name} is balanced. ${currency.format(0)} owed.',
                        )
                      else ...<Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                'Suggested payments',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              'Tap when paid',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm + 4),
                        ...suggestions.map(
                          (s) => Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.md),
                            child: SquircleCard(
                              child: Column(
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      AvatarStack(
                                        maxVisible: 2,
                                        size: 32,
                                        overlap: 9,
                                        ringColor: c.surfaceRaised,
                                        members: <AvatarMemberData>[
                                          AvatarMemberData(
                                            name: s.fromMember.name,
                                            colorIndex: s.fromMember.colorIndex,
                                          ),
                                          AvatarMemberData(
                                            name: s.toMember.name,
                                            colorIndex: s.toMember.colorIndex,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(
                                              '${s.fromMember.name} pays ${s.toMember.name}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium,
                                            ),
                                            const SizedBox(height: 1),
                                            Text(
                                              'Minimum transfer settlement',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .labelSmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        currency.format(s.amountPaise),
                                        style: AppTypography.displayMdMobile(
                                          c.primaryLight,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  PillButton(
                                    label: 'Mark as paid',
                                    icon: Icons.check_circle_outline_rounded,
                                    expand: true,
                                    compact: true,
                                    onPressed: () => _markPaid(context, bundle, s),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (paidSettlements.isNotEmpty) ...<Widget>[
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Settled payments',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.sm + 4),
                        ...paidSettlements.map((st) {
                          final from =
                              bundle.memberById(st.fromMemberId)?.name ?? 'Member';
                          final to =
                              bundle.memberById(st.toMemberId)?.name ?? 'Member';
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          '$from paid $to',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                        Text(
                                          currency.format(st.amountPaise),
                                          style: AppTypography.amountSm(c.getsBack)
                                              .copyWith(fontSize: 16),
                                        ),
                                      ],
                                    ),
                                  ),
                                  PillButton(
                                    label: 'Undo',
                                    icon: Icons.undo_rounded,
                                    variant: PillButtonVariant.secondary,
                                    compact: true,
                                    onPressed: () => _undoSettlement(context, st),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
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

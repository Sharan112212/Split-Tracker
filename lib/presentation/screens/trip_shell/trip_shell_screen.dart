import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shapes.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../data/repositories/trip_repository.dart';
import '../../../domain/models/trip_models.dart';
import '../../controllers/app_settings_controller.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/frosted_bottom_bar.dart';
import '../../widgets/member_avatar.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/screen_header.dart';
import '../add_expense/add_expense_screen.dart';
import '../create_trip/create_trip_screen.dart';
import '../expense_detail/expense_detail_screen.dart';
import '../member_detail/member_detail_screen.dart';
import '../settle_up/settle_up_screen.dart';
import 'balances_tab.dart';
import 'expenses_tab.dart';
import 'summary_tab.dart';

/// Main Trip container with floating matte frosted glass bottom bar and
/// animated tab transitions across Expenses, Balances, and Summary.
class TripShellScreen extends StatefulWidget {
  const TripShellScreen({
    super.key,
    required this.tripId,
    required this.tripRepository,
    required this.settingsController,
  });

  final String tripId;
  final TripRepository tripRepository;
  final AppSettingsController settingsController;

  @override
  State<TripShellScreen> createState() => _TripShellScreenState();
}

class _TripShellScreenState extends State<TripShellScreen> {
  int _tabIndex = 0;
  late Stream<TripBundle?> _bundleStream;

  @override
  void initState() {
    super.initState();
    _bundleStream = widget.tripRepository.watchTripBundle(widget.tripId);
  }

  @override
  void didUpdateWidget(covariant TripShellScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tripId != widget.tripId ||
        oldWidget.tripRepository != widget.tripRepository) {
      _bundleStream = widget.tripRepository.watchTripBundle(widget.tripId);
    }
  }

  Future<void> _openAddExpense(TripBundle bundle) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AddExpenseScreen(
          bundle: bundle,
          tripRepository: widget.tripRepository,
        ),
      ),
    );
  }

  Future<void> _openEditTrip(TripBundle bundle) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CreateTripScreen(
          tripRepository: widget.tripRepository,
          defaultCurrency: widget.settingsController.defaultCurrency,
          editingTripId: bundle.trip.id,
        ),
      ),
    );
  }

  Future<void> _openExpenseDetail(ExpenseRecord expense) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ExpenseDetailScreen(
          tripId: widget.tripId,
          expenseId: expense.id,
          tripRepository: widget.tripRepository,
        ),
      ),
    );
  }

  Future<void> _openMemberDetail(MemberRecord member) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => MemberDetailScreen(
          tripId: widget.tripId,
          memberId: member.id,
          tripRepository: widget.tripRepository,
        ),
      ),
    );
  }

  Future<void> _openSettleUp() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SettleUpScreen(
          tripId: widget.tripId,
          tripRepository: widget.tripRepository,
        ),
      ),
    );
  }

  Future<void> _undoSettlement(SettlementRecord settlement) async {
    await widget.tripRepository.deleteSettlement(settlement.id);
    if (!mounted) return;
    showAppSnackBar(context, message: 'Payment undone. Balances updated.');
  }

  void _selectTab(int index) {
    if (_tabIndex == index) return;
    dismissAppSnackBars(context);
    setState(() => _tabIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return PopScope(
      canPop: _tabIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        // Android back button returns from Balances/Summary to Expenses first.
        if (!didPop && _tabIndex != 0) {
          dismissAppSnackBars(context);
          setState(() => _tabIndex = 0);
        }
      },
      child: StreamBuilder<TripBundle?>(
        stream: _bundleStream,
        builder: (context, snapshot) {
          final bundle = snapshot.data;
          if (bundle == null) {
            return Scaffold(
              body: SafeArea(
                child: snapshot.connectionState == ConnectionState.waiting
                    ? const Center(child: CircularProgressIndicator())
                    : Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Text('Trip not found'),
                            const SizedBox(height: AppSpacing.md),
                            PillButton(
                              label: 'Back to trips',
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ],
                        ),
                      ),
              ),
            );
          }

          final subtitle = switch (_tabIndex) {
            2 =>
              '${DateFormatters.tripRange(bundle.trip.startDate, bundle.trip.endDate, showYear: false)} · Trip summary',
            _ =>
              '${DateFormatters.tripRange(bundle.trip.startDate, bundle.trip.endDate, showYear: false)} · ${bundle.members.length} ${bundle.members.length == 1 ? 'friend' : 'friends'}',
          };

          final tabContent = switch (_tabIndex) {
            0 => ExpensesTab(
                key: const ValueKey<String>('tab-expenses'),
                bundle: bundle,
                onAddExpense: () => _openAddExpense(bundle),
                onOpenExpense: _openExpenseDetail,
              ),
            1 => BalancesTab(
                key: const ValueKey<String>('tab-balances'),
                bundle: bundle,
                onOpenMember: _openMemberDetail,
                onUndoSettlement: _undoSettlement,
              ),
            _ => SummaryTab(
                key: const ValueKey<String>('tab-summary'),
                bundle: bundle,
                onAddExpense: () => _openAddExpense(bundle),
              ),
          };

          final showActionFab =
              (_tabIndex == 0 && bundle.expenses.isNotEmpty) || _tabIndex == 1;

          return Scaffold(
            extendBody: true,
            body: SafeArea(
              bottom: false,
              child: Stack(
                children: <Widget>[
                  Column(
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.pageMargin,
                          AppSpacing.lg,
                          AppSpacing.pageMargin,
                          AppSpacing.md,
                        ),
                        child: ScreenHeader(
                          title: bundle.trip.name,
                          subtitle: subtitle,
                          onBack: () => Navigator.of(context).pop(),
                          trailing: GestureDetector(
                            onTap: () => _openEditTrip(bundle),
                            child: Semantics(
                              button: true,
                              label: 'Edit trip and members',
                              child: AvatarStack(
                                maxVisible: 3,
                                size: 28,
                                overlap: 8,
                                ringColor: c.surface,
                                members: bundle.members
                                    .map(
                                      (m) => AvatarMemberData(
                                        name: m.name,
                                        colorIndex: m.colorIndex,
                                      ),
                                    )
                                    .toList(growable: false),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: AppMotion.effective(
                            context,
                            AppMotion.surfaceEnter,
                          ),
                          switchInCurve: AppMotion.enterCurve,
                          switchOutCurve: AppMotion.exitCurve,
                          child: tabContent,
                        ),
                      ),
                    ],
                  ),
                  if (showActionFab)
                    Positioned(
                      right: AppSpacing.pageMargin,
                      bottom: FrostedBottomBar.fabBottomOffset(
                        context,
                        gap: 16,
                      ),
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          shape: AppShapes.pill(),
                          shadows: <BoxShadow>[
                            BoxShadow(
                              color: c.primaryGlow,
                              blurRadius: 20,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: _tabIndex == 0
                            ? PillButton(
                                label: 'Add Expense',
                                icon: Icons.add_rounded,
                                onPressed: () => _openAddExpense(bundle),
                              )
                            : PillButton(
                                label: 'Settle Up',
                                icon: Icons.handshake_rounded,
                                onPressed: _openSettleUp,
                              ),
                      ),
                    ),
                ],
              ),
            ),
            bottomNavigationBar: FrostedBottomBar(
              currentIndex: _tabIndex,
              onTap: _selectTab,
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
        },
      ),
    );
  }
}

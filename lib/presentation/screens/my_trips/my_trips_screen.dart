import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../data/repositories/backup_repository.dart';
import '../../../data/repositories/trip_repository.dart';
import '../../../domain/models/trip_models.dart';
import '../../../services/backup_service.dart';
import '../../controllers/app_settings_controller.dart';
import '../../widgets/animated_amount.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/confirm_delete_sheet.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/hero_wave_painter.dart';
import '../../widgets/member_avatar.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/squircle_card.dart';
import '../../widgets/summary_charts.dart';
import '../create_trip/create_trip_screen.dart';
import '../settings_backup/settings_backup_screen.dart';
import '../trip_shell/trip_shell_screen.dart';

/// Home screen listing all offline trips (starts completely empty).
class MyTripsScreen extends StatefulWidget {
  const MyTripsScreen({
    super.key,
    required this.tripRepository,
    required this.settingsController,
    this.backupRepository,
    this.backupService,
  });

  final TripRepository tripRepository;
  final AppSettingsController settingsController;
  final BackupRepository? backupRepository;
  final BackupService? backupService;

  @override
  State<MyTripsScreen> createState() => _MyTripsScreenState();
}

class _MyTripsScreenState extends State<MyTripsScreen> {
  late Stream<List<TripOverview>> _tripsStream;

  @override
  void initState() {
    super.initState();
    _tripsStream = widget.tripRepository.watchTripOverviews();
  }

  @override
  void didUpdateWidget(covariant MyTripsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tripRepository != widget.tripRepository) {
      _tripsStream = widget.tripRepository.watchTripOverviews();
    }
  }

  TripRepository get tripRepository => widget.tripRepository;
  AppSettingsController get settingsController => widget.settingsController;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: StreamBuilder<List<TripOverview>>(
          stream: _tripsStream,
          builder: (context, snapshot) {
            final trips = snapshot.data ?? const <TripOverview>[];
            final loading =
                snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData;

            return Stack(
              children: <Widget>[
                CustomScrollView(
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
                      sliver: SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm + 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              Text(
                                'My Trips',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                trips.length == 1
                                    ? '1 trip'
                                    : '${trips.length} trips',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (loading)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (trips.isEmpty)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.pageMargin,
                          AppSpacing.sm,
                          AppSpacing.pageMargin,
                          120,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: EmptyStateView(
                            icon: Icons.luggage_rounded,
                            title: 'No trips yet',
                            message:
                                'Start a trip to track shared stays, food, and rides offline.',
                            actionLabel: 'Create Trip',
                            actionIcon: Icons.add_rounded,
                            onAction: () => _openCreateTrip(context),
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.pageMargin,
                          0,
                          AppSpacing.pageMargin,
                          (MediaQuery.paddingOf(context).bottom > 0
                                  ? MediaQuery.paddingOf(context).bottom + 8
                                  : AppSpacing.md) +
                              52 +
                              24,
                        ),
                        sliver: SliverList.separated(
                          itemCount: trips.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.md),
                          itemBuilder: (context, index) {
                            final overview = trips[index];
                            return _TripCard(
                              overview: overview,
                              index: index,
                              onTap: () => _openTrip(context, overview.trip.id),
                              onEdit: () => _openEditTrip(context, overview.trip.id),
                              onDelete: () => _confirmDeleteTrip(context, overview),
                            );
                          },
                        ),
                      ),
                  ],
                ),
                if (trips.isNotEmpty)
                  Positioned(
                    right: AppSpacing.pageMargin,
                    bottom: MediaQuery.paddingOf(context).bottom > 0
                        ? MediaQuery.paddingOf(context).bottom + 8
                        : AppSpacing.md,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        shape: AppShapes.pill(),
                        shadows: <BoxShadow>[
                          BoxShadow(
                            color: c.primaryGlow,
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: PillButton(
                        label: 'New Trip',
                        icon: Icons.add_rounded,
                        onPressed: () => _openCreateTrip(context),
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
          child: const Icon(
            Icons.luggage_rounded,
            size: 22,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: AppSpacing.sm + 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'TripSplit',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              Text(
                'Offline travel ledger',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        if (MediaQuery.textScalerOf(context).scale(14) / 14 < 1.3) ...<Widget>[
          const AppChip(
            label: 'On device',
            icon: Icons.offline_pin_rounded,
            compact: true,
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        CircleIconButton(
          icon: Icons.settings_rounded,
          tooltip: 'Settings & Backup',
          onPressed: () => _openSettings(context),
        ),
      ],
    );
  }

  Future<void> _openCreateTrip(BuildContext context) async {
    final createdId = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => CreateTripScreen(
          tripRepository: tripRepository,
          defaultCurrency: settingsController.defaultCurrency,
        ),
      ),
    );
    if (createdId != null && context.mounted) {
      await _openTrip(context, createdId);
    }
  }

  Future<void> _openEditTrip(BuildContext context, String tripId) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CreateTripScreen(
          tripRepository: tripRepository,
          defaultCurrency: settingsController.defaultCurrency,
          editingTripId: tripId,
        ),
      ),
    );
  }

  Future<void> _openTrip(BuildContext context, String tripId) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => TripShellScreen(
          tripId: tripId,
          tripRepository: tripRepository,
          settingsController: settingsController,
        ),
      ),
    );
  }

  Future<void> _openSettings(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SettingsBackupScreen(
          settingsController: settingsController,
          backupRepository: widget.backupRepository,
          backupService: widget.backupService,
        ),
      ),
    );
  }

  Future<void> _confirmDeleteTrip(
    BuildContext context,
    TripOverview overview,
  ) async {
    final confirmed = await showConfirmDeleteSheet(
      context: context,
      title: 'Delete "${overview.trip.name}"?',
      message:
          'This removes the trip, all ${overview.members.length} members, '
          '${overview.expenseCount} expenses, and settlements on this device.',
    );
    if (!confirmed) return;
    await tripRepository.deleteTrip(overview.trip.id);
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      message: 'Deleted "${overview.trip.name}"',
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({
    required this.overview,
    required this.index,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final TripOverview overview;
  final int index;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final trip = overview.trip;
    final isSettled = overview.expenseCount > 0 && overview.isAllSettled;
    final isPast = overview.isAllSettled && overview.expenseCount > 0;
    final motif = index.isEven ? TripCardMotif.beachWave : TripCardMotif.mountain;

    final String statusText;
    final AppChipStyle statusStyle;
    final IconData? statusIcon;
    if (overview.expenseCount == 0) {
      statusText = 'No expenses';
      statusStyle = AppChipStyle.neutral;
      statusIcon = null;
    } else if (overview.selfBalancePaise > 0) {
      statusText = 'Gets back ${trip.currency.format(overview.selfBalancePaise)}';
      statusStyle = AppChipStyle.getsBack;
      statusIcon = Icons.south_west_rounded;
    } else if (overview.selfBalancePaise < 0) {
      statusText = 'Owes ${trip.currency.format(-overview.selfBalancePaise)}';
      statusStyle = AppChipStyle.owes;
      statusIcon = Icons.north_east_rounded;
    } else {
      statusText = 'All squared up';
      statusStyle = AppChipStyle.neutral;
      statusIcon = Icons.check_circle_outline_rounded;
    }

    return SquircleCard(
      onTap: onTap,
      onLongPress: () => _showTripMenu(context),
      overlay: CustomPaint(
        painter: TripCardMotifPainter(motif: motif, isDark: c.isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Flexible(
                child: AppChip(
                  label: isPast ? 'Past trip' : 'Active trip',
                  style: isPast ? AppChipStyle.neutral : AppChipStyle.roseBadge,
                  compact: true,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: AppChip(
                    label: isSettled
                        ? 'Settled'
                        : (overview.expenseCount == 1
                            ? '1 expense'
                            : '${overview.expenseCount} expenses'),
                    style:
                        isSettled ? AppChipStyle.getsBack : AppChipStyle.neutral,
                    compact: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      trip.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateFormatters.tripRange(trip.startDate, trip.endDate),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(
                    'Total spent',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontSize: 11,
                    ),
                  ),
                  AnimatedAmount(
                    amountPaise: overview.totalSpentPaise,
                    currency: trip.currency,
                    style: AppTypography.displayMdMobile(
                      isSettled ? c.getsBack : c.primaryLight,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm + 4),
          AppProgressBar(
            value: overview.expenseCount == 0 ? 0.0 : (isSettled ? 1.0 : 0.65),
            color: isSettled ? c.getsBack : c.accent,
            height: 5,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              AvatarStack(
                maxVisible: 4,
                size: 26,
                overlap: 7,
                ringColor: c.surfaceRaised,
                members: overview.members
                    .map(
                      (m) => AvatarMemberData(
                        name: m.name,
                        colorIndex: m.colorIndex,
                      ),
                    )
                    .toList(growable: false),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: AppChip(
                    label: statusText,
                    style: statusStyle,
                    icon: statusIcon,
                    compact: true,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showTripMenu(BuildContext context) async {
    final c = context.colors;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottom = MediaQuery.paddingOf(ctx).bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.pageMargin,
            0,
            AppSpacing.pageMargin,
            bottom + AppSpacing.md,
          ),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: c.surfaceRaised,
              shape: AppShapes.hero(side: BorderSide(color: c.outlineVariant)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    overview.trip.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PillButton(
                    label: 'Edit trip & members',
                    icon: Icons.edit_rounded,
                    variant: PillButtonVariant.secondary,
                    expand: true,
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      onEdit();
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  PillButton(
                    label: 'Delete trip',
                    icon: Icons.delete_forever_rounded,
                    variant: PillButtonVariant.destructive,
                    expand: true,
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      onDelete();
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

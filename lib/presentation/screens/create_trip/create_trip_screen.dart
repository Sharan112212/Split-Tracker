import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../data/repositories/trip_repository.dart';
import '../../../domain/models/trip_models.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/confirm_delete_sheet.dart';
import '../../widgets/member_avatar.dart';
import '../../widgets/member_dialogs.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/squircle_card.dart';

/// Create a new trip OR edit an existing trip and manage its members.
class CreateTripScreen extends StatefulWidget {
  const CreateTripScreen({
    super.key,
    required this.tripRepository,
    required this.defaultCurrency,
    this.editingTripId,
  });

  final TripRepository tripRepository;
  final AppCurrency defaultCurrency;
  final String? editingTripId;

  bool get isEditing => editingTripId != null;

  @override
  State<CreateTripScreen> createState() => _CreateTripScreenState();
}

class _EditableMember {
  _EditableMember({
    this.existingId,
    required this.name,
    required this.isSelf,
    required this.colorIndex,
  });

  final String? existingId;
  String name;
  final bool isSelf;
  final int colorIndex;
}

class _CreateTripScreenState extends State<CreateTripScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _memberController = TextEditingController();

  DateTime _startDate = DateFormatters.dateOnly(DateTime.now());
  DateTime _endDate = DateFormatters.dateOnly(
    DateTime.now().add(const Duration(days: 2)),
  );
  late AppCurrency _currency;

  final List<_EditableMember> _members = <_EditableMember>[];
  String? _nameError;
  String? _memberError;
  bool _loading = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _currency = widget.defaultCurrency;
    if (widget.isEditing) {
      _loadTrip();
    }
  }

  Future<void> _loadTrip() async {
    setState(() => _loading = true);
    final bundle = await widget.tripRepository.getTripBundle(widget.editingTripId!);
    if (!mounted) return;
    if (bundle != null) {
      _nameController.text = bundle.trip.name;
      _startDate = bundle.trip.startDate;
      _endDate = bundle.trip.endDate;
      _currency = bundle.trip.currency;
      _members
        ..clear()
        ..addAll(
          bundle.members.map(
            (m) => _EditableMember(
              existingId: m.id,
              name: m.name,
              isSelf: m.isSelf,
              colorIndex: m.colorIndex,
            ),
          ),
        );
    }
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _memberController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startDate = DateFormatters.dateOnly(picked);
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate;
        }
      } else {
        _endDate = DateFormatters.dateOnly(picked);
        if (_endDate.isBefore(_startDate)) {
          _startDate = _endDate;
        }
      }
    });
  }

  Future<void> _addMember() async {
    final name = _memberController.text.trim();
    if (name.isEmpty) {
      setState(() => _memberError = 'Enter a friend\'s name.');
      return;
    }

    if (widget.isEditing) {
      final created = await widget.tripRepository.addMember(
        tripId: widget.editingTripId!,
        name: name,
        isSelf: _members.isEmpty,
      );
      if (!mounted) return;
      setState(() {
        _members.add(
          _EditableMember(
            existingId: created.id,
            name: created.name,
            isSelf: created.isSelf,
            colorIndex: created.colorIndex,
          ),
        );
        _memberController.clear();
        _memberError = null;
      });
      return;
    }

    setState(() {
      _members.add(
        _EditableMember(
          name: name,
          isSelf: _members.isEmpty,
          colorIndex: _members.length,
        ),
      );
      _memberController.clear();
      _memberError = null;
    });
  }

  Future<void> _renameMember(_EditableMember member) async {
    final updated = await showRenameMemberSheet(
      context: context,
      currentName: member.name,
    );
    if (updated == null || updated == member.name || !mounted) return;

    if (member.existingId != null) {
      await widget.tripRepository.renameMember(
        memberId: member.existingId!,
        newName: updated,
      );
    }
    if (!mounted) return;
    setState(() => member.name = updated);
  }

  Future<void> _removeMember(_EditableMember member) async {
    if (member.existingId != null) {
      try {
        await widget.tripRepository.deleteMember(member.existingId!);
        if (!mounted) return;
        setState(() => _members.remove(member));
      } on MemberDeletionBlockedException catch (e) {
        if (!mounted) return;
        await showInfoAlertSheet(
          context: context,
          title: 'Can\'t remove ${member.name}',
          message: e.message,
          icon: Icons.block_rounded,
        );
      }
      return;
    }

    setState(() => _members.remove(member));
  }

  Future<void> _save() async {
    final tripName = _nameController.text.trim();
    if (tripName.isEmpty) {
      setState(() => _nameError = 'Enter a trip name.');
      return;
    }
    if (_members.isEmpty) {
      setState(() => _memberError = 'Add at least one member.');
      return;
    }

    setState(() {
      _saving = true;
      _nameError = null;
      _memberError = null;
    });

    try {
      if (widget.isEditing) {
        await widget.tripRepository.updateTrip(
          tripId: widget.editingTripId!,
          name: tripName,
          startDate: _startDate,
          endDate: _endDate,
          currency: _currency,
        );
        if (!mounted) return;
        Navigator.of(context).pop();
      } else {
        final created = await widget.tripRepository.createTrip(
          name: tripName,
          startDate: _startDate,
          endDate: _endDate,
          currency: _currency,
          members: _members
              .map(
                (m) => NewMemberDraft(name: m.name, isSelf: m.isSelf),
              )
              .toList(growable: false),
        );
        if (!mounted) return;
        Navigator.of(context).pop(created.id);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteTrip() async {
    if (!widget.isEditing) return;
    final confirmed = await showConfirmDeleteSheet(
      context: context,
      title: 'Delete "${_nameController.text.trim()}"?',
      message:
          'This removes the trip and all its members, expenses, splits, and settlements.',
    );
    if (!confirmed || !mounted) return;
    await widget.tripRepository.deleteTrip(widget.editingTripId!);
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: <Widget>[
                  Expanded(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageMargin,
                        AppSpacing.lg,
                        AppSpacing.pageMargin,
                        AppSpacing.lg,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          ScreenHeader(
                            title: widget.isEditing ? 'Edit Trip' : 'New Trip',
                            subtitle: 'Stored offline on this phone',
                            onBack: () => Navigator.of(context).pop(),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          SquircleCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                AppTextField(
                                  label: 'Trip name',
                                  hint: 'e.g. Goa Getaway',
                                  controller: _nameController,
                                  errorText: _nameError,
                                  textInputAction: TextInputAction.next,
                                  onChanged: (_) {
                                    if (_nameError != null) {
                                      setState(() => _nameError = null);
                                    }
                                  },
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: _DateFieldBox(
                                        label: 'Start date',
                                        value: DateFormatters.shortDateWithYear(
                                          _startDate,
                                        ),
                                        icon: Icons.calendar_today_rounded,
                                        onTap: () => _pickDate(isStart: true),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.sm + 4),
                                    Expanded(
                                      child: _DateFieldBox(
                                        label: 'End date',
                                        value: DateFormatters.shortDateWithYear(
                                          _endDate,
                                        ),
                                        icon: Icons.event_rounded,
                                        onTap: () => _pickDate(isStart: false),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Text(
                                  'Currency',
                                  style: TextStyle(
                                    fontFamily: AppTypography.bodyFamily,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: c.onSurfaceMuted,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Wrap(
                                  spacing: AppSpacing.sm,
                                  runSpacing: AppSpacing.sm,
                                  children: AppCurrency.values.map((curr) {
                                    final selected = curr == _currency;
                                    return AppChip(
                                      label: curr.chipLabel,
                                      style: selected
                                          ? AppChipStyle.selected
                                          : AppChipStyle.neutral,
                                      onTap: () =>
                                          setState(() => _currency = curr),
                                    );
                                  }).toList(growable: false),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          SquircleCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Text(
                                        'Trip members',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                    ),
                                    Text(
                                      '${_members.length}',
                                      style: AppTypography.displayMdMobile(
                                        c.primaryLight,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'First member is marked (you). Tap any member to rename.',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                                const SizedBox(height: AppSpacing.sm + 4),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Expanded(
                                      child: AppTextField(
                                        hint: 'Add friend by name',
                                        leadingIcon: Icons.person_add_rounded,
                                        controller: _memberController,
                                        errorText: _memberError,
                                        textCapitalization:
                                            TextCapitalization.words,
                                        textInputAction: TextInputAction.done,
                                        onSubmitted: (_) => _addMember(),
                                        onChanged: (_) {
                                          if (_memberError != null) {
                                            setState(() => _memberError = null);
                                          }
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: PillButton(
                                        label: 'Add',
                                        compact: true,
                                        onPressed: _addMember,
                                      ),
                                    ),
                                  ],
                                ),
                                if (_members.isNotEmpty) ...<Widget>[
                                  const SizedBox(height: AppSpacing.md),
                                  Wrap(
                                    spacing: AppSpacing.sm,
                                    runSpacing: AppSpacing.sm,
                                    children: _members.map((m) {
                                      return AppChip(
                                        label: m.isSelf
                                            ? '${m.name} (you)'
                                            : m.name,
                                        style: m.isSelf
                                            ? AppChipStyle.selected
                                            : AppChipStyle.neutral,
                                        leading: MemberAvatar(
                                          name: m.name,
                                          colorIndex: m.colorIndex,
                                          size: 22,
                                        ),
                                        onTap: () => _renameMember(m),
                                        onRemove: m.isSelf && !widget.isEditing
                                            ? null
                                            : () => _removeMember(m),
                                      );
                                    }).toList(growable: false),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (widget.isEditing) ...<Widget>[
                            const SizedBox(height: AppSpacing.lg),
                            PillButton(
                              label: 'Delete Trip',
                              icon: Icons.delete_forever_rounded,
                              variant: PillButtonVariant.destructive,
                              expand: true,
                              onPressed: _deleteTrip,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageMargin,
                      AppSpacing.sm,
                      AppSpacing.pageMargin,
                      AppSpacing.md,
                    ),
                    child: PillButton(
                      label: widget.isEditing ? 'Save Changes' : 'Create Trip',
                      expand: true,
                      onPressed: _saving ? null : _save,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _DateFieldBox extends StatelessWidget {
  const _DateFieldBox({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            fontFamily: AppTypography.bodyFamily,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: c.onSurfaceMuted,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.md),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
            decoration: ShapeDecoration(
              color: c.surfaceInset,
              shape: AppShapes.input(
                side: BorderSide(color: c.outlineVariant),
              ),
            ),
            child: Row(
              children: <Widget>[
                Icon(icon, size: 16, color: c.onSurfaceMuted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTypography.bodyFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: c.onSurface,
                      fontFeatures: AppTypography.tabularNums,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

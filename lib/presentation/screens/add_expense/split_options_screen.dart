import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/money_input.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/logic/split_calculator.dart';
import '../../../domain/models/enums.dart';
import '../../../domain/models/trip_models.dart';
import '../../widgets/member_avatar.dart';
import '../../widgets/member_dialogs.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/segmented_tabs.dart';
import '../../widgets/squircle_card.dart';

class SplitOptionsResult {
  const SplitOptionsResult({
    required this.splitType,
    required this.inputs,
  });

  final SplitType splitType;
  final List<SplitInput> inputs;
}

/// Interactive split configuration screen: Equally, Exact, %, and Shares.
class SplitOptionsScreen extends StatefulWidget {
  const SplitOptionsScreen({
    super.key,
    required this.currency,
    required this.totalPaise,
    required this.expenseTitle,
    required this.payerSummary,
    required this.members,
    required this.initialSplitType,
    required this.initialInputs,
  });

  final AppCurrency currency;
  final int totalPaise;
  final String expenseTitle;
  final String payerSummary;
  final List<MemberRecord> members;
  final SplitType initialSplitType;
  final List<SplitInput> initialInputs;

  @override
  State<SplitOptionsScreen> createState() => _SplitOptionsScreenState();
}

class _SplitOptionsScreenState extends State<SplitOptionsScreen> {
  late SplitType _splitType;
  late Set<String> _equalIncluded;
  late Map<String, TextEditingController> _exactControllers;
  late Map<String, TextEditingController> _percentControllers;
  late Map<String, int> _shareCounts;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    _splitType = widget.initialSplitType;
    final initialMap = <String, int>{
      for (final i in widget.initialInputs) i.memberId: i.rawInput,
    };

    _equalIncluded = widget.initialSplitType == SplitType.equal
        ? widget.initialInputs.map((i) => i.memberId).toSet()
        : widget.members.map((m) => m.id).toSet();
    if (_equalIncluded.isEmpty) {
      _equalIncluded = widget.members.map((m) => m.id).toSet();
    }

    _exactControllers = <String, TextEditingController>{};
    _percentControllers = <String, TextEditingController>{};
    _shareCounts = <String, int>{};

    for (final m in widget.members) {
      final raw = initialMap[m.id];
      final exactText = widget.initialSplitType == SplitType.exact && raw != null && raw > 0
          ? MoneyInput.formatEditable(raw)
          : '';
      final percentText =
          widget.initialSplitType == SplitType.percent && raw != null && raw > 0
              ? MoneyInput.formatPercent(raw).replaceAll('%', '')
              : '';
      _exactControllers[m.id] = TextEditingController(text: exactText);
      _percentControllers[m.id] = TextEditingController(text: percentText);
      _shareCounts[m.id] = widget.initialSplitType == SplitType.shares
          ? (raw ?? 0)
          : (_equalIncluded.contains(m.id) ? 1 : 0);
    }
  }

  @override
  void dispose() {
    for (final ctrl in _exactControllers.values) {
      ctrl.dispose();
    }
    for (final ctrl in _percentControllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  List<SplitInput> _currentInputs() {
    switch (_splitType) {
      case SplitType.equal:
        return widget.members
            .where((m) => _equalIncluded.contains(m.id))
            .map((m) => SplitInput(memberId: m.id, rawInput: 1))
            .toList(growable: false);
      case SplitType.exact:
        return widget.members
            .map(
              (m) => SplitInput(
                memberId: m.id,
                rawInput: MoneyInput.parseMinorUnits(
                      _exactControllers[m.id]!.text,
                      allowZero: true,
                    ) ??
                    0,
              ),
            )
            .toList(growable: false);
      case SplitType.percent:
        return widget.members
            .map(
              (m) => SplitInput(
                memberId: m.id,
                rawInput: MoneyInput.parseBasisPoints(
                      _percentControllers[m.id]!.text,
                      allowZero: true,
                    ) ??
                    0,
              ),
            )
            .toList(growable: false);
      case SplitType.shares:
        return widget.members
            .map(
              (m) => SplitInput(
                memberId: m.id,
                rawInput: _shareCounts[m.id] ?? 0,
              ),
            )
            .toList(growable: false);
    }
  }

  ({bool isValid, String message, String trailing}) _validationStatus(
    List<SplitInput> inputs,
  ) {
    switch (_splitType) {
      case SplitType.equal:
        if (inputs.isEmpty) {
          return (
            isValid: false,
            message: 'Select at least 1 member',
            trailing: '0 selected',
          );
        }
        return (
          isValid: true,
          message: 'All ${widget.currency.format(widget.totalPaise)} assigned',
          trailing: '${inputs.length} selected',
        );

      case SplitType.exact:
        final sum = inputs.fold<int>(0, (s, i) => s + i.rawInput);
        final left = widget.totalPaise - sum;
        if (left == 0) {
          return (
            isValid: true,
            message: 'All ${widget.currency.format(widget.totalPaise)} assigned',
            trailing: '${widget.currency.format(0)} left',
          );
        }
        if (left > 0) {
          return (
            isValid: false,
            message: '${widget.currency.format(left)} left to assign',
            trailing: 'Short',
          );
        }
        return (
          isValid: false,
          message: '${widget.currency.format(-left)} over total',
          trailing: 'Over',
        );

      case SplitType.percent:
        final sum = inputs.fold<int>(0, (s, i) => s + i.rawInput);
        final left = SplitCalculator.hundredPercentBasisPoints - sum;
        if (left == 0) {
          return (
            isValid: true,
            message: '100% assigned',
            trailing: '0% left',
          );
        }
        if (left > 0) {
          return (
            isValid: false,
            message: '${MoneyInput.formatPercent(left)} left to assign',
            trailing: '${MoneyInput.formatPercent(sum)} / 100%',
          );
        }
        return (
          isValid: false,
          message: '${MoneyInput.formatPercent(-left)} over 100%',
          trailing: '${MoneyInput.formatPercent(sum)} / 100%',
        );

      case SplitType.shares:
        final totalShares = inputs.fold<int>(0, (s, i) => s + i.rawInput);
        if (totalShares <= 0) {
          return (
            isValid: false,
            message: 'Total shares must be greater than zero',
            trailing: '0 shares',
          );
        }
        return (
          isValid: true,
          message: 'All ${widget.currency.format(widget.totalPaise)} assigned',
          trailing: totalShares == 1 ? '1 share' : '$totalShares shares',
        );
    }
  }

  Future<void> _handleBack() async {
    if (_dirty) {
      final discard = await showDiscardChangesSheet(
        context: context,
        title: 'Discard split changes?',
        message: 'Your changes in Split Options haven\'t been applied yet.',
      );
      if (!discard || !mounted) return;
    }
    Navigator.of(context).pop();
  }

  void _apply() {
    final inputs = _currentInputs();
    final filtered = _splitType == SplitType.equal
        ? inputs
        : inputs.where((i) => i.rawInput > 0).toList(growable: false);
    Navigator.of(context).pop(
      SplitOptionsResult(
        splitType: _splitType,
        inputs: filtered,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final inputs = _currentInputs();
    final previews = SplitCalculator.previewAllocations(
      totalPaise: widget.totalPaise,
      splitType: _splitType,
      inputs: inputs,
    );
    final previewMap = <String, int>{
      for (final p in previews) p.memberId: p.sharePaise,
    };
    final status = _validationStatus(inputs);

    final subtitle = widget.expenseTitle.trim().isEmpty
        ? widget.payerSummary
        : '${widget.expenseTitle.trim()} · ${widget.payerSummary}';

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.lg,
                  AppSpacing.pageMargin,
                  AppSpacing.md,
                ),
                child: Column(
                  children: <Widget>[
                    ScreenHeader(
                      title: 'Split Options',
                      subtitle: subtitle,
                      onBack: _handleBack,
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: ShapeDecoration(
                          color: c.surfaceRaised,
                          shape: AppShapes.pill(
                            side: BorderSide(color: c.outlineVariant),
                          ),
                        ),
                        child: Text(
                          widget.currency.format(widget.totalPaise),
                          style: AppTypography.amountSm(c.primaryLight),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SegmentedTabs<SplitType>(
                      selectedValue: _splitType,
                      onChanged: (next) => setState(() {
                        _splitType = next;
                        _dirty = true;
                      }),
                      items: SplitType.values
                          .map(
                            (s) => SegmentedTabItem<SplitType>(
                              value: s,
                              label: s.label,
                            ),
                          )
                          .toList(growable: false),
                    ),
                    const SizedBox(height: AppSpacing.sm + 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: ShapeDecoration(
                        color: (status.isValid ? c.getsBack : c.owes)
                            .withValues(alpha: c.isDark ? 0.14 : 0.10),
                        shape: AppShapes.pill(
                          side: BorderSide(
                            color: (status.isValid ? c.getsBack : c.owes)
                                .withValues(alpha: 0.28),
                          ),
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            status.isValid
                                ? Icons.check_circle_rounded
                                : Icons.error_outline_rounded,
                            size: 16,
                            color: status.isValid ? c.getsBack : c.owes,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              status.message,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: AppTypography.bodyFamily,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: c.onSurface,
                                fontFeatures: AppTypography.tabularNums,
                              ),
                            ),
                          ),
                          Text(
                            status.trailing,
                            style: TextStyle(
                              fontFamily: AppTypography.bodyFamily,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: status.isValid ? c.getsBack : c.owes,
                              fontFeatures: AppTypography.tabularNums,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageMargin,
                    0,
                    AppSpacing.pageMargin,
                    AppSpacing.lg,
                  ),
                  itemCount: widget.members.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm + 2),
                  itemBuilder: (context, index) {
                    final m = widget.members[index];
                    final sharePaise = previewMap[m.id] ?? 0;
                    return _MemberSplitRow(
                      member: m,
                      currency: widget.currency,
                      splitType: _splitType,
                      sharePaise: sharePaise,
                      equalSelected: _equalIncluded.contains(m.id),
                      exactController: _exactControllers[m.id]!,
                      percentController: _percentControllers[m.id]!,
                      shareCount: _shareCounts[m.id] ?? 0,
                      onToggleEqual: () {
                        setState(() {
                          if (_equalIncluded.contains(m.id)) {
                            _equalIncluded.remove(m.id);
                          } else {
                            _equalIncluded.add(m.id);
                          }
                          _dirty = true;
                        });
                      },
                      onValueChanged: () => setState(() => _dirty = true),
                      onStepShare: (delta) {
                        setState(() {
                          final next = ((_shareCounts[m.id] ?? 0) + delta)
                              .clamp(0, 999);
                          _shareCounts[m.id] = next;
                          _dirty = true;
                        });
                      },
                    );
                  },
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
                  label: 'Apply Split',
                  expand: true,
                  onPressed: status.isValid ? _apply : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemberSplitRow extends StatelessWidget {
  const _MemberSplitRow({
    required this.member,
    required this.currency,
    required this.splitType,
    required this.sharePaise,
    required this.equalSelected,
    required this.exactController,
    required this.percentController,
    required this.shareCount,
    required this.onToggleEqual,
    required this.onValueChanged,
    required this.onStepShare,
  });

  final MemberRecord member;
  final AppCurrency currency;
  final SplitType splitType;
  final int sharePaise;
  final bool equalSelected;
  final TextEditingController exactController;
  final TextEditingController percentController;
  final int shareCount;
  final VoidCallback onToggleEqual;
  final VoidCallback onValueChanged;
  final ValueChanged<int> onStepShare;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final active = switch (splitType) {
      SplitType.equal => equalSelected,
      SplitType.shares => shareCount > 0,
      SplitType.exact || SplitType.percent => sharePaise > 0,
    };

    return SquircleCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderColor: active ? c.primaryLight.withValues(alpha: 0.35) : null,
      onTap: splitType == SplitType.equal ? onToggleEqual : null,
      child: Row(
        children: <Widget>[
          MemberAvatar(
            name: member.name,
            colorIndex: member.colorIndex,
            size: 38,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  member.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 1),
                Text(
                  currency.format(sharePaise),
                  style: AppTypography.amountSm(
                    active ? c.primaryLight : c.onSurfaceMuted,
                  ).copyWith(fontSize: 18),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          switch (splitType) {
            SplitType.equal => Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: equalSelected ? c.primary : c.surfaceInset,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: equalSelected ? c.primary : c.outlineVariant,
                  ),
                ),
                alignment: Alignment.center,
                child: equalSelected
                    ? const Icon(Icons.check_rounded, size: 17, color: Colors.white)
                    : null,
              ),
            SplitType.exact => SizedBox(
                width: 108,
                child: TextField(
                  controller: exactController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                  ],
                  textAlign: TextAlign.right,
                  onChanged: (_) => onValueChanged(),
                  style: AppTypography.amountSm(c.onSurface).copyWith(fontSize: 16),
                  decoration: InputDecoration(
                    prefixText: currency.symbol,
                    prefixStyle: TextStyle(
                      fontFamily: AppTypography.bodyFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.onSurfaceMuted,
                    ),
                    hintText: '0',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                  ),
                ),
              ),
            SplitType.percent => SizedBox(
                width: 96,
                child: TextField(
                  controller: percentController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                  ],
                  textAlign: TextAlign.right,
                  onChanged: (_) => onValueChanged(),
                  style: AppTypography.amountSm(c.onSurface).copyWith(fontSize: 16),
                  decoration: InputDecoration(
                    suffixText: '%',
                    suffixStyle: TextStyle(
                      fontFamily: AppTypography.bodyFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.onSurfaceMuted,
                    ),
                    hintText: '0',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                  ),
                ),
              ),
            SplitType.shares => Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  CircleIconButton(
                    icon: Icons.remove_rounded,
                    tooltip: 'Decrease shares',
                    size: 34,
                    onPressed: shareCount > 0 ? () => onStepShare(-1) : null,
                  ),
                  SizedBox(
                    width: 34,
                    child: Center(
                      child: Text(
                        '$shareCount',
                        style: AppTypography.displayMdMobile(c.onSurface)
                            .copyWith(fontSize: 20),
                      ),
                    ),
                  ),
                  CircleIconButton(
                    icon: Icons.add_rounded,
                    tooltip: 'Increase shares',
                    size: 34,
                    onPressed: () => onStepShare(1),
                  ),
                ],
              ),
          },
        ],
      ),
    );
  }
}

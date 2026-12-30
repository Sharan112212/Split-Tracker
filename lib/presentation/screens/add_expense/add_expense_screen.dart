import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/money_input.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shapes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../data/repositories/trip_repository.dart';
import '../../../domain/logic/split_calculator.dart';
import '../../../domain/models/enums.dart';
import '../../../domain/models/trip_models.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/member_avatar.dart';
import '../../widgets/member_dialogs.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/squircle_card.dart';
import 'split_options_screen.dart';

/// Add or Edit an expense with single/multiple payers, categories,
/// live-validated splits, and smart multi-payer total auto-fill.
class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({
    super.key,
    required this.bundle,
    required this.tripRepository,
    this.editingExpense,
  });

  final TripBundle bundle;
  final TripRepository tripRepository;
  final ExpenseRecord? editingExpense;

  bool get isEditing => editingExpense != null;

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  late ExpenseCategory _category;
  late DateTime _expenseDate;
  late SplitType _splitType;
  late List<SplitInput> _splitInputs;
  late List<String> _selectedPayerIds;
  late Map<String, TextEditingController> _payerAmountControllers;

  /// True when the user explicitly typed the total amount (or when editing an
  /// existing expense whose total was already saved). When false and multiple
  /// payers are selected, the main Amount auto-fills from the payer sum.
  bool _manualTotal = false;

  /// True when the current text in `_amountController` was populated
  /// automatically from the sum of multi-payer inputs.
  bool _autoTotalFromPayers = false;

  String? _amountError;
  String? _titleError;
  String? _payerError;
  String? _splitError;
  bool _dirty = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final members = widget.bundle.members;
    final edit = widget.editingExpense;

    _payerAmountControllers = <String, TextEditingController>{
      for (final m in members) m.id: TextEditingController(),
    };

    if (edit != null) {
      _amountController.text = MoneyInput.formatEditable(edit.amountPaise);
      _manualTotal = true;
      _autoTotalFromPayers = false;
      _titleController.text = edit.title;
      _notesController.text = edit.notes;
      _category = edit.category;
      _expenseDate = edit.expenseDate;
      _splitType = edit.splitType;
      _splitInputs = edit.splits
          .map(
            (s) => SplitInput(
              memberId: s.memberId,
              rawInput: s.rawInput ?? s.sharePaise,
            ),
          )
          .toList();
      _selectedPayerIds = edit.payers.map((p) => p.memberId).toList();
      for (final p in edit.payers) {
        _payerAmountControllers[p.memberId]?.text =
            MoneyInput.formatEditable(p.paidPaise);
      }
    } else {
      _category = ExpenseCategory.stay;
      _expenseDate = DateFormatters.dateOnly(DateTime.now());
      _splitType = SplitType.equal;
      _splitInputs = members
          .map((m) => SplitInput(memberId: m.id, rawInput: 1))
          .toList();
      final defaultPayer = widget.bundle.selfMember ?? members.first;
      _selectedPayerIds = <String>[defaultPayer.id];
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    _notesController.dispose();
    for (final ctrl in _payerAmountControllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  int get _amountPaise =>
      MoneyInput.parseMinorUnits(_amountController.text) ?? 0;

  int get _multiPayerSum => _selectedPayerIds.fold<int>(
        0,
        (sum, id) =>
            sum +
            (MoneyInput.parseMinorUnits(
                  _payerAmountControllers[id]?.text ?? '',
                  allowZero: true,
                ) ??
                0),
      );

  bool get _hasAnyPayerInput => _selectedPayerIds.any(
        (id) => (_payerAmountControllers[id]?.text.trim() ?? '').isNotEmpty,
      );

  /// Updates the main Amount field text programmatically without triggering
  /// manual-entry tracking.
  void _setAmountText(String value) {
    _amountController.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  /// Syncs the main Amount from multi-payer sums if not manually overridden.
  void _syncAutoTotalFromPayers() {
    if (_manualTotal || _selectedPayerIds.length <= 1) return;
    final sum = _multiPayerSum;
    if (sum > 0) {
      _setAmountText(MoneyInput.formatEditable(sum));
      _autoTotalFromPayers = true;
      _amountError = null;
      _payerError = null;
    } else if (_autoTotalFromPayers) {
      _setAmountText('');
      _autoTotalFromPayers = false;
    }
  }

  void _onMainAmountChanged(String value) {
    setState(() {
      _dirty = true;
      final trimmed = value.trim();
      if (trimmed.isEmpty) {
        _manualTotal = false;
        _autoTotalFromPayers = false;
        if (_selectedPayerIds.length > 1 && _multiPayerSum > 0) {
          _syncAutoTotalFromPayers();
        }
      } else {
        _manualTotal = true;
        _autoTotalFromPayers = false;
        if (_amountPaise > 0) {
          _amountError = null;
        }
        // In single-payer mode, clearing/fixing amount clears payer mismatch.
        if (_selectedPayerIds.length == 1) {
          _payerError = null;
        } else if (_multiPayerSum == _amountPaise) {
          _payerError = null;
        }
      }
    });
  }

  void _onPayerAmountChanged(String _) {
    setState(() {
      _dirty = true;
      if (!_manualTotal) {
        _syncAutoTotalFromPayers();
      } else if (_multiPayerSum == _amountPaise && _amountPaise > 0) {
        _payerError = null;
      }
    });
  }

  void _usePayerSumAsTotal() {
    final sum = _multiPayerSum;
    if (sum <= 0) return;
    setState(() {
      _dirty = true;
      _manualTotal = false;
      _autoTotalFromPayers = true;
      _setAmountText(MoneyInput.formatEditable(sum));
      _amountError = null;
      _payerError = null;
    });
  }

  void _togglePayer(String memberId) {
    setState(() {
      _dirty = true;
      final wasSingle = _selectedPayerIds.length == 1;
      final prevAmount = _amountPaise;

      if (_selectedPayerIds.contains(memberId)) {
        if (_selectedPayerIds.length <= 1) {
          return;
        }
        _selectedPayerIds.remove(memberId);
        _payerAmountControllers[memberId]?.clear();

        if (_selectedPayerIds.length == 1) {
          // Collapsing from multi-payer back to a single payer:
          // Keep the total intact (whether manual or previously auto-filled).
          if (prevAmount > 0) {
            _setAmountText(MoneyInput.formatEditable(prevAmount));
          }
          _payerAmountControllers[_selectedPayerIds.first]?.clear();
          _payerError = null;
        } else {
          // Still multiple payers remaining (e.g. 3 → 2).
          if (!_manualTotal) {
            _syncAutoTotalFromPayers();
          } else if (_multiPayerSum == _amountPaise && _amountPaise > 0) {
            _payerError = null;
          }
        }
      } else {
        _selectedPayerIds.add(memberId);
        if (wasSingle && prevAmount > 0) {
          // Going from 1 payer with an explicit/existing total → multi-payer:
          // Auto-fill payer fields evenly so total stays matched immediately.
          _autoFillMultiPayersEvenly(prevAmount);
          _payerError = null;
        } else if (!_manualTotal && _hasAnyPayerInput) {
          _syncAutoTotalFromPayers();
        }
      }
    });
  }

  void _autoFillMultiPayersEvenly(int total) {
    if (_selectedPayerIds.length <= 1 || total <= 0) return;
    final even = SplitCalculator.buildEvenPayers(total, _selectedPayerIds);
    for (final p in even) {
      final ctrl = _payerAmountControllers[p.memberId];
      if (ctrl == null) continue;
      final text = MoneyInput.formatEditable(p.paidPaise);
      ctrl.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
  }

  void _onTitleChanged(String value) {
    setState(() {
      _dirty = true;
      if (value.trim().isNotEmpty) {
        _titleError = null;
      }
    });
  }

  void _toggleSplitMember(String memberId) {
    setState(() {
      _dirty = true;
      if (_splitType != SplitType.equal) {
        _splitType = SplitType.equal;
        _splitInputs = widget.bundle.members
            .map((m) => SplitInput(memberId: m.id, rawInput: 1))
            .toList();
      }
      final existingIdx = _splitInputs.indexWhere((s) => s.memberId == memberId);
      if (existingIdx >= 0) {
        _splitInputs.removeAt(existingIdx);
      } else {
        _splitInputs.add(SplitInput(memberId: memberId, rawInput: 1));
      }
      if (_splitInputs.isNotEmpty) {
        _splitError = null;
      }
    });
  }

  void _selectAllSplitMembers() {
    setState(() {
      _dirty = true;
      _splitType = SplitType.equal;
      _splitInputs = widget.bundle.members
          .map((m) => SplitInput(memberId: m.id, rawInput: 1))
          .toList();
      _splitError = null;
    });
  }

  List<PayerShare> _buildPayerShares() {
    if (_selectedPayerIds.length == 1) {
      return <PayerShare>[
        PayerShare(memberId: _selectedPayerIds.first, paidPaise: _amountPaise),
      ];
    }
    return _selectedPayerIds
        .map(
          (id) => PayerShare(
            memberId: id,
            paidPaise: MoneyInput.parseMinorUnits(
                  _payerAmountControllers[id]?.text ?? '',
                  allowZero: true,
                ) ??
                0,
          ),
        )
        .toList(growable: false);
  }

  String _payerSummaryText() {
    if (_selectedPayerIds.isEmpty) return 'No payer';
    if (_selectedPayerIds.length == 1) {
      final m = widget.bundle.memberById(_selectedPayerIds.first);
      return 'Paid by ${m?.name ?? 'Member'}';
    }
    return 'Paid by ${_selectedPayerIds.length} members';
  }

  String _splitSummaryText() {
    switch (_splitType) {
      case SplitType.equal:
        if (_splitInputs.length == widget.bundle.members.length) {
          return 'All ${_splitInputs.length} equally';
        }
        return '${_splitInputs.length} equally';
      case SplitType.exact:
        return 'Exact amounts';
      case SplitType.percent:
        return 'By percentage';
      case SplitType.shares:
        return 'By shares';
    }
  }

  void _clearValidationErrors() {
    _amountError = null;
    _titleError = null;
    _payerError = null;
    _splitError = null;
  }

  void _assignFieldError(ExpenseValidationException e) {
    _clearValidationErrors();
    switch (e.code) {
      case 'empty_title':
        _titleError = e.message;
      case 'non_positive_amount':
      case 'negative_amount':
        _amountError = e.message;
      case 'no_payers':
      case 'invalid_payer':
      case 'duplicate_payer':
      case 'negative_payer_amount':
      case 'payer_sum_mismatch':
        _payerError = e.message;
      case 'no_split_members':
      case 'empty_split_members':
      case 'invalid_split_member':
      case 'duplicate_split_member':
      case 'negative_exact_amount':
      case 'exact_sum_mismatch':
      case 'negative_percent':
      case 'percent_sum_mismatch':
      case 'negative_share':
      case 'zero_shares':
      case 'zero_weight_sum':
        _splitError = e.message;
      default:
        _amountError = e.message;
    }
  }

  Future<void> _openSplitOptions() async {
    final total = _amountPaise;
    if (total <= 0) {
      setState(() {
        _amountError = 'Enter an amount above zero before configuring splits.';
      });
      return;
    }

    final result = await Navigator.of(context).push<SplitOptionsResult>(
      MaterialPageRoute<SplitOptionsResult>(
        builder: (_) => SplitOptionsScreen(
          currency: widget.bundle.trip.currency,
          totalPaise: total,
          expenseTitle: _titleController.text,
          payerSummary: _payerSummaryText(),
          members: widget.bundle.members,
          initialSplitType: _splitType,
          initialInputs: _splitInputs,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _splitType = result.splitType;
      _splitInputs = List<SplitInput>.from(result.inputs);
      _dirty = true;
      _splitError = null;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expenseDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _expenseDate = DateFormatters.dateOnly(picked);
      _dirty = true;
    });
  }

  Future<void> _handleExit() async {
    if (_dirty) {
      final discard = await showDiscardChangesSheet(context: context);
      if (!discard || !mounted) return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _save() async {
    final draft = ExpenseDraft(
      id: widget.editingExpense?.id,
      tripId: widget.bundle.trip.id,
      title: _titleController.text,
      amountPaise: _amountPaise,
      category: _category,
      splitType: _splitType,
      expenseDate: _expenseDate,
      notes: _notesController.text,
      payers: _buildPayerShares(),
      splitInputs: _splitInputs,
    );

    setState(() {
      _saving = true;
      _clearValidationErrors();
    });

    try {
      await widget.tripRepository.saveExpense(draft);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ExpenseValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _assignFieldError(e);
        _saving = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _amountError = 'Could not save expense: $e';
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final currency = widget.bundle.trip.currency;
    final members = widget.bundle.members;
    final splitIds = _splitInputs.map((s) => s.memberId).toSet();

    final isMultiPayer = _selectedPayerIds.length > 1;
    final multiPayerSum = isMultiPayer ? _multiPayerSum : _amountPaise;
    final multiPayerDiff = _amountPaise - multiPayerSum;
    final showUseSumButton =
        isMultiPayer && _manualTotal && multiPayerSum > 0 && multiPayerDiff != 0;

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleExit();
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
                  AppSpacing.sm + 4,
                ),
                child: ScreenHeader(
                  title: widget.isEditing ? 'Edit Expense' : 'Add Expense',
                  subtitle: widget.bundle.trip.name,
                  backIcon: Icons.close_rounded,
                  backTooltip: 'Close',
                  onBack: _handleExit,
                  trailing: PillButton(
                    label: 'Split Options',
                    variant: PillButtonVariant.secondary,
                    compact: true,
                    onPressed: _openSplitOptions,
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageMargin,
                    0,
                    AppSpacing.pageMargin,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      // Amount Hero Card
                      SquircleCard(
                        radius: AppRadii.xl,
                        backgroundColor: c.surfaceElevated,
                        borderColor: _amountError != null
                            ? c.owes.withValues(alpha: 0.75)
                            : Colors.white.withValues(alpha: 0.06),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.lg,
                        ),
                        child: Column(
                          children: <Widget>[
                            Text(
                              _autoTotalFromPayers
                                  ? 'Amount (from payers)'
                                  : 'Amount',
                              style: TextStyle(
                                fontFamily: AppTypography.bodyFamily,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: c.onSurfaceElevated.withValues(alpha: 0.78),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: <Widget>[
                                Text(
                                  currency.symbol,
                                  style: AppTypography.displayLg(
                                    c.isDark
                                        ? c.primaryLight
                                        : c.onSurfaceElevated
                                            .withValues(alpha: 0.8),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IntrinsicWidth(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minWidth: 96,
                                      maxWidth: 240,
                                    ),
                                    child: TextField(
                                      key: const ValueKey<String>(
                                        'expense-amount-field',
                                      ),
                                      controller: _amountController,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      inputFormatters: <TextInputFormatter>[
                                        FilteringTextInputFormatter.allow(
                                          RegExp(r'^\d*\.?\d{0,2}'),
                                        ),
                                      ],
                                      textInputAction: TextInputAction.next,
                                      textAlign: TextAlign.center,
                                      cursorColor: c.primaryLight,
                                      onChanged: _onMainAmountChanged,
                                      style: AppTypography.displayLg(
                                        c.onSurfaceElevated,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: '0',
                                        hintStyle: AppTypography.displayLg(
                                          c.onSurfaceElevated
                                              .withValues(alpha: 0.35),
                                        ),
                                        filled: false,
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        contentPadding: EdgeInsets.zero,
                                        isDense: true,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (_amountError != null) ...<Widget>[
                              const SizedBox(height: AppSpacing.sm + 2),
                              _InlineFieldError(
                                message: _amountError!,
                                onDarkHero: true,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // Description, Date & Category
                      SquircleCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            AppTextField(
                              label: 'Description',
                              hint: 'e.g. Scuba, Dinner, Villa',
                              controller: _titleController,
                              errorText: _titleError,
                              textInputAction: TextInputAction.next,
                              onChanged: _onTitleChanged,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              children: <Widget>[
                                Text(
                                  'Category',
                                  style: TextStyle(
                                    fontFamily: AppTypography.bodyFamily,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: c.onSurfaceMuted,
                                  ),
                                ),
                                const Spacer(),
                                AppChip(
                                  label: DateFormatters.dayHeader(_expenseDate),
                                  icon: Icons.calendar_today_rounded,
                                  compact: true,
                                  onTap: _pickDate,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: ExpenseCategory.values.map((cat) {
                                final selected = cat == _category;
                                return AppChip(
                                  label: cat.label,
                                  icon: cat.icon,
                                  style: selected
                                      ? AppChipStyle.selected
                                      : AppChipStyle.neutral,
                                  onTap: () => setState(() {
                                    _category = cat;
                                    _dirty = true;
                                  }),
                                );
                              }).toList(growable: false),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // Paid by & Split between
                      SquircleCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Text(
                                  'Paid by',
                                  style: TextStyle(
                                    fontFamily: AppTypography.bodyFamily,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: c.onSurfaceMuted,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    'Tap multiple if shared',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.right,
                                    style:
                                        Theme.of(context).textTheme.labelSmall,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: members.map((m) {
                                final selected =
                                    _selectedPayerIds.contains(m.id);
                                return AppChip(
                                  label: m.name,
                                  style: selected
                                      ? AppChipStyle.selected
                                      : AppChipStyle.neutral,
                                  leading: MemberAvatar(
                                    name: m.name,
                                    colorIndex: m.colorIndex,
                                    size: 20,
                                  ),
                                  onTap: () => _togglePayer(m.id),
                                );
                              }).toList(growable: false),
                            ),
                            if (isMultiPayer) ...<Widget>[
                              const SizedBox(height: AppSpacing.md),
                              Row(
                                children: <Widget>[
                                  Text(
                                    'Payer amounts',
                                    style:
                                        Theme.of(context).textTheme.labelSmall,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      multiPayerDiff == 0 && _amountPaise > 0
                                          ? 'Matches total'
                                          : (multiPayerSum == 0 &&
                                                  _amountPaise == 0
                                              ? 'Enter amounts'
                                              : (multiPayerDiff > 0
                                                  ? '${currency.format(multiPayerDiff)} left'
                                                  : '${currency.format(-multiPayerDiff)} over')),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                        fontFamily: AppTypography.bodyFamily,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: multiPayerDiff == 0 &&
                                                _amountPaise > 0
                                            ? c.getsBack
                                            : (multiPayerSum == 0 &&
                                                    _amountPaise == 0
                                                ? c.onSurfaceMuted
                                                : c.owes),
                                        fontFeatures: AppTypography.tabularNums,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (showUseSumButton) ...<Widget>[
                                const SizedBox(height: AppSpacing.sm),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: AppChip(
                                    label:
                                        'Use ${currency.format(multiPayerSum)} as total',
                                    icon: Icons.sync_alt_rounded,
                                    style: AppChipStyle.roseBadge,
                                    compact: true,
                                    onTap: _usePayerSumAsTotal,
                                  ),
                                ),
                              ],
                              const SizedBox(height: AppSpacing.sm),
                              ..._selectedPayerIds.map((id) {
                                final m = widget.bundle.memberById(id)!;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Row(
                                    children: <Widget>[
                                      MemberAvatar(
                                        name: m.name,
                                        colorIndex: m.colorIndex,
                                        size: 28,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          m.displayName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyLarge,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      SizedBox(
                                        width: 112,
                                        child: TextField(
                                          key: ValueKey<String>(
                                            'payer-amount-${m.name}',
                                          ),
                                          controller:
                                              _payerAmountControllers[id],
                                          keyboardType: const TextInputType
                                              .numberWithOptions(decimal: true),
                                          inputFormatters: <TextInputFormatter>[
                                            FilteringTextInputFormatter.allow(
                                              RegExp(r'^\d*\.?\d{0,2}'),
                                            ),
                                          ],
                                          textAlign: TextAlign.right,
                                          onChanged: _onPayerAmountChanged,
                                          style: AppTypography.amountSm(
                                            c.onSurface,
                                          ).copyWith(fontSize: 16),
                                          decoration: InputDecoration(
                                            prefixText: currency.symbol,
                                            hintText: '0',
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 9,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                            if (_payerError != null) ...<Widget>[
                              const SizedBox(height: AppSpacing.sm),
                              _InlineFieldError(message: _payerError!),
                            ],
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    'Split between',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: AppTypography.bodyFamily,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: c.onSurfaceMuted,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                GestureDetector(
                                  onTap: _selectAllSplitMembers,
                                  child: Text(
                                    'Select all',
                                    style: TextStyle(
                                      fontFamily: AppTypography.bodyFamily,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: c.primaryLight,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: members.map((m) {
                                final included = splitIds.contains(m.id);
                                return AppChip(
                                  label: m.name,
                                  icon: included ? Icons.check_rounded : null,
                                  style: included
                                      ? AppChipStyle.selected
                                      : AppChipStyle.neutral,
                                  onTap: () => _toggleSplitMember(m.id),
                                );
                              }).toList(growable: false),
                            ),
                            if (_splitError != null) ...<Widget>[
                              const SizedBox(height: AppSpacing.sm),
                              _InlineFieldError(message: _splitError!),
                            ],
                            const SizedBox(height: AppSpacing.sm + 4),
                            GestureDetector(
                              onTap: _openSplitOptions,
                              child: Row(
                                children: <Widget>[
                                  Icon(
                                    Icons.tune_rounded,
                                    size: 16,
                                    color: c.primaryLight,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Split mode: ${_splitSummaryText()}',
                                      style: TextStyle(
                                        fontFamily: AppTypography.bodyFamily,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: c.primaryLight,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 18,
                                    color: c.onSurfaceMuted,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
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
                  label: widget.isEditing ? 'Update Expense' : 'Save Expense',
                  expand: true,
                  onPressed: _saving ? null : _save,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineFieldError extends StatelessWidget {
  const _InlineFieldError({
    required this.message,
    this.onDarkHero = false,
  });

  final String message;
  final bool onDarkHero;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = onDarkHero ? const Color(0xFFFFB4A8) : c.owes;
    final textColor = onDarkHero ? c.onSurfaceElevated : c.onSurface;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(Icons.error_outline_rounded, size: 15, color: fg),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            message,
            style: TextStyle(
              fontFamily: AppTypography.bodyFamily,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ),
      ],
    );
  }
}

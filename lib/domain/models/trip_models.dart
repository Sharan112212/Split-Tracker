import '../../core/money/currency.dart';
import 'enums.dart';

class TripRecord {
  const TripRecord({
    required this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
    required this.currency,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final DateTime startDate;
  final DateTime endDate;
  final AppCurrency currency;
  final DateTime createdAt;
  final DateTime updatedAt;
}

class MemberRecord {
  const MemberRecord({
    required this.id,
    required this.tripId,
    required this.name,
    required this.isSelf,
    required this.colorIndex,
    required this.sortOrder,
  });

  final String id;
  final String tripId;
  final String name;
  final bool isSelf;
  final int colorIndex;
  final int sortOrder;

  String get displayName => isSelf ? '$name (you)' : name;
}

class PayerShare {
  const PayerShare({
    required this.memberId,
    required this.paidPaise,
  });

  final String memberId;
  final int paidPaise;
}

/// Input spec for calculating a member's share in an expense.
///
/// - For `equal`: [rawInput] is ignored (every included member shares equally).
/// - For `exact`: [rawInput] is the exact share in integer minor units (paise).
/// - For `percent`: [rawInput] is basis points (`100.00% == 10000`).
/// - For `shares`: [rawInput] is a non-negative integer share weight.
class SplitInput {
  const SplitInput({
    required this.memberId,
    this.rawInput = 0,
  });

  final String memberId;
  final int rawInput;
}

/// Computed share persisted to `expense_splits`.
class SplitAllocation {
  const SplitAllocation({
    required this.memberId,
    required this.sharePaise,
    this.rawInput,
  });

  final String memberId;
  final int sharePaise;
  final int? rawInput;
}

class ExpenseRecord {
  const ExpenseRecord({
    required this.id,
    required this.tripId,
    required this.title,
    required this.amountPaise,
    required this.category,
    required this.splitType,
    required this.expenseDate,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
    required this.payers,
    required this.splits,
  });

  final String id;
  final String tripId;
  final String title;
  final int amountPaise;
  final ExpenseCategory category;
  final SplitType splitType;
  final DateTime expenseDate;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<PayerShare> payers;
  final List<SplitAllocation> splits;
}

class ExpenseDraft {
  const ExpenseDraft({
    this.id,
    required this.tripId,
    required this.title,
    required this.amountPaise,
    required this.category,
    required this.splitType,
    required this.expenseDate,
    this.notes = '',
    required this.payers,
    required this.splitInputs,
  });

  final String? id;
  final String tripId;
  final String title;
  final int amountPaise;
  final ExpenseCategory category;
  final SplitType splitType;
  final DateTime expenseDate;
  final String notes;
  final List<PayerShare> payers;
  final List<SplitInput> splitInputs;
}

class SettlementRecord {
  const SettlementRecord({
    required this.id,
    required this.tripId,
    required this.fromMemberId,
    required this.toMemberId,
    required this.amountPaise,
    required this.isPaid,
    this.paidAt,
    required this.createdAt,
  });

  final String id;
  final String tripId;
  final String fromMemberId;
  final String toMemberId;
  final int amountPaise;
  final bool isPaid;
  final DateTime? paidAt;
  final DateTime createdAt;
}

class TripOverview {
  const TripOverview({
    required this.trip,
    required this.members,
    required this.expenseCount,
    required this.totalSpentPaise,
    required this.selfBalancePaise,
    required this.isAllSettled,
  });

  final TripRecord trip;
  final List<MemberRecord> members;
  final int expenseCount;
  final int totalSpentPaise;
  final int selfBalancePaise;
  final bool isAllSettled;
}

/// Complete snapshot of a single trip's data for UI calculations and reports.
class TripBundle {
  const TripBundle({
    required this.trip,
    required this.members,
    required this.expenses,
    required this.settlements,
  });

  final TripRecord trip;
  final List<MemberRecord> members;
  final List<ExpenseRecord> expenses;
  final List<SettlementRecord> settlements;

  MemberRecord? memberById(String id) {
    for (final m in members) {
      if (m.id == id) return m;
    }
    return null;
  }

  MemberRecord? get selfMember {
    for (final m in members) {
      if (m.isSelf) return m;
    }
    return members.isNotEmpty ? members.first : null;
  }

  int get totalSpentPaise =>
      expenses.fold<int>(0, (sum, e) => sum + e.amountPaise);
}

/// Thrown when an expense fails financial validation rules.
class ExpenseValidationException implements Exception {
  const ExpenseValidationException(this.message, {this.code = 'invalid'});

  final String message;
  final String code;

  @override
  String toString() => 'ExpenseValidationException($code): $message';
}

/// Thrown when attempting to remove a member who is referenced by any expense
/// or settlement.
class MemberDeletionBlockedException implements Exception {
  const MemberDeletionBlockedException({
    required this.memberId,
    required this.memberName,
    required this.expenseCount,
    required this.settlementCount,
  });

  final String memberId;
  final String memberName;
  final int expenseCount;
  final int settlementCount;

  String get message {
    final reasons = <String>[];
    if (expenseCount > 0) {
      reasons.add(
        expenseCount == 1 ? '1 expense' : '$expenseCount expenses',
      );
    }
    if (settlementCount > 0) {
      reasons.add(
        settlementCount == 1 ? '1 settlement' : '$settlementCount settlements',
      );
    }
    final detail = reasons.join(' and ');
    return 'Cannot remove $memberName because they appear in $detail. '
        'You can rename them instead, or delete those records first.';
  }

  @override
  String toString() => 'MemberDeletionBlockedException: $message';
}

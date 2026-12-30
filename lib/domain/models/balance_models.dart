import 'enums.dart';
import 'trip_models.dart';

class MemberBalance {
  const MemberBalance({
    required this.member,
    required this.totalPaidPaise,
    required this.totalSharePaise,
    required this.settlementsPaidPaise,
    required this.settlementsReceivedPaise,
    required this.netPaise,
    required this.expenseCount,
  });

  final MemberRecord member;
  final int totalPaidPaise;
  final int totalSharePaise;
  final int settlementsPaidPaise;
  final int settlementsReceivedPaise;

  /// Positive means this member gets money back; negative means they owe money.
  final int netPaise;

  /// Number of expenses this member paid for or participated in.
  final int expenseCount;

  bool get isSettled => netPaise == 0;
  bool get getsBack => netPaise > 0;
  bool get owes => netPaise < 0;
}

class SettlementSuggestion {
  const SettlementSuggestion({
    required this.fromMember,
    required this.toMember,
    required this.amountPaise,
  });

  final MemberRecord fromMember;
  final MemberRecord toMember;
  final int amountPaise;
}

class CategorySummaryItem {
  const CategorySummaryItem({
    required this.category,
    required this.amountPaise,
    required this.percentageBasisPoints,
    required this.expenseCount,
  });

  final ExpenseCategory category;
  final int amountPaise;
  final int percentageBasisPoints;
  final int expenseCount;
}

class DailySummaryItem {
  const DailySummaryItem({
    required this.date,
    required this.dayKey,
    required this.amountPaise,
    required this.expenseCount,
  });

  final DateTime date;
  final String dayKey;
  final int amountPaise;
  final int expenseCount;
}

class TripSummary {
  const TripSummary({
    required this.totalSpentPaise,
    required this.averagePerPersonPaise,
    required this.categories,
    required this.dailyTotals,
  });

  final int totalSpentPaise;
  final int averagePerPersonPaise;
  final List<CategorySummaryItem> categories;
  final List<DailySummaryItem> dailyTotals;
}

import '../../core/utils/date_formatters.dart';
import '../models/balance_models.dart';
import '../models/enums.dart';
import '../models/trip_models.dart';
import 'split_calculator.dart';

/// Pure-Dart category and daily spending summary calculator.
abstract final class SummaryCalculator {
  static TripSummary calculate(TripBundle bundle) {
    final total = bundle.totalSpentPaise;
    final memberCount = bundle.members.length;
    final avgPerPerson = memberCount > 0 ? (total ~/ memberCount) : 0;

    final catTotals = <ExpenseCategory, int>{
      for (final c in ExpenseCategory.values) c: 0,
    };
    final catCounts = <ExpenseCategory, int>{
      for (final c in ExpenseCategory.values) c: 0,
    };
    final dayTotals = <String, int>{};
    final dayCounts = <String, int>{};

    for (final e in bundle.expenses) {
      catTotals[e.category] = catTotals[e.category]! + e.amountPaise;
      catCounts[e.category] = catCounts[e.category]! + 1;

      final key = DateFormatters.dayKey(e.expenseDate);
      dayTotals[key] = (dayTotals[key] ?? 0) + e.amountPaise;
      dayCounts[key] = (dayCounts[key] ?? 0) + 1;
    }

    // Order active categories largest-first, deterministic tie-break by enum order.
    final activeCategories = ExpenseCategory.values
        .where((c) => catTotals[c]! > 0)
        .toList()
      ..sort((a, b) {
        final cmp = catTotals[b]!.compareTo(catTotals[a]!);
        return cmp != 0 ? cmp : a.index.compareTo(b.index);
      });

    final pctAllocations = activeCategories.isEmpty || total <= 0
        ? const <int>[]
        : SplitCalculator.allocateByWeights(
            SplitCalculator.hundredPercentBasisPoints,
            activeCategories.map((c) => catTotals[c]!).toList(),
          );

    final categories = <CategorySummaryItem>[
      for (var i = 0; i < activeCategories.length; i++)
        CategorySummaryItem(
          category: activeCategories[i],
          amountPaise: catTotals[activeCategories[i]]!,
          percentageBasisPoints: pctAllocations[i],
          expenseCount: catCounts[activeCategories[i]]!,
        ),
    ];

    final sortedDayKeys = dayTotals.keys.toList()..sort();
    final dailyTotals = sortedDayKeys
        .map(
          (key) => DailySummaryItem(
            date: DateFormatters.parseDayKey(key),
            dayKey: key,
            amountPaise: dayTotals[key]!,
            expenseCount: dayCounts[key]!,
          ),
        )
        .toList(growable: false);

    return TripSummary(
      totalSpentPaise: total,
      averagePerPersonPaise: avgPerPerson,
      categories: categories,
      dailyTotals: dailyTotals,
    );
  }
}

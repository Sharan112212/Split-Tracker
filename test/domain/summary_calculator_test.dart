import 'package:flutter_test/flutter_test.dart';
import 'package:tripsplit/core/money/currency.dart';
import 'package:tripsplit/domain/logic/summary_calculator.dart';
import 'package:tripsplit/domain/models/enums.dart';
import 'package:tripsplit/domain/models/trip_models.dart';

void main() {
  test('groups category and daily summaries accurately', () {
    final now = DateTime(2026, 12, 13);
    final trip = TripRecord(
      id: 't1',
      name: 'Trip',
      startDate: DateTime(2026, 12, 12),
      endDate: DateTime(2026, 12, 16),
      currency: AppCurrency.inr,
      createdAt: now,
      updatedAt: now,
    );
    final members = <MemberRecord>[
      const MemberRecord(
        id: 'm1',
        tripId: 't1',
        name: 'A',
        isSelf: true,
        colorIndex: 0,
        sortOrder: 0,
      ),
      const MemberRecord(
        id: 'm2',
        tripId: 't1',
        name: 'B',
        isSelf: false,
        colorIndex: 1,
        sortOrder: 1,
      ),
    ];

    final bundle = TripBundle(
      trip: trip,
      members: members,
      settlements: const <SettlementRecord>[],
      expenses: <ExpenseRecord>[
        ExpenseRecord(
          id: 'e1',
          tripId: 't1',
          title: 'Stay',
          amountPaise: 1200000,
          category: ExpenseCategory.stay,
          splitType: SplitType.equal,
          expenseDate: DateTime(2026, 12, 13, 10, 0),
          createdAt: now,
          updatedAt: now,
          payers: const <PayerShare>[PayerShare(memberId: 'm1', paidPaise: 1200000)],
          splits: const <SplitAllocation>[
            SplitAllocation(memberId: 'm1', sharePaise: 600000),
            SplitAllocation(memberId: 'm2', sharePaise: 600000),
          ],
        ),
        ExpenseRecord(
          id: 'e2',
          tripId: 't1',
          title: 'Lunch',
          amountPaise: 300000,
          category: ExpenseCategory.food,
          splitType: SplitType.equal,
          expenseDate: DateTime(2026, 12, 13, 15, 30),
          createdAt: now,
          updatedAt: now,
          payers: const <PayerShare>[PayerShare(memberId: 'm2', paidPaise: 300000)],
          splits: const <SplitAllocation>[
            SplitAllocation(memberId: 'm1', sharePaise: 150000),
            SplitAllocation(memberId: 'm2', sharePaise: 150000),
          ],
        ),
        ExpenseRecord(
          id: 'e3',
          tripId: 't1',
          title: 'Kayaking',
          amountPaise: 450000,
          category: ExpenseCategory.activities,
          splitType: SplitType.equal,
          expenseDate: DateTime(2026, 12, 14, 9, 0),
          createdAt: now,
          updatedAt: now,
          payers: const <PayerShare>[PayerShare(memberId: 'm1', paidPaise: 450000)],
          splits: const <SplitAllocation>[
            SplitAllocation(memberId: 'm1', sharePaise: 225000),
            SplitAllocation(memberId: 'm2', sharePaise: 225000),
          ],
        ),
      ],
    );

    final summary = SummaryCalculator.calculate(bundle);
    expect(summary.totalSpentPaise, 1950000);
    expect(summary.averagePerPersonPaise, 975000);
    expect(summary.categories.first.category, ExpenseCategory.stay);
    expect(
      summary.categories.fold<int>(0, (s, c) => s + c.percentageBasisPoints),
      10000,
    );
    expect(summary.dailyTotals.length, 2);
    expect(summary.dailyTotals[0].dayKey, '2026-12-13');
    expect(summary.dailyTotals[0].amountPaise, 1500000);
    expect(summary.dailyTotals[0].expenseCount, 2);
    expect(summary.dailyTotals[1].dayKey, '2026-12-14');
    expect(summary.dailyTotals[1].amountPaise, 450000);
  });
}

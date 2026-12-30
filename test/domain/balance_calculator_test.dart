import 'package:flutter_test/flutter_test.dart';
import 'package:tripsplit/core/money/currency.dart';
import 'package:tripsplit/domain/logic/balance_calculator.dart';
import 'package:tripsplit/domain/models/enums.dart';
import 'package:tripsplit/domain/models/trip_models.dart';

void main() {
  final now = DateTime(2026, 12, 13);
  final trip = TripRecord(
    id: 'trip1',
    name: 'Test Trip',
    startDate: DateTime(2026, 12, 12),
    endDate: DateTime(2026, 12, 16),
    currency: AppCurrency.inr,
    createdAt: now,
    updatedAt: now,
  );

  MemberRecord member(String id, String name, int order, {bool isSelf = false}) {
    return MemberRecord(
      id: id,
      tripId: trip.id,
      name: name,
      isSelf: isSelf,
      colorIndex: order,
      sortOrder: order,
    );
  }

  final arjun = member('a', 'Arjun', 0, isSelf: true);
  final priya = member('p', 'Priya', 1);
  final rahul = member('r', 'Rahul', 2);
  final karthik = member('k', 'Karthik', 3);
  final sneha = member('s', 'Sneha', 4);
  final allMembers = <MemberRecord>[arjun, priya, rahul, karthik, sneha];

  test('computes exact balances and 3 settlements for reference scenario', () {
    final expenses = <ExpenseRecord>[
      ExpenseRecord(
        id: 'e1',
        tripId: trip.id,
        title: 'Villa',
        amountPaise: 1200000,
        category: ExpenseCategory.stay,
        splitType: SplitType.equal,
        expenseDate: DateTime(2026, 12, 13),
        createdAt: now,
        updatedAt: now,
        payers: const <PayerShare>[PayerShare(memberId: 'a', paidPaise: 1200000)],
        splits: allMembers
            .map((m) => SplitAllocation(memberId: m.id, sharePaise: 240000))
            .toList(),
      ),
      ExpenseRecord(
        id: 'e2',
        tripId: trip.id,
        title: 'Dinner',
        amountPaise: 300000,
        category: ExpenseCategory.food,
        splitType: SplitType.equal,
        expenseDate: DateTime(2026, 12, 13),
        createdAt: now,
        updatedAt: now,
        payers: const <PayerShare>[PayerShare(memberId: 'p', paidPaise: 300000)],
        splits: allMembers
            .map((m) => SplitAllocation(memberId: m.id, sharePaise: 60000))
            .toList(),
      ),
      ExpenseRecord(
        id: 'e3',
        tripId: trip.id,
        title: 'Scooter',
        amountPaise: 160000,
        category: ExpenseCategory.travel,
        splitType: SplitType.equal,
        expenseDate: DateTime(2026, 12, 14),
        createdAt: now,
        updatedAt: now,
        payers: const <PayerShare>[PayerShare(memberId: 'r', paidPaise: 160000)],
        splits: const <SplitAllocation>[
          SplitAllocation(memberId: 'r', sharePaise: 80000),
          SplitAllocation(memberId: 'k', sharePaise: 80000),
        ],
      ),
      ExpenseRecord(
        id: 'e4',
        tripId: trip.id,
        title: 'Scuba',
        amountPaise: 450000,
        category: ExpenseCategory.activities,
        splitType: SplitType.equal,
        expenseDate: DateTime(2026, 12, 14),
        createdAt: now,
        updatedAt: now,
        payers: const <PayerShare>[PayerShare(memberId: 's', paidPaise: 450000)],
        splits: const <SplitAllocation>[
          SplitAllocation(memberId: 's', sharePaise: 150000),
          SplitAllocation(memberId: 'a', sharePaise: 150000),
          SplitAllocation(memberId: 'p', sharePaise: 150000),
        ],
      ),
    ];

    final bundle = TripBundle(
      trip: trip,
      members: allMembers,
      expenses: expenses,
      settlements: const <SettlementRecord>[],
    );

    final balances = BalanceCalculator.calculateBalances(bundle);
    final byId = <String, int>{for (final b in balances) b.member.id: b.netPaise};

    expect(byId['a'], 750000);
    expect(byId['k'], -380000);
    expect(byId['r'], -220000);
    expect(byId['p'], -150000);
    expect(byId['s'], 0);
    expect(balances.fold<int>(0, (s, b) => s + b.netPaise), 0);

    final suggestions = BalanceCalculator.suggestSettlements(balances);
    expect(suggestions.length, 3);
    expect(suggestions[0].fromMember.id, 'k');
    expect(suggestions[0].toMember.id, 'a');
    expect(suggestions[0].amountPaise, 380000);
    expect(suggestions[1].fromMember.id, 'r');
    expect(suggestions[1].amountPaise, 220000);
    expect(suggestions[2].fromMember.id, 'p');
    expect(suggestions[2].amountPaise, 150000);
  });

  test('supports multi-payer expenses and marks paid settlements as settled', () {
    final multiPayerExpense = ExpenseRecord(
      id: 'e1',
      tripId: trip.id,
      title: 'Hotel',
      amountPaise: 100000,
      category: ExpenseCategory.stay,
      splitType: SplitType.equal,
      expenseDate: now,
      createdAt: now,
      updatedAt: now,
      payers: const <PayerShare>[
        PayerShare(memberId: 'a', paidPaise: 70000),
        PayerShare(memberId: 'p', paidPaise: 30000),
      ],
      splits: const <SplitAllocation>[
        SplitAllocation(memberId: 'a', sharePaise: 50000),
        SplitAllocation(memberId: 'p', sharePaise: 50000),
      ],
    );

    final before = BalanceCalculator.calculateBalances(
      TripBundle(
        trip: trip,
        members: <MemberRecord>[arjun, priya],
        expenses: <ExpenseRecord>[multiPayerExpense],
        settlements: const <SettlementRecord>[],
      ),
    );
    expect(before[0].netPaise, 20000);
    expect(before[1].netPaise, -20000);
    expect(BalanceCalculator.isAllSettled(before), isFalse);

    final after = BalanceCalculator.calculateBalances(
      TripBundle(
        trip: trip,
        members: <MemberRecord>[arjun, priya],
        expenses: <ExpenseRecord>[multiPayerExpense],
        settlements: <SettlementRecord>[
          SettlementRecord(
            id: 'st1',
            tripId: trip.id,
            fromMemberId: 'p',
            toMemberId: 'a',
            amountPaise: 20000,
            isPaid: true,
            paidAt: now,
            createdAt: now,
          ),
        ],
      ),
    );
    expect(BalanceCalculator.isAllSettled(after), isTrue);
    expect(BalanceCalculator.suggestSettlements(after), isEmpty);
  });
}

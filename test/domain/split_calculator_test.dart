import 'package:flutter_test/flutter_test.dart';
import 'package:tripsplit/core/money/money_input.dart';
import 'package:tripsplit/domain/logic/split_calculator.dart';
import 'package:tripsplit/domain/models/enums.dart';
import 'package:tripsplit/domain/models/trip_models.dart';

void main() {
  const members = <String>{'a', 'b', 'c', 'd', 'e'};

  ExpenseDraft makeDraft({
    String title = 'Dinner',
    int amountPaise = 10000,
    SplitType splitType = SplitType.equal,
    List<PayerShare>? payers,
    List<SplitInput>? splits,
  }) {
    return ExpenseDraft(
      tripId: 't1',
      title: title,
      amountPaise: amountPaise,
      category: ExpenseCategory.food,
      splitType: splitType,
      expenseDate: DateTime(2026, 12, 13),
      payers: payers ?? <PayerShare>[PayerShare(memberId: 'a', paidPaise: amountPaise)],
      splitInputs: splits ??
          const <SplitInput>[
            SplitInput(memberId: 'a'),
            SplitInput(memberId: 'b'),
            SplitInput(memberId: 'c'),
          ],
    );
  }

  group('MoneyInput parsing', () {
    test('parses amounts to exact minor units without float drift', () {
      expect(MoneyInput.parseMinorUnits('19.99'), 1999);
      expect(MoneyInput.parseMinorUnits('₹21,100'), 2110000);
      expect(MoneyInput.parseMinorUnits('450.5'), 45050);
      expect(MoneyInput.parseMinorUnits('0'), isNull);
      expect(MoneyInput.parseMinorUnits('0', allowZero: true), 0);
      expect(MoneyInput.parseMinorUnits('-10'), isNull);
      expect(MoneyInput.parseMinorUnits('10.123'), isNull);
    });

    test('parses percentages into basis points', () {
      expect(MoneyInput.parseBasisPoints('40'), 4000);
      expect(MoneyInput.parseBasisPoints('33.33%'), 3333);
      expect(MoneyInput.parseBasisPoints('100'), 10000);
      expect(MoneyInput.parseBasisPoints('100.01'), isNull);
      expect(MoneyInput.parseBasisPoints('-5'), isNull);
      expect(MoneyInput.formatPercent(3333), '33.33%');
      expect(MoneyInput.formatPercent(4000), '40%');
    });
  });

  group('SplitCalculator rounding & allocation', () {
    test('equal split distributes remainder paise deterministically', () {
      expect(SplitCalculator.splitEqually(100, 3), <int>[34, 33, 33]);
      expect(SplitCalculator.splitEqually(1000, 7), <int>[143, 143, 143, 143, 143, 143, 142]);
      expect(SplitCalculator.splitEqually(1200000, 5), <int>[240000, 240000, 240000, 240000, 240000]);
    });

    test('auto multi-payer builder preserves exact total', () {
      final payers = SplitCalculator.buildEvenPayers(1000, <String>['a', 'b', 'c']);
      expect(payers.map((p) => p.paidPaise).toList(), <int>[334, 333, 333]);
      expect(payers.fold<int>(0, (s, p) => s + p.paidPaise), 1000);
    });

    test('percent split uses largest-remainder and sums exactly to total', () {
      final alloc = SplitCalculator.validateAndComputeSplits(
        validMemberIds: members,
        draft: makeDraft(
          amountPaise: 10001,
          splitType: SplitType.percent,
          splits: const <SplitInput>[
            SplitInput(memberId: 'a', rawInput: 3333),
            SplitInput(memberId: 'b', rawInput: 3333),
            SplitInput(memberId: 'c', rawInput: 3334),
          ],
        ),
      );
      expect(alloc.fold<int>(0, (s, a) => s + a.sharePaise), 10001);
      expect(alloc.map((a) => a.sharePaise).toList(), <int>[3333, 3333, 3335]);
    });

    test('shares split allocates proportionally and preserves total', () {
      final alloc = SplitCalculator.validateAndComputeSplits(
        validMemberIds: members,
        draft: makeDraft(
          amountPaise: 450000,
          splitType: SplitType.shares,
          splits: const <SplitInput>[
            SplitInput(memberId: 'a', rawInput: 2),
            SplitInput(memberId: 'b', rawInput: 1),
            SplitInput(memberId: 'c', rawInput: 1),
          ],
        ),
      );
      expect(alloc.map((a) => a.sharePaise).toList(), <int>[225000, 112500, 112500]);
      expect(alloc.fold<int>(0, (s, a) => s + a.sharePaise), 450000);
    });

    test('shares split handles uneven weights with remainder', () {
      final alloc = SplitCalculator.allocateByWeights(100, <int>[1, 1, 1]);
      expect(alloc, <int>[34, 33, 33]);
      final uneven = SplitCalculator.allocateByWeights(1000, <int>[1, 2, 3]);
      expect(uneven.fold<int>(0, (s, v) => s + v), 1000);
      expect(uneven, <int>[167, 333, 500]);
    });

    test('handles very large amounts without integer overflow', () {
      final alloc = SplitCalculator.allocateByWeights(
        100000000000, // ₹100 crore in paise
        <int>[3333, 3333, 3334],
      );
      expect(alloc.fold<int>(0, (s, v) => s + v), 100000000000);
    });
  });

  group('Expense validation rules', () {
    test('blocks empty description', () {
      expect(
        () => SplitCalculator.validateAndComputeSplits(
          validMemberIds: members,
          draft: makeDraft(title: '   '),
        ),
        throwsA(
          isA<ExpenseValidationException>()
              .having((e) => e.code, 'code', 'empty_title'),
        ),
      );
    });

    test('blocks zero and negative amounts', () {
      for (final badAmount in <int>[0, -100]) {
        expect(
          () => SplitCalculator.validateAndComputeSplits(
            validMemberIds: members,
            draft: makeDraft(
              amountPaise: badAmount,
              payers: <PayerShare>[PayerShare(memberId: 'a', paidPaise: badAmount)],
            ),
          ),
          throwsA(
            isA<ExpenseValidationException>()
                .having((e) => e.code, 'code', 'non_positive_amount'),
          ),
        );
      }
    });

    test('blocks payer sum mismatch (single and multi-payer)', () {
      expect(
        () => SplitCalculator.validateAndComputeSplits(
          validMemberIds: members,
          draft: makeDraft(
            amountPaise: 10000,
            payers: const <PayerShare>[
              PayerShare(memberId: 'a', paidPaise: 6000),
              PayerShare(memberId: 'b', paidPaise: 3999),
            ],
          ),
        ),
        throwsA(
          isA<ExpenseValidationException>()
              .having((e) => e.code, 'code', 'payer_sum_mismatch'),
        ),
      );
    });

    test('blocks empty, duplicate, and unknown payers', () {
      expect(
        () => SplitCalculator.validateAndComputeSplits(
          validMemberIds: members,
          draft: makeDraft(payers: const <PayerShare>[]),
        ),
        throwsA(
          isA<ExpenseValidationException>()
              .having((e) => e.code, 'code', 'no_payers'),
        ),
      );
      expect(
        () => SplitCalculator.validateAndComputeSplits(
          validMemberIds: members,
          draft: makeDraft(
            payers: const <PayerShare>[
              PayerShare(memberId: 'a', paidPaise: 5000),
              PayerShare(memberId: 'a', paidPaise: 5000),
            ],
          ),
        ),
        throwsA(
          isA<ExpenseValidationException>()
              .having((e) => e.code, 'code', 'duplicate_payer'),
        ),
      );
      expect(
        () => SplitCalculator.validateAndComputeSplits(
          validMemberIds: members,
          draft: makeDraft(
            payers: const <PayerShare>[
              PayerShare(memberId: 'ghost', paidPaise: 10000),
            ],
          ),
        ),
        throwsA(
          isA<ExpenseValidationException>()
              .having((e) => e.code, 'code', 'invalid_payer'),
        ),
      );
    });

    test('blocks exact split mismatch', () {
      expect(
        () => SplitCalculator.validateAndComputeSplits(
          validMemberIds: members,
          draft: makeDraft(
            amountPaise: 10000,
            splitType: SplitType.exact,
            splits: const <SplitInput>[
              SplitInput(memberId: 'a', rawInput: 4000),
              SplitInput(memberId: 'b', rawInput: 5999),
            ],
          ),
        ),
        throwsA(
          isA<ExpenseValidationException>()
              .having((e) => e.code, 'code', 'exact_sum_mismatch'),
        ),
      );
    });

    test('blocks percentages not totaling 100%', () {
      expect(
        () => SplitCalculator.validateAndComputeSplits(
          validMemberIds: members,
          draft: makeDraft(
            amountPaise: 10000,
            splitType: SplitType.percent,
            splits: const <SplitInput>[
              SplitInput(memberId: 'a', rawInput: 5000),
              SplitInput(memberId: 'b', rawInput: 4999),
            ],
          ),
        ),
        throwsA(
          isA<ExpenseValidationException>()
              .having((e) => e.code, 'code', 'percent_sum_mismatch'),
        ),
      );
      expect(
        () => SplitCalculator.validateAndComputeSplits(
          validMemberIds: members,
          draft: makeDraft(
            amountPaise: 10000,
            splitType: SplitType.percent,
            splits: const <SplitInput>[
              SplitInput(memberId: 'a', rawInput: 6000),
              SplitInput(memberId: 'b', rawInput: 5000),
            ],
          ),
        ),
        throwsA(
          isA<ExpenseValidationException>()
              .having((e) => e.code, 'code', 'percent_sum_mismatch'),
        ),
      );
    });

    test('blocks shares totaling zero or negative shares', () {
      expect(
        () => SplitCalculator.validateAndComputeSplits(
          validMemberIds: members,
          draft: makeDraft(
            amountPaise: 10000,
            splitType: SplitType.shares,
            splits: const <SplitInput>[
              SplitInput(memberId: 'a', rawInput: 0),
              SplitInput(memberId: 'b', rawInput: 0),
            ],
          ),
        ),
        throwsA(
          isA<ExpenseValidationException>()
              .having((e) => e.code, 'code', 'zero_shares'),
        ),
      );
      expect(
        () => SplitCalculator.validateAndComputeSplits(
          validMemberIds: members,
          draft: makeDraft(
            amountPaise: 10000,
            splitType: SplitType.shares,
            splits: const <SplitInput>[
              SplitInput(memberId: 'a', rawInput: -1),
              SplitInput(memberId: 'b', rawInput: 2),
            ],
          ),
        ),
        throwsA(
          isA<ExpenseValidationException>()
              .having((e) => e.code, 'code', 'negative_share'),
        ),
      );
    });
  });
}

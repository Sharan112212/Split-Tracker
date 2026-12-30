import '../models/enums.dart';
import '../models/trip_models.dart';

/// Pure-Dart integer-paise split calculation and expense validation engine.
abstract final class SplitCalculator {
  /// Basis points representing exactly 100.00%.
  static const int hundredPercentBasisPoints = 10000;

  /// Splits [totalPaise] equally across [count] slots, distributing the
  /// remainder (`totalPaise % count`) as `+1` paisa to the first slots in order.
  static List<int> splitEqually(int totalPaise, int count) {
    if (count <= 0) {
      throw const ExpenseValidationException(
        'Select at least one member to split between.',
        code: 'empty_split_members',
      );
    }
    if (totalPaise < 0) {
      throw const ExpenseValidationException(
        'Amount cannot be negative.',
        code: 'negative_amount',
      );
    }
    final base = totalPaise ~/ count;
    final remainder = totalPaise % count;
    return List<int>.generate(
      count,
      (i) => base + (i < remainder ? 1 : 0),
      growable: false,
    );
  }

  /// Auto-splits [totalPaise] evenly across [payerMemberIds] for multi-payer
  /// convenience, preserving exact totals via remainder distribution.
  static List<PayerShare> buildEvenPayers(
    int totalPaise,
    List<String> payerMemberIds,
  ) {
    if (payerMemberIds.isEmpty) return const <PayerShare>[];
    final amounts = splitEqually(totalPaise, payerMemberIds.length);
    return List<PayerShare>.generate(
      payerMemberIds.length,
      (i) => PayerShare(
        memberId: payerMemberIds[i],
        paidPaise: amounts[i],
      ),
      growable: false,
    );
  }

  /// Allocates [totalPaise] proportionally to integer [weights] using the
  /// largest-remainder method with [BigInt] arithmetic and deterministic
  /// index-order tie-breaking. Always sums to [totalPaise].
  static List<int> allocateByWeights(int totalPaise, List<int> weights) {
    if (weights.isEmpty) {
      throw const ExpenseValidationException(
        'Select at least one member to split between.',
        code: 'empty_split_members',
      );
    }
    if (totalPaise < 0) {
      throw const ExpenseValidationException(
        'Amount cannot be negative.',
        code: 'negative_amount',
      );
    }
    var weightSum = 0;
    for (final w in weights) {
      if (w < 0) {
        throw const ExpenseValidationException(
          'Split values cannot be negative.',
          code: 'negative_weight',
        );
      }
      weightSum += w;
    }
    if (weightSum <= 0) {
      throw const ExpenseValidationException(
        'Total shares must be greater than zero.',
        code: 'zero_weight_sum',
      );
    }

    final bigTotal = BigInt.from(totalPaise);
    final bigSum = BigInt.from(weightSum);

    final floors = List<int>.filled(weights.length, 0);
    final remainders = <({int index, BigInt rem})>[];
    var allocated = 0;

    for (var i = 0; i < weights.length; i++) {
      final numerator = bigTotal * BigInt.from(weights[i]);
      final q = (numerator ~/ bigSum).toInt();
      final r = numerator % bigSum;
      floors[i] = q;
      allocated += q;
      remainders.add((index: i, rem: r));
    }

    final leftover = totalPaise - allocated;
    if (leftover > 0) {
      remainders.sort((a, b) {
        final cmp = b.rem.compareTo(a.rem);
        return cmp != 0 ? cmp : a.index.compareTo(b.index);
      });
      for (var i = 0; i < leftover; i++) {
        floors[remainders[i].index] += 1;
      }
    }

    return floors;
  }

  /// Computes a live preview of [SplitAllocation]s for UI feedback without
  /// throwing on incomplete exact/percent/share inputs.
  static List<SplitAllocation> previewAllocations({
    required int totalPaise,
    required SplitType splitType,
    required List<SplitInput> inputs,
  }) {
    if (inputs.isEmpty || totalPaise <= 0) {
      return inputs
          .map(
            (i) => SplitAllocation(
              memberId: i.memberId,
              sharePaise: 0,
              rawInput: i.rawInput,
            ),
          )
          .toList(growable: false);
    }

    switch (splitType) {
      case SplitType.equal:
        final shares = splitEqually(totalPaise, inputs.length);
        return List<SplitAllocation>.generate(
          inputs.length,
          (i) => SplitAllocation(
            memberId: inputs[i].memberId,
            sharePaise: shares[i],
            rawInput: 1,
          ),
          growable: false,
        );
      case SplitType.exact:
        return inputs
            .map(
              (i) => SplitAllocation(
                memberId: i.memberId,
                sharePaise: i.rawInput < 0 ? 0 : i.rawInput,
                rawInput: i.rawInput,
              ),
            )
            .toList(growable: false);
      case SplitType.percent:
        final sum = inputs.fold<int>(0, (s, i) => s + (i.rawInput > 0 ? i.rawInput : 0));
        if (sum <= 0) {
          return inputs
              .map(
                (i) => SplitAllocation(
                  memberId: i.memberId,
                  sharePaise: 0,
                  rawInput: i.rawInput,
                ),
              )
              .toList(growable: false);
        }
        final weights = inputs.map((i) => i.rawInput > 0 ? i.rawInput : 0).toList();
        final targetPaise = sum == hundredPercentBasisPoints
            ? totalPaise
            : ((BigInt.from(totalPaise) * BigInt.from(sum)) ~/
                    BigInt.from(hundredPercentBasisPoints))
                .toInt();
        final shares = allocateByWeights(targetPaise, weights);
        return List<SplitAllocation>.generate(
          inputs.length,
          (i) => SplitAllocation(
            memberId: inputs[i].memberId,
            sharePaise: shares[i],
            rawInput: inputs[i].rawInput,
          ),
          growable: false,
        );
      case SplitType.shares:
        final weights = inputs.map((i) => i.rawInput > 0 ? i.rawInput : 0).toList();
        final sum = weights.fold<int>(0, (s, w) => s + w);
        if (sum <= 0) {
          return inputs
              .map(
                (i) => SplitAllocation(
                  memberId: i.memberId,
                  sharePaise: 0,
                  rawInput: i.rawInput,
                ),
              )
              .toList(growable: false);
        }
        final shares = allocateByWeights(totalPaise, weights);
        return List<SplitAllocation>.generate(
          inputs.length,
          (i) => SplitAllocation(
            memberId: inputs[i].memberId,
            sharePaise: shares[i],
            rawInput: inputs[i].rawInput,
          ),
          growable: false,
        );
    }
  }

  /// Validates an [ExpenseDraft] thoroughly and returns computed
  /// [SplitAllocation]s whose sum is guaranteed to equal `draft.amountPaise`.
  ///
  /// Throws [ExpenseValidationException] if any rule is violated:
  /// - Non-empty title
  /// - `amountPaise > 0`
  /// - At least one unique valid payer, all `paidPaise >= 0`, sum == `amountPaise`
  /// - At least one unique valid split member
  /// - Exact amounts sum == `amountPaise`
  /// - Percentages (basis points) sum == `10000` (100.00%)
  /// - Shares are non-negative and total > 0
  static List<SplitAllocation> validateAndComputeSplits({
    required ExpenseDraft draft,
    required Set<String> validMemberIds,
  }) {
    if (draft.title.trim().isEmpty) {
      throw const ExpenseValidationException(
        'Enter a description for this expense.',
        code: 'empty_title',
      );
    }
    if (draft.amountPaise <= 0) {
      throw const ExpenseValidationException(
        'Expense amount must be greater than zero.',
        code: 'non_positive_amount',
      );
    }

    // Validate payers
    if (draft.payers.isEmpty) {
      throw const ExpenseValidationException(
        'Choose at least one payer.',
        code: 'no_payers',
      );
    }
    final seenPayers = <String>{};
    var paidSum = 0;
    for (final p in draft.payers) {
      if (!validMemberIds.contains(p.memberId)) {
        throw const ExpenseValidationException(
          'One or more payers do not belong to this trip.',
          code: 'invalid_payer',
        );
      }
      if (!seenPayers.add(p.memberId)) {
        throw const ExpenseValidationException(
          'Each payer can only be listed once.',
          code: 'duplicate_payer',
        );
      }
      if (p.paidPaise < 0) {
        throw const ExpenseValidationException(
          'Payer amounts cannot be negative.',
          code: 'negative_payer_amount',
        );
      }
      paidSum += p.paidPaise;
    }
    if (paidSum != draft.amountPaise) {
      throw const ExpenseValidationException(
        'Payer amounts must add up to the total expense amount.',
        code: 'payer_sum_mismatch',
      );
    }

    // Validate split participants
    if (draft.splitInputs.isEmpty) {
      throw const ExpenseValidationException(
        'Choose at least one member to split between.',
        code: 'no_split_members',
      );
    }
    final seenSplit = <String>{};
    for (final s in draft.splitInputs) {
      if (!validMemberIds.contains(s.memberId)) {
        throw const ExpenseValidationException(
          'One or more split members do not belong to this trip.',
          code: 'invalid_split_member',
        );
      }
      if (!seenSplit.add(s.memberId)) {
        throw const ExpenseValidationException(
          'Each member can only appear once in a split.',
          code: 'duplicate_split_member',
        );
      }
    }

    switch (draft.splitType) {
      case SplitType.equal:
        final shares = splitEqually(draft.amountPaise, draft.splitInputs.length);
        return List<SplitAllocation>.generate(
          draft.splitInputs.length,
          (i) => SplitAllocation(
            memberId: draft.splitInputs[i].memberId,
            sharePaise: shares[i],
            rawInput: 1,
          ),
          growable: false,
        );

      case SplitType.exact:
        var exactSum = 0;
        for (final s in draft.splitInputs) {
          if (s.rawInput < 0) {
            throw const ExpenseValidationException(
              'Exact split amounts cannot be negative.',
              code: 'negative_exact_amount',
            );
          }
          exactSum += s.rawInput;
        }
        if (exactSum != draft.amountPaise) {
          throw const ExpenseValidationException(
            'Exact split amounts must add up to the total expense amount.',
            code: 'exact_sum_mismatch',
          );
        }
        return draft.splitInputs
            .map(
              (s) => SplitAllocation(
                memberId: s.memberId,
                sharePaise: s.rawInput,
                rawInput: s.rawInput,
              ),
            )
            .toList(growable: false);

      case SplitType.percent:
        var bpsSum = 0;
        final weights = <int>[];
        for (final s in draft.splitInputs) {
          if (s.rawInput < 0) {
            throw const ExpenseValidationException(
              'Percentages cannot be negative.',
              code: 'negative_percent',
            );
          }
          bpsSum += s.rawInput;
          weights.add(s.rawInput);
        }
        if (bpsSum != hundredPercentBasisPoints) {
          throw const ExpenseValidationException(
            'Percentages must add up to exactly 100%.',
            code: 'percent_sum_mismatch',
          );
        }
        final shares = allocateByWeights(draft.amountPaise, weights);
        return List<SplitAllocation>.generate(
          draft.splitInputs.length,
          (i) => SplitAllocation(
            memberId: draft.splitInputs[i].memberId,
            sharePaise: shares[i],
            rawInput: weights[i],
          ),
          growable: false,
        );

      case SplitType.shares:
        var shareSum = 0;
        final weights = <int>[];
        for (final s in draft.splitInputs) {
          if (s.rawInput < 0) {
            throw const ExpenseValidationException(
              'Share counts cannot be negative.',
              code: 'negative_share',
            );
          }
          shareSum += s.rawInput;
          weights.add(s.rawInput);
        }
        if (shareSum <= 0) {
          throw const ExpenseValidationException(
            'Total shares must be greater than zero.',
            code: 'zero_shares',
          );
        }
        final shares = allocateByWeights(draft.amountPaise, weights);
        return List<SplitAllocation>.generate(
          draft.splitInputs.length,
          (i) => SplitAllocation(
            memberId: draft.splitInputs[i].memberId,
            sharePaise: shares[i],
            rawInput: weights[i],
          ),
          growable: false,
        );
    }
  }
}

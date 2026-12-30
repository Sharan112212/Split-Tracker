import 'dart:math' as math;

import '../models/balance_models.dart';
import '../models/trip_models.dart';

/// Pure-Dart balance and minimum-transfer settlement calculator.
abstract final class BalanceCalculator {
  /// Calculates net balances for every member in [bundle].
  ///
  /// Formula per member:
  /// `net = totalPaid - totalShare + settlementsPaid - settlementsReceived`.
  static List<MemberBalance> calculateBalances(TripBundle bundle) {
    final paid = <String, int>{for (final m in bundle.members) m.id: 0};
    final share = <String, int>{for (final m in bundle.members) m.id: 0};
    final settledOut = <String, int>{for (final m in bundle.members) m.id: 0};
    final settledIn = <String, int>{for (final m in bundle.members) m.id: 0};
    final expenseSets = <String, Set<String>>{
      for (final m in bundle.members) m.id: <String>{},
    };

    for (final e in bundle.expenses) {
      for (final p in e.payers) {
        if (paid.containsKey(p.memberId)) {
          paid[p.memberId] = paid[p.memberId]! + p.paidPaise;
          if (p.paidPaise > 0) expenseSets[p.memberId]!.add(e.id);
        }
      }
      for (final s in e.splits) {
        if (share.containsKey(s.memberId)) {
          share[s.memberId] = share[s.memberId]! + s.sharePaise;
          if (s.sharePaise > 0) expenseSets[s.memberId]!.add(e.id);
        }
      }
    }

    for (final st in bundle.settlements) {
      if (!st.isPaid) continue;
      if (settledOut.containsKey(st.fromMemberId)) {
        settledOut[st.fromMemberId] = settledOut[st.fromMemberId]! + st.amountPaise;
      }
      if (settledIn.containsKey(st.toMemberId)) {
        settledIn[st.toMemberId] = settledIn[st.toMemberId]! + st.amountPaise;
      }
    }

    return bundle.members
        .map((m) {
          final p = paid[m.id]!;
          final s = share[m.id]!;
          final out = settledOut[m.id]!;
          final inc = settledIn[m.id]!;
          return MemberBalance(
            member: m,
            totalPaidPaise: p,
            totalSharePaise: s,
            settlementsPaidPaise: out,
            settlementsReceivedPaise: inc,
            netPaise: p - s + out - inc,
            expenseCount: expenseSets[m.id]!.length,
          );
        })
        .toList(growable: false);
  }

  /// Computes a compact set of transfers that settles all non-zero balances.
  ///
  /// Uses greedy largest-debtor ↔ largest-creditor matching with deterministic
  /// tie-breaking by `sortOrder` and `member.id`, producing at most `N - 1`
  /// transfers (and fewer whenever exact opposing amounts match).
  static List<SettlementSuggestion> suggestSettlements(
    List<MemberBalance> balances,
  ) {
    final creditors = <({MemberRecord member, int remaining})>[];
    final debtors = <({MemberRecord member, int remaining})>[];

    for (final b in balances) {
      if (b.netPaise > 0) {
        creditors.add((member: b.member, remaining: b.netPaise));
      } else if (b.netPaise < 0) {
        debtors.add((member: b.member, remaining: -b.netPaise));
      }
    }

    int compareDesc(
      ({MemberRecord member, int remaining}) a,
      ({MemberRecord member, int remaining}) b,
    ) {
      final byAmt = b.remaining.compareTo(a.remaining);
      if (byAmt != 0) return byAmt;
      final byOrder = a.member.sortOrder.compareTo(b.member.sortOrder);
      if (byOrder != 0) return byOrder;
      return a.member.id.compareTo(b.member.id);
    }

    final suggestions = <SettlementSuggestion>[];

    while (creditors.isNotEmpty && debtors.isNotEmpty) {
      creditors.sort(compareDesc);
      debtors.sort(compareDesc);

      final c = creditors.first;
      final d = debtors.first;
      final amount = math.min(c.remaining, d.remaining);

      if (amount > 0) {
        suggestions.add(
          SettlementSuggestion(
            fromMember: d.member,
            toMember: c.member,
            amountPaise: amount,
          ),
        );
      }

      final cRem = c.remaining - amount;
      final dRem = d.remaining - amount;

      creditors.removeAt(0);
      debtors.removeAt(0);

      if (cRem > 0) creditors.add((member: c.member, remaining: cRem));
      if (dRem > 0) debtors.add((member: d.member, remaining: dRem));
    }

    return suggestions;
  }

  /// Returns `true` when every member's net balance is zero.
  static bool isAllSettled(List<MemberBalance> balances) =>
      balances.every((b) => b.netPaise == 0);

  /// Total positive balance remaining to be transferred across the group.
  static int totalRemainingToSettle(List<MemberBalance> balances) => balances
      .where((b) => b.netPaise > 0)
      .fold<int>(0, (sum, b) => sum + b.netPaise);
}

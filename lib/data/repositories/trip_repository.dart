import 'package:drift/drift.dart';

import '../../core/money/currency.dart';
import '../../core/utils/date_formatters.dart';
import '../../core/utils/id_generator.dart';
import '../../domain/logic/balance_calculator.dart';
import '../../domain/logic/split_calculator.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/trip_models.dart';
import '../database/app_database.dart';

class NewMemberDraft {
  const NewMemberDraft({
    required this.name,
    this.isSelf = false,
  });

  final String name;
  final bool isSelf;
}

/// Offline Drift repository for Trips, Members, Expenses, and Settlements.
///
/// Enforces:
/// - Never cascade-deleting a member's payments, splits, or settlements.
/// - Blocking member deletion if referenced by any expense or settlement.
/// - Allowing renaming members at any time.
/// - Allowing deleting an entire trip along with all its records atomically.
/// - Validating every expense before insert or update.
class TripRepository {
  TripRepository(this._db);

  final AppDatabase _db;

  /// Reactive list of all trips ordered by most recently updated.
  Stream<List<TripOverview>> watchTripOverviews() {
    final query = _db.select(_db.trips)
      ..orderBy(<OrderingTerm Function(Trips)>[
        (t) => OrderingTerm.desc(t.updatedAt),
        (t) => OrderingTerm.desc(t.createdAt),
      ]);
    return query.watch().asyncMap((trips) async {
      final result = <TripOverview>[];
      for (final t in trips) {
        final bundle = await getTripBundle(t.id);
        if (bundle == null) continue;
        final balances = BalanceCalculator.calculateBalances(bundle);
        final self = bundle.selfMember;
        final selfNet = self == null
            ? 0
            : balances
                .firstWhere(
                  (b) => b.member.id == self.id,
                  orElse: () => balances.first,
                )
                .netPaise;
        result.add(
          TripOverview(
            trip: bundle.trip,
            members: bundle.members,
            expenseCount: bundle.expenses.length,
            totalSpentPaise: bundle.totalSpentPaise,
            selfBalancePaise: selfNet,
            isAllSettled: BalanceCalculator.isAllSettled(balances),
          ),
        );
      }
      return result;
    });
  }

  /// Watches a single trip bundle (refreshes on any trip/member/expense/settlement write).
  Stream<TripBundle?> watchTripBundle(String tripId) {
    final triggerTables = <TableInfo<Table, Object?>>[
      _db.trips,
      _db.members,
      _db.expenses,
      _db.expensePayers,
      _db.expenseSplits,
      _db.settlements,
    ];
    return _db
        .customSelect(
          'SELECT 1',
          readsFrom: triggerTables.toSet(),
        )
        .watch()
        .asyncMap((_) => getTripBundle(tripId));
  }

  Future<List<TripRecord>> getAllTrips() async {
    final rows = await (_db.select(_db.trips)
          ..orderBy(<OrderingTerm Function(Trips)>[
            (t) => OrderingTerm.desc(t.updatedAt),
          ]))
        .get();
    return rows.map(_mapTrip).toList(growable: false);
  }

  Future<TripBundle?> getTripBundle(String tripId) async {
    final tripRow = await (_db.select(_db.trips)
          ..where((t) => t.id.equals(tripId)))
        .getSingleOrNull();
    if (tripRow == null) return null;

    final memberRows = await (_db.select(_db.members)
          ..where((m) => m.tripId.equals(tripId))
          ..orderBy(<OrderingTerm Function(Members)>[
            (m) => OrderingTerm.asc(m.sortOrder),
            (m) => OrderingTerm.asc(m.name),
          ]))
        .get();

    final expenseRows = await (_db.select(_db.expenses)
          ..where((e) => e.tripId.equals(tripId))
          ..orderBy(<OrderingTerm Function(Expenses)>[
            (e) => OrderingTerm.desc(e.expenseDate),
            (e) => OrderingTerm.desc(e.createdAt),
          ]))
        .get();

    final expenseIds = expenseRows.map((e) => e.id).toList(growable: false);

    final payerRows = expenseIds.isEmpty
        ? const <ExpensePayer>[]
        : await (_db.select(_db.expensePayers)
              ..where((p) => p.expenseId.isIn(expenseIds)))
            .get();

    final splitRows = expenseIds.isEmpty
        ? const <ExpenseSplit>[]
        : await (_db.select(_db.expenseSplits)
              ..where((s) => s.expenseId.isIn(expenseIds)))
            .get();

    final settlementRows = await (_db.select(_db.settlements)
          ..where((st) => st.tripId.equals(tripId))
          ..orderBy(<OrderingTerm Function(Settlements)>[
            (st) => OrderingTerm.desc(st.paidAt),
            (st) => OrderingTerm.desc(st.createdAt),
          ]))
        .get();

    final payersByExpense = <String, List<PayerShare>>{};
    for (final p in payerRows) {
      payersByExpense
          .putIfAbsent(p.expenseId, () => <PayerShare>[])
          .add(PayerShare(memberId: p.memberId, paidPaise: p.paidPaise));
    }

    final splitsByExpense = <String, List<SplitAllocation>>{};
    for (final s in splitRows) {
      splitsByExpense
          .putIfAbsent(s.expenseId, () => <SplitAllocation>[])
          .add(
            SplitAllocation(
              memberId: s.memberId,
              sharePaise: s.sharePaise,
              rawInput: s.rawInput,
            ),
          );
    }

    // Keep payer & split lists in deterministic member sortOrder.
    final memberOrder = <String, int>{
      for (final m in memberRows) m.id: m.sortOrder,
    };

    final expenses = expenseRows.map((e) {
      final payers = List<PayerShare>.from(payersByExpense[e.id] ?? const [])
        ..sort(
          (a, b) => (memberOrder[a.memberId] ?? 0)
              .compareTo(memberOrder[b.memberId] ?? 0),
        );
      final splits = List<SplitAllocation>.from(splitsByExpense[e.id] ?? const [])
        ..sort(
          (a, b) => (memberOrder[a.memberId] ?? 0)
              .compareTo(memberOrder[b.memberId] ?? 0),
        );
      return ExpenseRecord(
        id: e.id,
        tripId: e.tripId,
        title: e.title,
        amountPaise: e.amountPaise,
        category: ExpenseCategory.fromId(e.category),
        splitType: SplitType.fromId(e.splitType),
        expenseDate: e.expenseDate,
        notes: e.notes,
        createdAt: e.createdAt,
        updatedAt: e.updatedAt,
        payers: payers,
        splits: splits,
      );
    }).toList(growable: false);

    return TripBundle(
      trip: _mapTrip(tripRow),
      members: memberRows.map(_mapMember).toList(growable: false),
      expenses: expenses,
      settlements: settlementRows.map(_mapSettlement).toList(growable: false),
    );
  }

  /// Creates a trip with its initial members inside a single transaction.
  Future<TripRecord> createTrip({
    required String name,
    required DateTime startDate,
    required DateTime endDate,
    required AppCurrency currency,
    required List<NewMemberDraft> members,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Trip name cannot be empty.');
    }
    final validMembers = members
        .where((m) => m.name.trim().isNotEmpty)
        .toList(growable: false);
    if (validMembers.isEmpty) {
      throw ArgumentError('Add at least one member to the trip.');
    }

    final id = IdGenerator.newId();
    final now = DateTime.now();
    final start = DateFormatters.dateOnly(startDate);
    final end = DateFormatters.dateOnly(endDate).isBefore(start)
        ? start
        : DateFormatters.dateOnly(endDate);

    await _db.transaction(() async {
      await _db.into(_db.trips).insert(
            TripsCompanion.insert(
              id: id,
              name: trimmedName,
              startDate: start,
              endDate: end,
              currencyCode: Value(currency.code),
              createdAt: now,
              updatedAt: now,
            ),
          );

      for (var i = 0; i < validMembers.length; i++) {
        final m = validMembers[i];
        await _db.into(_db.members).insert(
              MembersCompanion.insert(
                id: IdGenerator.newId(),
                tripId: id,
                name: m.name.trim(),
                isSelf: Value(m.isSelf),
                colorIndex: Value(i),
                sortOrder: Value(i),
              ),
            );
      }
    });

    return TripRecord(
      id: id,
      name: trimmedName,
      startDate: start,
      endDate: end,
      currency: currency,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<void> updateTrip({
    required String tripId,
    required String name,
    required DateTime startDate,
    required DateTime endDate,
    required AppCurrency currency,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Trip name cannot be empty.');
    }
    final start = DateFormatters.dateOnly(startDate);
    final end = DateFormatters.dateOnly(endDate).isBefore(start)
        ? start
        : DateFormatters.dateOnly(endDate);

    await (_db.update(_db.trips)..where((t) => t.id.equals(tripId))).write(
      TripsCompanion(
        name: Value(trimmedName),
        startDate: Value(start),
        endDate: Value(end),
        currencyCode: Value(currency.code),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Deletes an entire trip along with all its members, expenses, payers,
  /// splits, and settlements inside a single atomic transaction.
  Future<void> deleteTrip(String tripId) async {
    await _db.transaction(() async {
      final expenseRows = await (_db.select(_db.expenses)
            ..where((e) => e.tripId.equals(tripId)))
          .get();
      final expenseIds = expenseRows.map((e) => e.id).toList(growable: false);

      // Delete child references before members because member FKs use RESTRICT.
      await (_db.delete(_db.settlements)
            ..where((s) => s.tripId.equals(tripId)))
          .go();
      if (expenseIds.isNotEmpty) {
        await (_db.delete(_db.expensePayers)
              ..where((p) => p.expenseId.isIn(expenseIds)))
            .go();
        await (_db.delete(_db.expenseSplits)
              ..where((s) => s.expenseId.isIn(expenseIds)))
            .go();
      }
      await (_db.delete(_db.expenses)..where((e) => e.tripId.equals(tripId)))
          .go();
      await (_db.delete(_db.members)..where((m) => m.tripId.equals(tripId)))
          .go();
      await (_db.delete(_db.trips)..where((t) => t.id.equals(tripId))).go();
    });
  }

  /// Adds a new member to an existing trip.
  Future<MemberRecord> addMember({
    required String tripId,
    required String name,
    bool isSelf = false,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Member name cannot be empty.');
    }

    final existing = await (_db.select(_db.members)
          ..where((m) => m.tripId.equals(tripId)))
        .get();
    final nextOrder = existing.isEmpty
        ? 0
        : existing.map((m) => m.sortOrder).reduce((a, b) => a > b ? a : b) + 1;
    final id = IdGenerator.newId();

    await _db.transaction(() async {
      await _db.into(_db.members).insert(
            MembersCompanion.insert(
              id: id,
              tripId: tripId,
              name: trimmed,
              isSelf: Value(isSelf),
              colorIndex: Value(nextOrder),
              sortOrder: Value(nextOrder),
            ),
          );
      await _touchTrip(tripId);
    });

    return MemberRecord(
      id: id,
      tripId: tripId,
      name: trimmed,
      isSelf: isSelf,
      colorIndex: nextOrder,
      sortOrder: nextOrder,
    );
  }

  /// Renaming a member is always allowed, even if they appear in expenses/settlements.
  Future<void> renameMember({
    required String memberId,
    required String newName,
  }) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Member name cannot be empty.');
    }
    final member = await (_db.select(_db.members)
          ..where((m) => m.id.equals(memberId)))
        .getSingleOrNull();
    if (member == null) return;

    await _db.transaction(() async {
      await (_db.update(_db.members)..where((m) => m.id.equals(memberId)))
          .write(MembersCompanion(name: Value(trimmed)));
      await _touchTrip(member.tripId);
    });
  }

  /// Deletes a member ONLY if they do not appear in any expense payer row,
  /// expense split row, or settlement row.
  ///
  /// Throws [MemberDeletionBlockedException] explaining why if referenced.
  Future<void> deleteMember(String memberId) async {
    await _db.transaction(() async {
      final member = await (_db.select(_db.members)
            ..where((m) => m.id.equals(memberId)))
          .getSingleOrNull();
      if (member == null) return;

      final payerRows = await (_db.select(_db.expensePayers)
            ..where((p) => p.memberId.equals(memberId)))
          .get();
      final splitRows = await (_db.select(_db.expenseSplits)
            ..where((s) => s.memberId.equals(memberId)))
          .get();

      final referencedExpenseIds = <String>{
        ...payerRows.map((p) => p.expenseId),
        ...splitRows.map((s) => s.expenseId),
      };

      final settlementRows = await (_db.select(_db.settlements)
            ..where(
              (st) =>
                  st.fromMemberId.equals(memberId) |
                  st.toMemberId.equals(memberId),
            ))
          .get();

      if (referencedExpenseIds.isNotEmpty || settlementRows.isNotEmpty) {
        throw MemberDeletionBlockedException(
          memberId: member.id,
          memberName: member.name,
          expenseCount: referencedExpenseIds.length,
          settlementCount: settlementRows.length,
        );
      }

      await (_db.delete(_db.members)..where((m) => m.id.equals(memberId))).go();
      await _touchTrip(member.tripId);
    });
  }

  /// Returns how many expenses & settlements currently reference [memberId].
  Future<({int expenseCount, int settlementCount})> getMemberUsage(
    String memberId,
  ) async {
    final payerRows = await (_db.select(_db.expensePayers)
          ..where((p) => p.memberId.equals(memberId)))
        .get();
    final splitRows = await (_db.select(_db.expenseSplits)
          ..where((s) => s.memberId.equals(memberId)))
        .get();
    final expenseIds = <String>{
      ...payerRows.map((p) => p.expenseId),
      ...splitRows.map((s) => s.expenseId),
    };
    final settlementRows = await (_db.select(_db.settlements)
          ..where(
            (st) =>
                st.fromMemberId.equals(memberId) |
                st.toMemberId.equals(memberId),
          ))
        .get();
    return (
      expenseCount: expenseIds.length,
      settlementCount: settlementRows.length,
    );
  }

  /// Validates and creates or updates an expense atomically.
  Future<ExpenseRecord> saveExpense(ExpenseDraft draft) async {
    final members = await (_db.select(_db.members)
          ..where((m) => m.tripId.equals(draft.tripId)))
        .get();
    final validMemberIds = members.map((m) => m.id).toSet();

    final allocations = SplitCalculator.validateAndComputeSplits(
      draft: draft,
      validMemberIds: validMemberIds,
    );

    final now = DateTime.now();
    final expenseId = draft.id ?? IdGenerator.newId();
    final normalizedDate = DateFormatters.dateOnly(draft.expenseDate);
    DateTime createdAt = now;

    await _db.transaction(() async {
      final existing = draft.id == null
          ? null
          : await (_db.select(_db.expenses)
                ..where((e) => e.id.equals(draft.id!)))
              .getSingleOrNull();

      if (existing == null) {
        await _db.into(_db.expenses).insert(
              ExpensesCompanion.insert(
                id: expenseId,
                tripId: draft.tripId,
                title: draft.title.trim(),
                amountPaise: draft.amountPaise,
                category: draft.category.id,
                splitType: draft.splitType.id,
                expenseDate: normalizedDate,
                notes: Value(draft.notes.trim()),
                createdAt: now,
                updatedAt: now,
              ),
            );
      } else {
        createdAt = existing.createdAt;
        await (_db.update(_db.expenses)..where((e) => e.id.equals(expenseId)))
            .write(
          ExpensesCompanion(
            title: Value(draft.title.trim()),
            amountPaise: Value(draft.amountPaise),
            category: Value(draft.category.id),
            splitType: Value(draft.splitType.id),
            expenseDate: Value(normalizedDate),
            notes: Value(draft.notes.trim()),
            updatedAt: Value(now),
          ),
        );
        await (_db.delete(_db.expensePayers)
              ..where((p) => p.expenseId.equals(expenseId)))
            .go();
        await (_db.delete(_db.expenseSplits)
              ..where((s) => s.expenseId.equals(expenseId)))
            .go();
      }

      for (final p in draft.payers) {
        if (p.paidPaise == 0 && draft.payers.length > 1) continue;
        await _db.into(_db.expensePayers).insert(
              ExpensePayersCompanion.insert(
                expenseId: expenseId,
                memberId: p.memberId,
                paidPaise: p.paidPaise,
              ),
            );
      }

      for (final s in allocations) {
        await _db.into(_db.expenseSplits).insert(
              ExpenseSplitsCompanion.insert(
                expenseId: expenseId,
                memberId: s.memberId,
                sharePaise: s.sharePaise,
                rawInput: Value(s.rawInput),
              ),
            );
      }

      await _touchTrip(draft.tripId);
    });

    return ExpenseRecord(
      id: expenseId,
      tripId: draft.tripId,
      title: draft.title.trim(),
      amountPaise: draft.amountPaise,
      category: draft.category,
      splitType: draft.splitType,
      expenseDate: normalizedDate,
      notes: draft.notes.trim(),
      createdAt: createdAt,
      updatedAt: now,
      payers: draft.payers,
      splits: allocations,
    );
  }

  Future<void> deleteExpense(String expenseId) async {
    await _db.transaction(() async {
      final row = await (_db.select(_db.expenses)
            ..where((e) => e.id.equals(expenseId)))
          .getSingleOrNull();
      if (row == null) return;
      await (_db.delete(_db.expenses)..where((e) => e.id.equals(expenseId)))
          .go();
      await _touchTrip(row.tripId);
    });
  }

  /// Marks a settlement transfer as paid, immediately updating balances.
  Future<SettlementRecord> recordSettlement({
    required String tripId,
    required String fromMemberId,
    required String toMemberId,
    required int amountPaise,
  }) async {
    if (amountPaise <= 0) {
      throw const ExpenseValidationException(
        'Settlement amount must be greater than zero.',
        code: 'non_positive_settlement',
      );
    }
    if (fromMemberId == toMemberId) {
      throw const ExpenseValidationException(
        'A member cannot settle with themselves.',
        code: 'self_settlement',
      );
    }

    final id = IdGenerator.newId();
    final now = DateTime.now();

    await _db.transaction(() async {
      await _db.into(_db.settlements).insert(
            SettlementsCompanion.insert(
              id: id,
              tripId: tripId,
              fromMemberId: fromMemberId,
              toMemberId: toMemberId,
              amountPaise: amountPaise,
              isPaid: const Value(true),
              paidAt: Value(now),
              createdAt: now,
            ),
          );
      await _touchTrip(tripId);
    });

    return SettlementRecord(
      id: id,
      tripId: tripId,
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amountPaise: amountPaise,
      isPaid: true,
      paidAt: now,
      createdAt: now,
    );
  }

  Future<void> deleteSettlement(String settlementId) async {
    await _db.transaction(() async {
      final row = await (_db.select(_db.settlements)
            ..where((s) => s.id.equals(settlementId)))
          .getSingleOrNull();
      if (row == null) return;
      await (_db.delete(_db.settlements)
            ..where((s) => s.id.equals(settlementId)))
          .go();
      await _touchTrip(row.tripId);
    });
  }

  Future<void> _touchTrip(String tripId) async {
    await (_db.update(_db.trips)..where((t) => t.id.equals(tripId))).write(
      TripsCompanion(updatedAt: Value(DateTime.now())),
    );
  }

  TripRecord _mapTrip(Trip row) => TripRecord(
        id: row.id,
        name: row.name,
        startDate: row.startDate,
        endDate: row.endDate,
        currency: AppCurrency.fromCode(row.currencyCode),
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
      );

  MemberRecord _mapMember(Member row) => MemberRecord(
        id: row.id,
        tripId: row.tripId,
        name: row.name,
        isSelf: row.isSelf,
        colorIndex: row.colorIndex,
        sortOrder: row.sortOrder,
      );

  SettlementRecord _mapSettlement(Settlement row) => SettlementRecord(
        id: row.id,
        tripId: row.tripId,
        fromMemberId: row.fromMemberId,
        toMemberId: row.toMemberId,
        amountPaise: row.amountPaise,
        isPaid: row.isPaid,
        paidAt: row.paidAt,
        createdAt: row.createdAt,
      );
}

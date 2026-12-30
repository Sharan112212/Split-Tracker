import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/money/currency.dart';
import '../../domain/models/enums.dart';
import '../database/app_database.dart';

const String kBackupFormat = 'tripsplit_backup';
const int kBackupSchemaVersion = 1;

/// Summary of a validated backup file shown before replacing existing data.
class BackupPreview {
  const BackupPreview({
    required this.exportedAt,
    required this.tripCount,
    required this.memberCount,
    required this.expenseCount,
    required this.settlementCount,
  });

  final DateTime? exportedAt;
  final int tripCount;
  final int memberCount;
  final int expenseCount;
  final int settlementCount;
}

class ValidatedBackup {
  const ValidatedBackup({
    required this.preview,
    required this.settings,
    required this.trips,
    required this.members,
    required this.expenses,
    required this.payers,
    required this.splits,
    required this.settlements,
  });

  final BackupPreview preview;
  final AppSetting? settings;
  final List<TripsCompanion> trips;
  final List<MembersCompanion> members;
  final List<ExpensesCompanion> expenses;
  final List<ExpensePayersCompanion> payers;
  final List<ExpenseSplitsCompanion> splits;
  final List<SettlementsCompanion> settlements;
}

class BackupValidationException implements Exception {
  const BackupValidationException(this.message);

  final String message;

  @override
  String toString() => 'BackupValidationException: $message';
}

/// Offline versioned JSON backup exporter, validator, and atomic restorer.
class BackupRepository {
  BackupRepository(this._db);

  final AppDatabase _db;

  /// Exports all settings, trips, members, expenses, payers, splits, and
  /// settlements to formatted JSON.
  Future<String> exportJson() async {
    final settingsRow = await (_db.select(_db.appSettings)
          ..where((t) => t.id.equals(1)))
        .getSingleOrNull();
    final trips = await _db.select(_db.trips).get();
    final members = await _db.select(_db.members).get();
    final expenses = await _db.select(_db.expenses).get();
    final payers = await _db.select(_db.expensePayers).get();
    final splits = await _db.select(_db.expenseSplits).get();
    final settlements = await _db.select(_db.settlements).get();

    final payload = <String, Object?>{
      'format': kBackupFormat,
      'version': kBackupSchemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': settingsRow == null
          ? null
          : <String, Object?>{
              'themeMode': settingsRow.themeMode,
              'defaultCurrency': settingsRow.defaultCurrency,
              'updatedAt': settingsRow.updatedAt.toIso8601String(),
            },
      'trips': trips
          .map(
            (t) => <String, Object?>{
              'id': t.id,
              'name': t.name,
              'startDate': t.startDate.toIso8601String(),
              'endDate': t.endDate.toIso8601String(),
              'currencyCode': t.currencyCode,
              'createdAt': t.createdAt.toIso8601String(),
              'updatedAt': t.updatedAt.toIso8601String(),
            },
          )
          .toList(growable: false),
      'members': members
          .map(
            (m) => <String, Object?>{
              'id': m.id,
              'tripId': m.tripId,
              'name': m.name,
              'isSelf': m.isSelf,
              'colorIndex': m.colorIndex,
              'sortOrder': m.sortOrder,
            },
          )
          .toList(growable: false),
      'expenses': expenses
          .map(
            (e) => <String, Object?>{
              'id': e.id,
              'tripId': e.tripId,
              'title': e.title,
              'amountPaise': e.amountPaise,
              'category': e.category,
              'splitType': e.splitType,
              'expenseDate': e.expenseDate.toIso8601String(),
              'notes': e.notes,
              'createdAt': e.createdAt.toIso8601String(),
              'updatedAt': e.updatedAt.toIso8601String(),
            },
          )
          .toList(growable: false),
      'expensePayers': payers
          .map(
            (p) => <String, Object?>{
              'expenseId': p.expenseId,
              'memberId': p.memberId,
              'paidPaise': p.paidPaise,
            },
          )
          .toList(growable: false),
      'expenseSplits': splits
          .map(
            (s) => <String, Object?>{
              'expenseId': s.expenseId,
              'memberId': s.memberId,
              'sharePaise': s.sharePaise,
              'rawInput': s.rawInput,
            },
          )
          .toList(growable: false),
      'settlements': settlements
          .map(
            (st) => <String, Object?>{
              'id': st.id,
              'tripId': st.tripId,
              'fromMemberId': st.fromMemberId,
              'toMemberId': st.toMemberId,
              'amountPaise': st.amountPaise,
              'isPaid': st.isPaid,
              'paidAt': st.paidAt?.toIso8601String(),
              'createdAt': st.createdAt.toIso8601String(),
            },
          )
          .toList(growable: false),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Counts existing records so the confirmation sheet can describe what will
  /// be replaced before importing.
  Future<({int trips, int expenses, int settlements})> currentCounts() async {
    final trips = await _db.select(_db.trips).get();
    final expenses = await _db.select(_db.expenses).get();
    final settlements = await _db.select(_db.settlements).get();
    return (
      trips: trips.length,
      expenses: expenses.length,
      settlements: settlements.length,
    );
  }

  /// Strictly parses and validates a backup JSON string WITHOUT touching SQLite.
  ValidatedBackup parseAndValidate(String jsonText) {
    final Object? decoded;
    try {
      decoded = jsonDecode(jsonText);
    } catch (_) {
      throw const BackupValidationException(
        'This file is not valid JSON. Choose a TripSplit backup (.json).',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const BackupValidationException(
        'Invalid backup structure. Expected a JSON object.',
      );
    }

    final format = decoded['format'];
    if (format != kBackupFormat) {
      throw const BackupValidationException(
        'This file is not a TripSplit backup.',
      );
    }

    final version = decoded['version'];
    if (version is! int || version != kBackupSchemaVersion) {
      throw BackupValidationException(
        'Unsupported backup version ($version). Expected version $kBackupSchemaVersion.',
      );
    }

    final exportedAtRaw = decoded['exportedAt'];
    final exportedAt = exportedAtRaw is String
        ? DateTime.tryParse(exportedAtRaw)
        : null;

    // Optional settings
    AppSetting? parsedSettings;
    final rawSettings = decoded['settings'];
    if (rawSettings != null) {
      if (rawSettings is! Map<String, dynamic>) {
        throw const BackupValidationException('Invalid settings block in backup.');
      }
      final theme = _reqString(rawSettings, 'themeMode', 'settings.themeMode');
      if (theme != 'dark' && theme != 'light') {
        throw BackupValidationException('Invalid themeMode: $theme');
      }
      final curr = _reqString(
        rawSettings,
        'defaultCurrency',
        'settings.defaultCurrency',
      );
      if (!AppCurrency.values.any((c) => c.code == curr.toUpperCase())) {
        throw BackupValidationException('Unsupported default currency: $curr');
      }
      parsedSettings = AppSetting(
        id: 1,
        themeMode: theme,
        defaultCurrency: curr.toUpperCase(),
        updatedAt: _optDate(rawSettings['updatedAt']) ?? DateTime.now(),
      );
    }

    final rawTrips = _reqList(decoded, 'trips');
    final rawMembers = _reqList(decoded, 'members');
    final rawExpenses = _reqList(decoded, 'expenses');
    final rawPayers = _reqList(decoded, 'expensePayers');
    final rawSplits = _reqList(decoded, 'expenseSplits');
    final rawSettlements = _reqList(decoded, 'settlements');

    // Trips
    final tripIds = <String>{};
    final trips = <TripsCompanion>[];
    for (final item in rawTrips) {
      final map = _reqMap(item, 'trip');
      final id = _reqNonEmpty(map, 'id', 'trip.id');
      if (!tripIds.add(id)) {
        throw BackupValidationException('Duplicate trip ID: $id');
      }
      final name = _reqNonEmpty(map, 'name', 'trip.name');
      final currencyCode =
          _reqNonEmpty(map, 'currencyCode', 'trip.currencyCode').toUpperCase();
      if (!AppCurrency.values.any((c) => c.code == currencyCode)) {
        throw BackupValidationException(
          'Unsupported currency "$currencyCode" on trip "$name".',
        );
      }
      trips.add(
        TripsCompanion.insert(
          id: id,
          name: name,
          startDate: _reqDate(map, 'startDate', 'trip.startDate'),
          endDate: _reqDate(map, 'endDate', 'trip.endDate'),
          currencyCode: Value(currencyCode),
          createdAt: _reqDate(map, 'createdAt', 'trip.createdAt'),
          updatedAt: _reqDate(map, 'updatedAt', 'trip.updatedAt'),
        ),
      );
    }

    // Members
    final memberTripMap = <String, String>{};
    final members = <MembersCompanion>[];
    for (final item in rawMembers) {
      final map = _reqMap(item, 'member');
      final id = _reqNonEmpty(map, 'id', 'member.id');
      if (memberTripMap.containsKey(id)) {
        throw BackupValidationException('Duplicate member ID: $id');
      }
      final tripId = _reqNonEmpty(map, 'tripId', 'member.tripId');
      if (!tripIds.contains(tripId)) {
        throw BackupValidationException(
          'Member "$id" references missing trip "$tripId".',
        );
      }
      final name = _reqNonEmpty(map, 'name', 'member.name');
      memberTripMap[id] = tripId;
      members.add(
        MembersCompanion.insert(
          id: id,
          tripId: tripId,
          name: name,
          isSelf: Value(_reqBool(map, 'isSelf', 'member.isSelf')),
          colorIndex: Value(_reqInt(map, 'colorIndex', 'member.colorIndex')),
          sortOrder: Value(_reqInt(map, 'sortOrder', 'member.sortOrder')),
        ),
      );
    }

    // Expenses
    final expenseTripMap = <String, String>{};
    final expenseAmounts = <String, int>{};
    final expenses = <ExpensesCompanion>[];
    for (final item in rawExpenses) {
      final map = _reqMap(item, 'expense');
      final id = _reqNonEmpty(map, 'id', 'expense.id');
      if (expenseTripMap.containsKey(id)) {
        throw BackupValidationException('Duplicate expense ID: $id');
      }
      final tripId = _reqNonEmpty(map, 'tripId', 'expense.tripId');
      if (!tripIds.contains(tripId)) {
        throw BackupValidationException(
          'Expense "$id" references missing trip "$tripId".',
        );
      }
      final title = _reqNonEmpty(map, 'title', 'expense.title');
      final amountPaise = _reqInt(map, 'amountPaise', 'expense.amountPaise');
      if (amountPaise <= 0) {
        throw BackupValidationException(
          'Expense "$title" has invalid amount ($amountPaise).',
        );
      }
      final catId = _reqNonEmpty(map, 'category', 'expense.category');
      if (!ExpenseCategory.values.any((c) => c.id == catId)) {
        throw BackupValidationException(
          'Expense "$title" has unknown category "$catId".',
        );
      }
      final splitId = _reqNonEmpty(map, 'splitType', 'expense.splitType');
      if (!SplitType.values.any((s) => s.id == splitId)) {
        throw BackupValidationException(
          'Expense "$title" has unknown split type "$splitId".',
        );
      }
      expenseTripMap[id] = tripId;
      expenseAmounts[id] = amountPaise;
      expenses.add(
        ExpensesCompanion.insert(
          id: id,
          tripId: tripId,
          title: title,
          amountPaise: amountPaise,
          category: catId,
          splitType: splitId,
          expenseDate: _reqDate(map, 'expenseDate', 'expense.expenseDate'),
          notes: Value(map['notes'] is String ? map['notes'] as String : ''),
          createdAt: _reqDate(map, 'createdAt', 'expense.createdAt'),
          updatedAt: _reqDate(map, 'updatedAt', 'expense.updatedAt'),
        ),
      );
    }

    // Expense payers
    final payerSums = <String, int>{};
    final payerKeys = <String>{};
    final payers = <ExpensePayersCompanion>[];
    for (final item in rawPayers) {
      final map = _reqMap(item, 'expensePayer');
      final expenseId = _reqNonEmpty(map, 'expenseId', 'expensePayer.expenseId');
      final memberId = _reqNonEmpty(map, 'memberId', 'expensePayer.memberId');
      final eTrip = expenseTripMap[expenseId];
      final mTrip = memberTripMap[memberId];
      if (eTrip == null || mTrip == null || eTrip != mTrip) {
        throw const BackupValidationException(
          'A payment row references a missing or cross-trip member/expense.',
        );
      }
      if (!payerKeys.add('$expenseId::$memberId')) {
        throw const BackupValidationException('Duplicate payer row in backup.');
      }
      final paid = _reqInt(map, 'paidPaise', 'expensePayer.paidPaise');
      if (paid < 0) {
        throw const BackupValidationException('Negative payer amount in backup.');
      }
      payerSums[expenseId] = (payerSums[expenseId] ?? 0) + paid;
      payers.add(
        ExpensePayersCompanion.insert(
          expenseId: expenseId,
          memberId: memberId,
          paidPaise: paid,
        ),
      );
    }

    // Expense splits
    final splitSums = <String, int>{};
    final splitKeys = <String>{};
    final splits = <ExpenseSplitsCompanion>[];
    for (final item in rawSplits) {
      final map = _reqMap(item, 'expenseSplit');
      final expenseId = _reqNonEmpty(map, 'expenseId', 'expenseSplit.expenseId');
      final memberId = _reqNonEmpty(map, 'memberId', 'expenseSplit.memberId');
      final eTrip = expenseTripMap[expenseId];
      final mTrip = memberTripMap[memberId];
      if (eTrip == null || mTrip == null || eTrip != mTrip) {
        throw const BackupValidationException(
          'A split row references a missing or cross-trip member/expense.',
        );
      }
      if (!splitKeys.add('$expenseId::$memberId')) {
        throw const BackupValidationException('Duplicate split row in backup.');
      }
      final share = _reqInt(map, 'sharePaise', 'expenseSplit.sharePaise');
      if (share < 0) {
        throw const BackupValidationException('Negative split share in backup.');
      }
      final rawInput = map['rawInput'];
      if (rawInput != null && rawInput is! int) {
        throw const BackupValidationException('Invalid split rawInput in backup.');
      }
      splitSums[expenseId] = (splitSums[expenseId] ?? 0) + share;
      splits.add(
        ExpenseSplitsCompanion.insert(
          expenseId: expenseId,
          memberId: memberId,
          sharePaise: share,
          rawInput: Value(rawInput as int?),
        ),
      );
    }

    // Ensure every expense's payer sum and split sum exactly equal amountPaise.
    for (final entry in expenseAmounts.entries) {
      final expId = entry.key;
      final expected = entry.value;
      final pSum = payerSums[expId] ?? 0;
      final sSum = splitSums[expId] ?? 0;
      if (pSum != expected) {
        throw BackupValidationException(
          'Backup payer amounts ($pSum) do not match expense total ($expected).',
        );
      }
      if (sSum != expected) {
        throw BackupValidationException(
          'Backup split amounts ($sSum) do not match expense total ($expected).',
        );
      }
    }

    // Settlements
    final settlementIds = <String>{};
    final settlements = <SettlementsCompanion>[];
    for (final item in rawSettlements) {
      final map = _reqMap(item, 'settlement');
      final id = _reqNonEmpty(map, 'id', 'settlement.id');
      if (!settlementIds.add(id)) {
        throw BackupValidationException('Duplicate settlement ID: $id');
      }
      final tripId = _reqNonEmpty(map, 'tripId', 'settlement.tripId');
      final fromId = _reqNonEmpty(map, 'fromMemberId', 'settlement.fromMemberId');
      final toId = _reqNonEmpty(map, 'toMemberId', 'settlement.toMemberId');
      if (!tripIds.contains(tripId) ||
          memberTripMap[fromId] != tripId ||
          memberTripMap[toId] != tripId) {
        throw const BackupValidationException(
          'A settlement references a missing or cross-trip member/trip.',
        );
      }
      if (fromId == toId) {
        throw const BackupValidationException(
          'A settlement cannot be between the same member.',
        );
      }
      final amount = _reqInt(map, 'amountPaise', 'settlement.amountPaise');
      if (amount <= 0) {
        throw const BackupValidationException(
          'Settlement amount must be greater than zero.',
        );
      }
      settlements.add(
        SettlementsCompanion.insert(
          id: id,
          tripId: tripId,
          fromMemberId: fromId,
          toMemberId: toId,
          amountPaise: amount,
          isPaid: Value(_reqBool(map, 'isPaid', 'settlement.isPaid')),
          paidAt: Value(_optDate(map['paidAt'])),
          createdAt: _reqDate(map, 'createdAt', 'settlement.createdAt'),
        ),
      );
    }

    return ValidatedBackup(
      preview: BackupPreview(
        exportedAt: exportedAt,
        tripCount: trips.length,
        memberCount: members.length,
        expenseCount: expenses.length,
        settlementCount: settlements.length,
      ),
      settings: parsedSettings,
      trips: trips,
      members: members,
      expenses: expenses,
      payers: payers,
      splits: splits,
      settlements: settlements,
    );
  }

  /// Atomically replaces all local data with a validated [backup].
  ///
  /// Runs inside a single SQLite transaction so any failure rolls back cleanly,
  /// leaving existing data completely untouched.
  Future<void> restoreValidated(ValidatedBackup backup) async {
    await _db.transaction(() async {
      // Safe FK delete order (child rows before members because of RESTRICT).
      await _db.delete(_db.settlements).go();
      await _db.delete(_db.expensePayers).go();
      await _db.delete(_db.expenseSplits).go();
      await _db.delete(_db.expenses).go();
      await _db.delete(_db.members).go();
      await _db.delete(_db.trips).go();

      if (backup.settings != null) {
        final s = backup.settings!;
        await _db.into(_db.appSettings).insertOnConflictUpdate(
              AppSettingsCompanion(
                id: const Value(1),
                themeMode: Value(s.themeMode),
                defaultCurrency: Value(s.defaultCurrency),
                updatedAt: Value(s.updatedAt),
              ),
            );
      }

      await _db.batch((batch) {
        if (backup.trips.isNotEmpty) {
          batch.insertAll(_db.trips, backup.trips);
        }
        if (backup.members.isNotEmpty) {
          batch.insertAll(_db.members, backup.members);
        }
        if (backup.expenses.isNotEmpty) {
          batch.insertAll(_db.expenses, backup.expenses);
        }
        if (backup.payers.isNotEmpty) {
          batch.insertAll(_db.expensePayers, backup.payers);
        }
        if (backup.splits.isNotEmpty) {
          batch.insertAll(_db.expenseSplits, backup.splits);
        }
        if (backup.settlements.isNotEmpty) {
          batch.insertAll(_db.settlements, backup.settlements);
        }
      });
    });
  }

  /// Validates and atomically replaces all local data from raw JSON.
  Future<BackupPreview> importJson(String jsonText) async {
    final validated = parseAndValidate(jsonText);
    await restoreValidated(validated);
    return validated.preview;
  }

  static List<dynamic> _reqList(Map<String, dynamic> map, String key) {
    final val = map[key];
    if (val is! List<dynamic>) {
      throw BackupValidationException('Missing or invalid "$key" list.');
    }
    return val;
  }

  static Map<String, dynamic> _reqMap(Object? val, String label) {
    if (val is! Map<String, dynamic>) {
      throw BackupValidationException('Invalid $label entry in backup.');
    }
    return val;
  }

  static String _reqString(
    Map<String, dynamic> map,
    String key,
    String label,
  ) {
    final val = map[key];
    if (val is! String) {
      throw BackupValidationException('Missing or invalid "$label".');
    }
    return val;
  }

  static String _reqNonEmpty(
    Map<String, dynamic> map,
    String key,
    String label,
  ) {
    final s = _reqString(map, key, label).trim();
    if (s.isEmpty) {
      throw BackupValidationException('"$label" cannot be empty.');
    }
    return s;
  }

  static int _reqInt(Map<String, dynamic> map, String key, String label) {
    final val = map[key];
    if (val is! int) {
      throw BackupValidationException('Missing or invalid integer "$label".');
    }
    return val;
  }

  static bool _reqBool(Map<String, dynamic> map, String key, String label) {
    final val = map[key];
    if (val is! bool) {
      throw BackupValidationException('Missing or invalid boolean "$label".');
    }
    return val;
  }

  static DateTime _reqDate(
    Map<String, dynamic> map,
    String key,
    String label,
  ) {
    final raw = _reqString(map, key, label);
    final dt = DateTime.tryParse(raw);
    if (dt == null) {
      throw BackupValidationException('Invalid date "$label": $raw');
    }
    return dt;
  }

  static DateTime? _optDate(Object? raw) =>
      raw is String ? DateTime.tryParse(raw) : null;
}

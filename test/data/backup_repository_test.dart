import 'dart:convert';

import 'package:drift/drift.dart'
    show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripsplit/core/money/currency.dart';
import 'package:tripsplit/data/database/app_database.dart';
import 'package:tripsplit/data/repositories/backup_repository.dart';
import 'package:tripsplit/data/repositories/settings_repository.dart';
import 'package:tripsplit/data/repositories/trip_repository.dart';
import 'package:tripsplit/domain/models/enums.dart';
import 'package:tripsplit/domain/models/trip_models.dart';

AppDatabase _openDb() => AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('exports and imports a complete backup round-trip accurately', () async {
    final sourceDb = _openDb();
    final srcSettings = SettingsRepository(sourceDb);
    final srcTrips = TripRepository(sourceDb);
    final srcBackup = BackupRepository(sourceDb);

    await srcSettings.setDarkMode(false);
    await srcSettings.setDefaultCurrency(AppCurrency.eur);

    final trip = await srcTrips.createTrip(
      name: 'Backup Trip',
      startDate: DateTime(2026, 12, 12),
      endDate: DateTime(2026, 12, 16),
      currency: AppCurrency.inr,
      members: const <NewMemberDraft>[
        NewMemberDraft(name: 'Arjun', isSelf: true),
        NewMemberDraft(name: 'Priya'),
        NewMemberDraft(name: 'Rahul'),
      ],
    );
    final bundle = (await srcTrips.getTripBundle(trip.id))!;
    await srcTrips.saveExpense(
      ExpenseDraft(
        tripId: trip.id,
        title: 'Villa',
        amountPaise: 900000,
        category: ExpenseCategory.stay,
        splitType: SplitType.equal,
        expenseDate: DateTime(2026, 12, 13),
        payers: <PayerShare>[
          PayerShare(memberId: bundle.members[0].id, paidPaise: 600000),
          PayerShare(memberId: bundle.members[1].id, paidPaise: 300000),
        ],
        splitInputs: bundle.members
            .map((m) => SplitInput(memberId: m.id))
            .toList(growable: false),
      ),
    );
    await srcTrips.recordSettlement(
      tripId: trip.id,
      fromMemberId: bundle.members[2].id,
      toMemberId: bundle.members[0].id,
      amountPaise: 300000,
    );

    final json = await srcBackup.exportJson();
    await sourceDb.close();

    // Restore into a fresh DB
    final destDb = _openDb();
    final destBackup = BackupRepository(destDb);
    final destTrips = TripRepository(destDb);
    final destSettings = SettingsRepository(destDb);

    final preview = await destBackup.importJson(json);
    expect(preview.tripCount, 1);
    expect(preview.memberCount, 3);
    expect(preview.expenseCount, 1);
    expect(preview.settlementCount, 1);

    final restoredSettings = await destSettings.load();
    expect(restoredSettings.isDark, isFalse);
    expect(restoredSettings.defaultCurrency, AppCurrency.eur);

    final restoredBundle = (await destTrips.getTripBundle(trip.id))!;
    expect(restoredBundle.trip.name, 'Backup Trip');
    expect(restoredBundle.expenses.single.payers.length, 2);
    expect(restoredBundle.expenses.single.splits.length, 3);
    expect(restoredBundle.settlements.single.amountPaise, 300000);

    await destDb.close();
  });

  test('invalid backup files fail validation and leave existing data untouched', () async {
    final db = _openDb();
    final trips = TripRepository(db);
    final backup = BackupRepository(db);

    final existing = await trips.createTrip(
      name: 'Keep Safe',
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2026, 12, 3),
      currency: AppCurrency.inr,
      members: const <NewMemberDraft>[
        NewMemberDraft(name: 'Arjun', isSelf: true),
        NewMemberDraft(name: 'Priya'),
      ],
    );

    final validJson = await backup.exportJson();

    // 1. Corrupt JSON
    await expectLater(
      () => backup.importJson('{not valid json'),
      throwsA(isA<BackupValidationException>()),
    );

    // 2. Wrong format marker
    await expectLater(
      () => backup.importJson('{"format":"other","version":1}'),
      throwsA(isA<BackupValidationException>()),
    );

    // 3. Unsupported version
    final wrongVer = jsonDecode(validJson) as Map<String, dynamic>;
    wrongVer['version'] = 99;
    await expectLater(
      () => backup.importJson(jsonEncode(wrongVer)),
      throwsA(isA<BackupValidationException>()),
    );

    // 4. Tampered expense amount (payer & split sums no longer match)
    final tampered = jsonDecode(validJson) as Map<String, dynamic>;
    tampered['expenses'] = <Map<String, Object?>>[
      <String, Object?>{
        'id': 'e1',
        'tripId': existing.id,
        'title': 'Tampered',
        'amountPaise': 50000,
        'category': 'food',
        'splitType': 'equal',
        'expenseDate': DateTime(2026, 12, 1).toIso8601String(),
        'notes': '',
        'createdAt': DateTime(2026, 12, 1).toIso8601String(),
        'updatedAt': DateTime(2026, 12, 1).toIso8601String(),
      },
    ];
    await expectLater(
      () => backup.importJson(jsonEncode(tampered)),
      throwsA(isA<BackupValidationException>()),
    );

    // Confirm existing data is completely untouched!
    final remaining = await trips.getAllTrips();
    expect(remaining.length, 1);
    expect(remaining.first.id, existing.id);
    expect(remaining.first.name, 'Keep Safe');

    await db.close();
  });
}

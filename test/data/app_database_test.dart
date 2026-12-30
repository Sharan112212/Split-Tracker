import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripsplit/core/money/currency.dart';
import 'package:tripsplit/data/database/app_database.dart';
import 'package:tripsplit/data/repositories/settings_repository.dart';
import 'package:tripsplit/data/repositories/trip_repository.dart';
import 'package:tripsplit/domain/models/enums.dart';
import 'package:tripsplit/domain/models/trip_models.dart';

void main() {
  late AppDatabase db;
  late TripRepository trips;
  late SettingsRepository settings;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    trips = TripRepository(db);
    settings = SettingsRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('starts completely empty with dark mode and INR defaults', () async {
    expect(await trips.getAllTrips(), isEmpty);
    final prefs = await settings.load();
    expect(prefs.isDark, isTrue);
    expect(prefs.defaultCurrency, AppCurrency.inr);
  });

  test('persists theme mode and default currency settings', () async {
    await settings.setDarkMode(false);
    await settings.setDefaultCurrency(AppCurrency.eur);

    final prefs = await settings.load();
    expect(prefs.isDark, isFalse);
    expect(prefs.defaultCurrency, AppCurrency.eur);
  });

  group('Member deletion guard & renaming', () {
    test('blocks deleting a member who appears in an expense and preserves data', () async {
      final trip = await trips.createTrip(
        name: 'Road Trip',
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 3),
        currency: AppCurrency.inr,
        members: const <NewMemberDraft>[
          NewMemberDraft(name: 'Arjun', isSelf: true),
          NewMemberDraft(name: 'Priya'),
          NewMemberDraft(name: 'Unused'),
        ],
      );

      final bundleBefore = (await trips.getTripBundle(trip.id))!;
      final arjun = bundleBefore.members[0];
      final priya = bundleBefore.members[1];
      final unused = bundleBefore.members[2];

      await trips.saveExpense(
        ExpenseDraft(
          tripId: trip.id,
          title: 'Fuel',
          amountPaise: 200000,
          category: ExpenseCategory.travel,
          splitType: SplitType.equal,
          expenseDate: DateTime(2026, 12, 1),
          payers: <PayerShare>[PayerShare(memberId: arjun.id, paidPaise: 200000)],
          splitInputs: <SplitInput>[
            SplitInput(memberId: arjun.id),
            SplitInput(memberId: priya.id),
          ],
        ),
      );

      // Arjun both paid and split 1 expense → should report "1 expense", never cascade-delete!
      await expectLater(
        () => trips.deleteMember(arjun.id),
        throwsA(
          isA<MemberDeletionBlockedException>()
              .having((e) => e.expenseCount, 'expenseCount', 1)
              .having((e) => e.settlementCount, 'settlementCount', 0)
              .having((e) => e.message, 'message', contains('rename')),
        ),
      );

      // Priya only appears in splits → still blocked!
      await expectLater(
        () => trips.deleteMember(priya.id),
        throwsA(
          isA<MemberDeletionBlockedException>()
              .having((e) => e.expenseCount, 'expenseCount', 1),
        ),
      );

      // Verify payments and splits remain completely intact.
      final bundleAfter = (await trips.getTripBundle(trip.id))!;
      expect(bundleAfter.expenses.single.payers.single.paidPaise, 200000);
      expect(bundleAfter.expenses.single.splits.length, 2);

      // Unused member CAN be removed cleanly.
      await trips.deleteMember(unused.id);
      final afterUnused = (await trips.getTripBundle(trip.id))!;
      expect(afterUnused.members.length, 2);
    });

    test('blocks deleting a member who appears in a settlement (from or to)', () async {
      final trip = await trips.createTrip(
        name: 'Weekend',
        startDate: DateTime(2026, 12, 10),
        endDate: DateTime(2026, 12, 12),
        currency: AppCurrency.usd,
        members: const <NewMemberDraft>[
          NewMemberDraft(name: 'Sam', isSelf: true),
          NewMemberDraft(name: 'Alex'),
        ],
      );
      final bundle = (await trips.getTripBundle(trip.id))!;
      final sam = bundle.members[0];
      final alex = bundle.members[1];

      await trips.recordSettlement(
        tripId: trip.id,
        fromMemberId: alex.id,
        toMemberId: sam.id,
        amountPaise: 5000,
      );

      await expectLater(
        () => trips.deleteMember(alex.id),
        throwsA(
          isA<MemberDeletionBlockedException>()
              .having((e) => e.settlementCount, 'settlementCount', 1),
        ),
      );
      await expectLater(
        () => trips.deleteMember(sam.id),
        throwsA(
          isA<MemberDeletionBlockedException>()
              .having((e) => e.settlementCount, 'settlementCount', 1),
        ),
      );
    });

    test('SQLite engine RESTRICT foreign key prevents raw member cascade delete', () async {
      final trip = await trips.createTrip(
        name: 'Safety',
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 2),
        currency: AppCurrency.inr,
        members: const <NewMemberDraft>[
          NewMemberDraft(name: 'A', isSelf: true),
          NewMemberDraft(name: 'B'),
        ],
      );
      final bundle = (await trips.getTripBundle(trip.id))!;
      final a = bundle.members[0];
      final b = bundle.members[1];

      await trips.saveExpense(
        ExpenseDraft(
          tripId: trip.id,
          title: 'Cab',
          amountPaise: 50000,
          category: ExpenseCategory.travel,
          splitType: SplitType.equal,
          expenseDate: DateTime(2026, 12, 1),
          payers: <PayerShare>[PayerShare(memberId: a.id, paidPaise: 50000)],
          splitInputs: <SplitInput>[
            SplitInput(memberId: a.id),
            SplitInput(memberId: b.id),
          ],
        ),
      );

      await expectLater(
        () => db.customStatement(
          'DELETE FROM members WHERE id = ?',
          <Object>[a.id],
        ),
        throwsA(anything),
      );
    });

    test('renaming a referenced member is always allowed', () async {
      final trip = await trips.createTrip(
        name: 'Rename Test',
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 2),
        currency: AppCurrency.inr,
        members: const <NewMemberDraft>[
          NewMemberDraft(name: 'Arj', isSelf: true),
          NewMemberDraft(name: 'Priya'),
        ],
      );
      final bundle = (await trips.getTripBundle(trip.id))!;
      final arj = bundle.members[0];

      await trips.saveExpense(
        ExpenseDraft(
          tripId: trip.id,
          title: 'Tea',
          amountPaise: 10000,
          category: ExpenseCategory.food,
          splitType: SplitType.equal,
          expenseDate: DateTime(2026, 12, 1),
          payers: <PayerShare>[PayerShare(memberId: arj.id, paidPaise: 10000)],
          splitInputs: <SplitInput>[SplitInput(memberId: arj.id)],
        ),
      );

      await trips.renameMember(memberId: arj.id, newName: 'Arjun');
      final updated = (await trips.getTripBundle(trip.id))!;
      expect(updated.memberById(arj.id)?.name, 'Arjun');
      expect(updated.expenses.single.payers.single.memberId, arj.id);
    });
  });

  group('Repository expense validation & trip deletion', () {
    test('rejects invalid expenses without writing to the database', () async {
      final trip = await trips.createTrip(
        name: 'Validation Trip',
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 2),
        currency: AppCurrency.gbp,
        members: const <NewMemberDraft>[
          NewMemberDraft(name: 'A', isSelf: true),
          NewMemberDraft(name: 'B'),
        ],
      );
      final bundle = (await trips.getTripBundle(trip.id))!;
      final a = bundle.members[0];
      final b = bundle.members[1];

      // Zero amount
      await expectLater(
        () => trips.saveExpense(
          ExpenseDraft(
            tripId: trip.id,
            title: 'Zero',
            amountPaise: 0,
            category: ExpenseCategory.food,
            splitType: SplitType.equal,
            expenseDate: DateTime(2026, 12, 1),
            payers: <PayerShare>[PayerShare(memberId: a.id, paidPaise: 0)],
            splitInputs: <SplitInput>[SplitInput(memberId: a.id)],
          ),
        ),
        throwsA(isA<ExpenseValidationException>()),
      );

      // Payer mismatch
      await expectLater(
        () => trips.saveExpense(
          ExpenseDraft(
            tripId: trip.id,
            title: 'Bad payer sum',
            amountPaise: 10000,
            category: ExpenseCategory.food,
            splitType: SplitType.equal,
            expenseDate: DateTime(2026, 12, 1),
            payers: <PayerShare>[PayerShare(memberId: a.id, paidPaise: 8000)],
            splitInputs: <SplitInput>[
              SplitInput(memberId: a.id),
              SplitInput(memberId: b.id),
            ],
          ),
        ),
        throwsA(isA<ExpenseValidationException>()),
      );

      // Percent not equal to 100%
      await expectLater(
        () => trips.saveExpense(
          ExpenseDraft(
            tripId: trip.id,
            title: 'Bad percent',
            amountPaise: 10000,
            category: ExpenseCategory.food,
            splitType: SplitType.percent,
            expenseDate: DateTime(2026, 12, 1),
            payers: <PayerShare>[PayerShare(memberId: a.id, paidPaise: 10000)],
            splitInputs: <SplitInput>[
              SplitInput(memberId: a.id, rawInput: 4000),
              SplitInput(memberId: b.id, rawInput: 5000),
            ],
          ),
        ),
        throwsA(isA<ExpenseValidationException>()),
      );

      // Zero shares
      await expectLater(
        () => trips.saveExpense(
          ExpenseDraft(
            tripId: trip.id,
            title: 'Bad shares',
            amountPaise: 10000,
            category: ExpenseCategory.food,
            splitType: SplitType.shares,
            expenseDate: DateTime(2026, 12, 1),
            payers: <PayerShare>[PayerShare(memberId: a.id, paidPaise: 10000)],
            splitInputs: <SplitInput>[
              SplitInput(memberId: a.id, rawInput: 0),
              SplitInput(memberId: b.id, rawInput: 0),
            ],
          ),
        ),
        throwsA(isA<ExpenseValidationException>()),
      );

      expect((await trips.getTripBundle(trip.id))!.expenses, isEmpty);
    });

    test('deleting a whole trip removes all members, expenses, splits, and settlements', () async {
      final trip = await trips.createTrip(
        name: 'Delete Me',
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 4),
        currency: AppCurrency.inr,
        members: const <NewMemberDraft>[
          NewMemberDraft(name: 'A', isSelf: true),
          NewMemberDraft(name: 'B'),
        ],
      );
      final bundle = (await trips.getTripBundle(trip.id))!;
      final a = bundle.members[0];
      final b = bundle.members[1];

      await trips.saveExpense(
        ExpenseDraft(
          tripId: trip.id,
          title: 'Stay',
          amountPaise: 100000,
          category: ExpenseCategory.stay,
          splitType: SplitType.equal,
          expenseDate: DateTime(2026, 12, 1),
          payers: <PayerShare>[PayerShare(memberId: a.id, paidPaise: 100000)],
          splitInputs: <SplitInput>[
            SplitInput(memberId: a.id),
            SplitInput(memberId: b.id),
          ],
        ),
      );
      await trips.recordSettlement(
        tripId: trip.id,
        fromMemberId: b.id,
        toMemberId: a.id,
        amountPaise: 50000,
      );

      await trips.deleteTrip(trip.id);

      expect(await trips.getAllTrips(), isEmpty);
      expect(await db.select(db.members).get(), isEmpty);
      expect(await db.select(db.expenses).get(), isEmpty);
      expect(await db.select(db.expensePayers).get(), isEmpty);
      expect(await db.select(db.expenseSplits).get(), isEmpty);
      expect(await db.select(db.settlements).get(), isEmpty);
    });
  });
}

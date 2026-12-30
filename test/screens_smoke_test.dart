import 'package:drift/drift.dart'
    show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tripsplit/app.dart';
import 'package:tripsplit/core/money/currency.dart';
import 'package:tripsplit/data/database/app_database.dart';
import 'package:tripsplit/data/repositories/trip_repository.dart';
import 'package:tripsplit/domain/models/enums.dart';
import 'package:tripsplit/domain/models/trip_models.dart';
import 'package:tripsplit/presentation/widgets/frosted_bottom_bar.dart';

AppDatabase _openTestDb() => AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );

Future<void> _settleDb(WidgetTester tester, {int steps = 5}) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets(
    'app starts empty with no sample data and shows real Settings backup actions',
    (tester) async {
      final db = _openTestDb();

      await tester.pumpWidget(TripSplitApp(database: db));
      await _settleDb(tester);

      expect(find.text('No trips yet'), findsOneWidget);
      expect(find.text('0 trips'), findsOneWidget);
      expect(find.text('Goa Getaway'), findsNothing);

      // Open Settings & Backup
      await tester.tap(find.byTooltip('Settings & Backup'));
      await _settleDb(tester, steps: 6);
      expect(find.text('Settings & Backup'), findsOneWidget);
      expect(find.text('Saved to device'), findsOneWidget);
      expect(find.textContaining('Stage 4'), findsNothing);

      // Toggle theme to Light
      await tester.tap(find.text('Light'));
      await _settleDb(tester);
      expect(
        Theme.of(tester.element(find.text('Settings & Backup'))).brightness,
        Brightness.light,
      );

      expect(find.text('Export backup (.json)'), findsOneWidget);
      expect(find.text('Choose backup file'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    },
  );

  testWidgets(
    'create trip, discard guard, add expense, settle up & undo flow',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      final db = _openTestDb();

      await tester.pumpWidget(TripSplitApp(database: db));
      await _settleDb(tester);

      // Tap Create Trip
      await tester.tap(find.text('Create Trip'));
      await _settleDb(tester, steps: 6);

      await tester.enterText(
        find.widgetWithText(TextField, 'e.g. Goa Getaway'),
        'Coorg Weekend',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Add friend by name'),
        'Arjun',
      );
      await tester.tap(find.text('Add'));
      await _settleDb(tester);

      await tester.enterText(
        find.widgetWithText(TextField, 'Add friend by name'),
        'Priya',
      );
      await tester.tap(find.text('Add'));
      await _settleDb(tester);

      await tester.tap(find.text('Create Trip'));
      await _settleDb(tester, steps: 8);

      expect(find.text('Coorg Weekend'), findsOneWidget);
      expect(find.text('No expenses yet'), findsOneWidget);

      // Open Add Expense
      await tester.tap(find.text('Add Expense'));
      await _settleDb(tester, steps: 6);

      // Make dirty and verify discard warning on Close
      await tester.enterText(
        find.widgetWithText(TextField, 'e.g. Scuba, Dinner, Villa'),
        'Homestay',
      );
      await tester.tap(find.byTooltip('Close'));
      await _settleDb(tester, steps: 6);
      expect(find.text('Discard unsaved expense?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await _settleDb(tester, steps: 6);

      // Enter amount and save
      await tester.enterText(find.widgetWithText(TextField, '0'), '2000');
      await tester.tap(find.text('Save Expense'));
      await _settleDb(tester, steps: 8);

      expect(find.text('Homestay'), findsOneWidget);

      // Switch to Balances tab and verify FrostedBottomBar
      await tester.tap(find.text('Balances'));
      await _settleDb(tester, steps: 6);
      expect(
        tester
            .widget<FrostedBottomBar>(find.byType(FrostedBottomBar))
            .currentIndex,
        1,
      );
      expect(find.text('Settle Up'), findsOneWidget);

      // Open Settle Up, mark as paid, then undo!
      await tester.tap(find.text('Settle Up'));
      await _settleDb(tester, steps: 6);
      expect(find.text('Mark as paid'), findsOneWidget);

      await tester.tap(find.text('Mark as paid'));
      await _settleDb(tester, steps: 8);
      expect(find.text('Everyone is settled!'), findsOneWidget);
      expect(find.text('Undo'), findsWidgets);

      // Undo from recorded payment card (first matching Undo button inside list)
      await tester.tap(find.text('Undo').first);
      await _settleDb(tester, steps: 8);
      expect(find.text('Mark as paid'), findsOneWidget);

      // Return to Trip Shell and check Summary tab
      await tester.tap(find.byTooltip('Back'));
      await _settleDb(tester, steps: 6);
      await tester.tap(find.text('Summary'));
      await _settleDb(tester, steps: 6);
      expect(find.text('Category breakdown'), findsOneWidget);
      expect(find.text('Daily spending'), findsOneWidget);
      expect(find.text('Report ready'), findsOneWidget);
      expect(find.text('Share PDF'), findsOneWidget);
      expect(find.text('Share Image'), findsOneWidget);
      expect(find.textContaining('Stage 4'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    },
  );

  testWidgets(
    'handles long names, large amounts, and many members without overflow',
    (tester) async {
      final db = _openTestDb();
      final repo = TripRepository(db);

      final trip = await repo.createTrip(
        name: 'Extraordinarily Long Group Roadtrip Around South India 2026',
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 14),
        currency: AppCurrency.inr,
        members: const <NewMemberDraft>[
          NewMemberDraft(name: 'Alexander Bartholomew', isSelf: true),
          NewMemberDraft(name: 'Priyanka Deshmukh-Sharma'),
          NewMemberDraft(name: 'Karthikeyan Subramanian'),
          NewMemberDraft(name: 'Sneha Venkataraman'),
          NewMemberDraft(name: 'Rahul Krishnan'),
          NewMemberDraft(name: 'Ananya Nair'),
          NewMemberDraft(name: 'Siddharth Rao'),
          NewMemberDraft(name: 'Meera Iyer'),
        ],
      );
      final bundle = (await repo.getTripBundle(trip.id))!;
      await repo.saveExpense(
        ExpenseDraft(
          tripId: trip.id,
          title: 'Private Beachfront Villa Booking With Airport Transfers',
          amountPaise: 999999900, // ₹99,99,999
          category: ExpenseCategory.stay,
          splitType: SplitType.equal,
          expenseDate: DateTime(2026, 12, 2),
          payers: <PayerShare>[
            PayerShare(
              memberId: bundle.members.first.id,
              paidPaise: 999999900,
            ),
          ],
          splitInputs: bundle.members
              .map((m) => SplitInput(memberId: m.id))
              .toList(growable: false),
        ),
      );

      await tester.pumpWidget(TripSplitApp(database: db));
      await _settleDb(tester, steps: 6);
      expect(tester.takeException(), isNull);

      // Open the trip and visit all 3 tabs
      await tester.tap(find.textContaining('Extraordinarily Long'));
      await _settleDb(tester, steps: 6);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Balances'));
      await _settleDb(tester, steps: 6);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Summary'));
      await _settleDb(tester, steps: 6);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    },
  );
}

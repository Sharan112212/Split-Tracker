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
import 'package:tripsplit/presentation/widgets/app_snackbar.dart';

AppDatabase _openDb() => AppDatabase(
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

Future<TripRecord> _seedTripWithExpense(TripRepository repo) async {
  final trip = await repo.createTrip(
    name: 'SnackBar Trip',
    startDate: DateTime(2026, 12, 1),
    endDate: DateTime(2026, 12, 2),
    currency: AppCurrency.inr,
    members: const <NewMemberDraft>[
      NewMemberDraft(name: 'Arjun', isSelf: true),
      NewMemberDraft(name: 'Priya'),
    ],
  );
  final bundle = (await repo.getTripBundle(trip.id))!;
  await repo.saveExpense(
    ExpenseDraft(
      tripId: trip.id,
      title: 'Coffee',
      amountPaise: 10000, // ₹100 → Priya owes Arjun ₹50
      category: ExpenseCategory.food,
      splitType: SplitType.equal,
      expenseDate: DateTime(2026, 12, 1),
      payers: <PayerShare>[
        PayerShare(memberId: bundle.members[0].id, paidPaise: 10000),
      ],
      splitInputs: bundle.members
          .map((m) => SplitInput(memberId: m.id))
          .toList(growable: false),
    ),
  );
  return trip;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets(
    'Marked paid snackbar has persist=false, 4s duration, auto-dismisses, and remains undoable from Balances & Settle Up',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      final db = _openDb();
      final repo = TripRepository(db);
      await _seedTripWithExpense(repo);

      await tester.pumpWidget(TripSplitApp(database: db));
      await _settleDb(tester);

      // Open trip → Balances → Settle Up
      await tester.tap(find.text('SnackBar Trip'));
      await _settleDb(tester, steps: 6);
      await tester.tap(find.text('Balances'));
      await _settleDb(tester, steps: 6);
      await tester.tap(find.text('Settle Up'));
      await _settleDb(tester, steps: 6);

      // Mark ₹50 paid
      await tester.tap(find.text('Mark as paid'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final snackFinder = find.byType(SnackBar);
      expect(snackFinder, findsOneWidget);
      final snack = tester.widget<SnackBar>(snackFinder);
      expect(snack.persist, isFalse);
      expect(snack.duration, kAppSnackBarDuration);
      expect(find.text('Marked ₹50 paid'), findsOneWidget);

      // After > 4 seconds + exit animation, snackbar is completely gone.
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Marked ₹50 paid'), findsNothing);

      // Payment can still be undone later from the Balances screen.
      await tester.tap(find.byTooltip('Back'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await _settleDb(tester, steps: 4);
      expect(find.text('Settled payments'), findsOneWidget);
      expect(find.text('Priya paid Arjun'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await _settleDb(tester, steps: 8);
      expect(find.text('Settled payments'), findsNothing);
      expect(find.text('Priya'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    },
  );

  testWidgets(
    'snackbar dismisses immediately when switching tabs or leaving a screen',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      final db = _openDb();
      final repo = TripRepository(db);
      await _seedTripWithExpense(repo);

      await tester.pumpWidget(TripSplitApp(database: db));
      await _settleDb(tester);

      // Open trip → trigger snackbar via shared helper, then switch tabs
      await tester.tap(find.text('SnackBar Trip'));
      await _settleDb(tester, steps: 6);
      await tester.tap(find.text('Summary'));
      await _settleDb(tester, steps: 6);
      showAppSnackBar(
        tester.element(find.text('Category breakdown')),
        message: 'Tab snackbar check',
        actionLabel: 'Undo',
        onAction: () {},
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Tab snackbar check'), findsOneWidget);

      // Switching tabs clears the snackbar immediately.
      await tester.tap(find.text('Expenses'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Tab snackbar check'), findsNothing);

      // Leaving Settle Up also clears an active Marked paid snackbar.
      await tester.tap(find.text('Balances'));
      await _settleDb(tester, steps: 6);
      await tester.tap(find.text('Settle Up'));
      await _settleDb(tester, steps: 6);
      await tester.tap(find.text('Mark as paid'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Marked ₹50 paid'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
      expect(find.text('Marked ₹50 paid'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    },
  );
}

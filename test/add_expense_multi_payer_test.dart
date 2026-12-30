import 'package:drift/drift.dart'
    show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tripsplit/core/money/currency.dart';
import 'package:tripsplit/core/theme/app_theme.dart';
import 'package:tripsplit/data/database/app_database.dart';
import 'package:tripsplit/data/repositories/trip_repository.dart';
import 'package:tripsplit/domain/models/enums.dart';
import 'package:tripsplit/domain/models/trip_models.dart';
import 'package:tripsplit/presentation/screens/add_expense/add_expense_screen.dart';

AppDatabase _openDb() => AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );

Future<void> _settle(WidgetTester tester, {int steps = 5}) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

Future<TripBundle> _createSampleTrip(TripRepository repo) async {
  final trip = await repo.createTrip(
    name: 'Test Trip',
    startDate: DateTime(2026, 12, 1),
    endDate: DateTime(2026, 12, 5),
    currency: AppCurrency.inr,
    members: const <NewMemberDraft>[
      NewMemberDraft(name: 'Arjun', isSelf: true),
      NewMemberDraft(name: 'Priya'),
      NewMemberDraft(name: 'Rahul'),
    ],
  );
  return (await repo.getTripBundle(trip.id))!;
}

Widget _wrapAddExpense({
  required TripBundle bundle,
  required TripRepository repo,
  ExpenseRecord? editingExpense,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    themeMode: ThemeMode.dark,
    home: AddExpenseScreen(
      bundle: bundle,
      tripRepository: repo,
      editingExpense: editingExpense,
    ),
  );
}

TextField _amountField(WidgetTester tester) =>
    tester.widget<TextField>(find.byKey(const ValueKey<String>('expense-amount-field')));

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets(
    'auto-fills empty Amount from multiple payers, updates on change, and passes total to Split Options',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      final db = _openDb();
      final repo = TripRepository(db);
      final bundle = await _createSampleTrip(repo);

      await tester.pumpWidget(_wrapAddExpense(bundle: bundle, repo: repo));
      await _settle(tester);

      // Select Priya as second payer (Arjun is already selected)
      await tester.tap(find.text('Priya').first);
      await _settle(tester);

      // Enter payer amounts while main Amount is empty
      await tester.enterText(
        find.byKey(const ValueKey<String>('payer-amount-Arjun')),
        '900',
      );
      await _settle(tester);
      expect(_amountField(tester).controller!.text, '900');

      await tester.enterText(
        find.byKey(const ValueKey<String>('payer-amount-Priya')),
        '600',
      );
      await _settle(tester);
      expect(_amountField(tester).controller!.text, '1500');
      expect(find.text('Amount (from payers)'), findsOneWidget);
      expect(find.text('Matches total'), findsOneWidget);

      // Update Priya's amount → main Amount stays in sync
      await tester.enterText(
        find.byKey(const ValueKey<String>('payer-amount-Priya')),
        '1100',
      );
      await _settle(tester);
      expect(_amountField(tester).controller!.text, '2000');

      // Open Split Options → must receive ₹2,000
      await tester.tap(find.text('Split Options'));
      await _settle(tester, steps: 6);
      expect(find.text('₹2,000'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await _settle(tester, steps: 6);

      // Add Rahul (2 → 3 payers) and enter ₹500 → auto-total becomes ₹2,500
      await tester.tap(find.text('Rahul').first);
      await _settle(tester);
      await tester.enterText(
        find.byKey(const ValueKey<String>('payer-amount-Rahul')),
        '500',
      );
      await _settle(tester);
      expect(_amountField(tester).controller!.text, '2500');

      // Remove Priya (3 → 2 payers) → auto-total updates to Arjun + Rahul (₹1,400)
      await tester.tap(find.text('Priya').first);
      await _settle(tester);
      expect(_amountField(tester).controller!.text, '1400');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    },
  );

  testWidgets(
    'does not overwrite manually typed total, shows left/over and Use ₹X as total button',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      final db = _openDb();
      final repo = TripRepository(db);
      final bundle = await _createSampleTrip(repo);

      await tester.pumpWidget(_wrapAddExpense(bundle: bundle, repo: repo));
      await _settle(tester);

      // Manually type total 1000
      await tester.enterText(
        find.byKey(const ValueKey<String>('expense-amount-field')),
        '1000',
      );
      await _settle(tester);

      // Switch to 2 payers → auto-fills evenly (500 + 500)
      await tester.tap(find.text('Priya').first);
      await _settle(tester);
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('payer-amount-Arjun')),
            )
            .controller!
            .text,
        '500',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('payer-amount-Priya')),
            )
            .controller!
            .text,
        '500',
      );

      // Change Priya to 700 → main stays 1000, shows ₹200 over + Use ₹1,200 as total
      await tester.enterText(
        find.byKey(const ValueKey<String>('payer-amount-Priya')),
        '700',
      );
      await _settle(tester);
      expect(_amountField(tester).controller!.text, '1000');
      expect(find.text('₹200 over'), findsOneWidget);
      expect(find.text('Use ₹1,200 as total'), findsOneWidget);

      // Change Priya to 300 → shows ₹200 left + Use ₹800 as total
      await tester.enterText(
        find.byKey(const ValueKey<String>('payer-amount-Priya')),
        '300',
      );
      await _settle(tester);
      expect(_amountField(tester).controller!.text, '1000');
      expect(find.text('₹200 left'), findsOneWidget);
      expect(find.text('Use ₹800 as total'), findsOneWidget);

      // Tap Save → inline payer error appears near Paid by
      await tester.enterText(
        find.widgetWithText(TextField, 'e.g. Scuba, Dinner, Villa'),
        'Snacks',
      );
      await tester.tap(find.text('Save Expense'));
      await _settle(tester);
      expect(
        find.text('Payer amounts must add up to the total expense amount.'),
        findsOneWidget,
      );

      // Tap Use ₹800 as total → updates total AND clears payer error immediately
      await tester.ensureVisible(find.text('Use ₹800 as total'));
      await tester.tap(find.text('Use ₹800 as total'));
      await _settle(tester);
      expect(_amountField(tester).controller!.text, '800');
      expect(
        find.text('Payer amounts must add up to the total expense amount.'),
        findsNothing,
      );

      // Opening Split Options uses the new ₹800 total
      await tester.tap(find.text('Split Options'));
      await tester.pumpAndSettle();
      expect(find.text('₹800'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      // Collapse back to 1 payer (unselect Priya) → total stays 800
      await tester.ensureVisible(find.text('Priya').first);
      await tester.tap(find.text('Priya').first);
      await _settle(tester);
      expect(_amountField(tester).controller!.text, '800');
      expect(find.byKey(const ValueKey<String>('payer-amount-Priya')), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    },
  );

  testWidgets(
    'shows field-local validation errors and clears them immediately when fixed',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      final db = _openDb();
      final repo = TripRepository(db);
      final bundle = await _createSampleTrip(repo);

      await tester.pumpWidget(_wrapAddExpense(bundle: bundle, repo: repo));
      await _settle(tester);

      // Empty title triggers description field error
      await tester.tap(find.text('Save Expense'));
      await _settle(tester);
      expect(
        find.text('Enter a description for this expense.'),
        findsOneWidget,
      );

      // Typing title clears it immediately
      await tester.enterText(
        find.widgetWithText(TextField, 'e.g. Scuba, Dinner, Villa'),
        'Lunch',
      );
      await _settle(tester);
      expect(
        find.text('Enter a description for this expense.'),
        findsNothing,
      );

      // Zero amount triggers amount field error
      await tester.tap(find.text('Save Expense'));
      await _settle(tester);
      expect(
        find.text('Expense amount must be greater than zero.'),
        findsOneWidget,
      );

      // Typing positive amount clears it immediately
      await tester.enterText(
        find.byKey(const ValueKey<String>('expense-amount-field')),
        '600',
      );
      await _settle(tester);
      expect(
        find.text('Expense amount must be greater than zero.'),
        findsNothing,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    },
  );

  testWidgets(
    'editing a multi-payer expense preserves saved total and offers Use ₹X as total',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      final db = _openDb();
      final repo = TripRepository(db);
      final bundle = await _createSampleTrip(repo);
      final saved = await repo.saveExpense(
        ExpenseDraft(
          tripId: bundle.trip.id,
          title: 'Hotel',
          amountPaise: 300000,
          category: ExpenseCategory.stay,
          splitType: SplitType.equal,
          expenseDate: DateTime(2026, 12, 2),
          payers: <PayerShare>[
            PayerShare(memberId: bundle.members[0].id, paidPaise: 200000),
            PayerShare(memberId: bundle.members[1].id, paidPaise: 100000),
          ],
          splitInputs: bundle.members
              .map((m) => SplitInput(memberId: m.id))
              .toList(growable: false),
        ),
      );
      final refreshed = (await repo.getTripBundle(bundle.trip.id))!;

      await tester.pumpWidget(
        _wrapAddExpense(
          bundle: refreshed,
          repo: repo,
          editingExpense: saved,
        ),
      );
      await _settle(tester);
      expect(_amountField(tester).controller!.text, '3000');

      // Change Priya from 1000 to 1500 → saved total 3000 must NOT be overwritten
      await tester.enterText(
        find.byKey(const ValueKey<String>('payer-amount-Priya')),
        '1500',
      );
      await _settle(tester);
      expect(_amountField(tester).controller!.text, '3000');
      expect(find.text('₹500 over'), findsOneWidget);
      expect(find.text('Use ₹3,500 as total'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    },
  );
}

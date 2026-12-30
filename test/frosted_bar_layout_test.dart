import 'package:drift/drift.dart'
    show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tripsplit/core/money/currency.dart';
import 'package:tripsplit/core/theme/app_colors.dart';
import 'package:tripsplit/core/theme/app_theme.dart';
import 'package:tripsplit/data/database/app_database.dart';
import 'package:tripsplit/data/repositories/settings_repository.dart';
import 'package:tripsplit/data/repositories/trip_repository.dart';
import 'package:tripsplit/domain/models/enums.dart';
import 'package:tripsplit/domain/models/trip_models.dart';
import 'package:tripsplit/presentation/controllers/app_settings_controller.dart';
import 'package:tripsplit/presentation/screens/my_trips/my_trips_screen.dart';
import 'package:tripsplit/presentation/screens/trip_shell/trip_shell_screen.dart';
import 'package:tripsplit/presentation/widgets/frosted_bottom_bar.dart';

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

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('glass fill tokens match exact smoky frosted colors', () {
    expect(TripSplitColors.dark.glassFill, const Color(0x8C4B4848));
    expect(TripSplitColors.light.glassFill, const Color(0x8CFFFFFF));
  });

  testWidgets(
    'FrostedBottomBar uses exactly one BackdropFilter with sigma 40 and no heavy outer shadow',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            extendBody: true,
            body: const SizedBox.expand(),
            bottomNavigationBar: FrostedBottomBar(
              currentIndex: 0,
              onTap: (_) {},
              items: const <FrostedNavItem>[
                FrostedNavItem(icon: Icons.receipt_long_rounded, label: 'Expenses'),
                FrostedNavItem(icon: Icons.account_balance_wallet_rounded, label: 'Balances'),
                FrostedNavItem(icon: Icons.donut_large_rounded, label: 'Summary'),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final barFinder = find.byType(FrostedBottomBar);
      final filters = find.descendant(
        of: barFinder,
        matching: find.byType(BackdropFilter),
      );
      expect(filters, findsOneWidget);

      final barWidget = tester.widget<FrostedBottomBar>(barFinder);
      expect(barWidget.blurSigma, 40);

      // Verify no BoxShadow on the container inside the frosted bar
      final containers = tester.widgetList<Container>(
        find.descendant(of: barFinder, matching: find.byType(Container)),
      );
      for (final c in containers) {
        final dec = c.decoration;
        if (dec is ShapeDecoration) {
          expect(dec.shadows, isNull);
        }
      }
    },
  );

  for (final scenario in <({String name, double bottomPadding, double textScale})>[
    (name: 'gesture nav (24px)', bottomPadding: 24, textScale: 1.0),
    (name: 'three-button nav (48px)', bottomPadding: 48, textScale: 1.0),
    (name: 'gesture nav + large text (1.6x)', bottomPadding: 24, textScale: 1.6),
  ]) {
    testWidgets(
      'floating Add Expense & Settle Up clear FrostedBottomBar by >= 16px on ${scenario.name}',
      (tester) async {
        tester.view.physicalSize = const Size(390 * 2, 844 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.reset);

        final db = _openDb();
        final repo = TripRepository(db);
        final settings = AppSettingsController(SettingsRepository(db));
        final trip = await repo.createTrip(
          name: 'Overlap Check',
          startDate: DateTime(2026, 12, 1),
          endDate: DateTime(2026, 12, 5),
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
            title: 'Dinner',
            amountPaise: 120000,
            category: ExpenseCategory.food,
            splitType: SplitType.equal,
            expenseDate: DateTime(2026, 12, 1),
            payers: <PayerShare>[
              PayerShare(memberId: bundle.members[0].id, paidPaise: 120000),
            ],
            splitInputs: bundle.members
                .map((m) => SplitInput(memberId: m.id))
                .toList(growable: false),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: ThemeMode.dark,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: EdgeInsets.only(top: 24, bottom: scenario.bottomPadding),
                viewPadding:
                    EdgeInsets.only(top: 24, bottom: scenario.bottomPadding),
                textScaler: TextScaler.linear(scenario.textScale),
              ),
              child: child!,
            ),
            home: TripShellScreen(
              tripId: trip.id,
              tripRepository: repo,
              settingsController: settings,
            ),
          ),
        );
        await _settle(tester, steps: 6);
        expect(tester.takeException(), isNull);

        // Verify Expenses tab: Add Expense pill fully above FrostedBottomBar (>= 16px)
        final barRect = tester.getRect(
          find.descendant(
            of: find.byType(FrostedBottomBar),
            matching: find.byType(BackdropFilter),
          ),
        );
        final addExpenseRect = tester.getRect(find.text('Add Expense'));
        expect(barRect.top - addExpenseRect.bottom, greaterThanOrEqualTo(16));

        // Verify Balances tab: Settle Up pill fully above FrostedBottomBar (>= 16px)
        await tester.tap(find.text('Balances'));
        await _settle(tester, steps: 6);
        expect(tester.takeException(), isNull);
        final settleUpRect = tester.getRect(find.text('Settle Up'));
        expect(barRect.top - settleUpRect.bottom, greaterThanOrEqualTo(16));

        // Verify Summary tab has zero overflow
        await tester.tap(find.text('Summary'));
        await _settle(tester, steps: 6);
        expect(tester.takeException(), isNull);

        // Also check MyTripsScreen floating New Trip button under same insets
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: ThemeMode.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: EdgeInsets.only(top: 24, bottom: scenario.bottomPadding),
                viewPadding:
                    EdgeInsets.only(top: 24, bottom: scenario.bottomPadding),
                textScaler: TextScaler.linear(scenario.textScale),
              ),
              child: child!,
            ),
            home: MyTripsScreen(
              tripRepository: repo,
              settingsController: settings,
            ),
          ),
        );
        await _settle(tester, steps: 6);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        settings.dispose();
        await db.close();
      },
    );
  }
}

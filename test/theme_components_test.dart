import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tripsplit/core/money/currency.dart';
import 'package:tripsplit/core/theme/app_colors.dart';
import 'package:tripsplit/core/theme/app_theme.dart';
import 'package:tripsplit/presentation/widgets/app_chip.dart';
import 'package:tripsplit/presentation/widgets/confirm_delete_sheet.dart';
import 'package:tripsplit/presentation/widgets/frosted_bottom_bar.dart';
import 'package:tripsplit/presentation/widgets/pill_button.dart';

void main() {
  group('Currency formatting', () {
    test('formats INR with Indian numbering and hides .00 by default', () {
      expect(AppCurrency.inr.format(2110000), '₹21,100');
      expect(AppCurrency.inr.format(12500000), '₹1,25,000');
      expect(AppCurrency.inr.format(125050), '₹1,250.50');
      expect(AppCurrency.inr.format(750000, showSign: true), '+₹7,500');
      expect(AppCurrency.inr.format(-380000, showSign: true), '-₹3,800');
    });

    test('formats USD, EUR, and GBP with standard grouping', () {
      expect(AppCurrency.usd.format(12500000), r'$125,000');
      expect(AppCurrency.eur.format(99950), '€999.50');
      expect(AppCurrency.gbp.format(420000), '£4,200');
    });
  });

  group('Theme tokens', () {
    test('dark and light themes expose TripSplitColors extension', () {
      final dark = AppTheme.dark();
      final light = AppTheme.light();

      expect(dark.extension<TripSplitColors>()!.surface, const Color(0xFF1C1C1C));
      expect(light.extension<TripSplitColors>()!.surface, const Color(0xFFEDE4E3));
      expect(dark.extension<TripSplitColors>()!.onPrimary, Colors.white);
      expect(dark.extension<TripSplitColors>()!.onAccent, Colors.white);
      expect(light.extension<TripSplitColors>()!.onPrimary, Colors.white);
      expect(light.extension<TripSplitColors>()!.onAccent, Colors.white);
    });
  });

  group('Reusable components', () {
    testWidgets('rose button and badge render white semi-bold text', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Column(
              children: <Widget>[
                PillButton(
                  label: 'Save Split',
                  variant: PillButtonVariant.rose,
                  onPressed: () {},
                ),
                const AppChip(
                  label: 'Active',
                  style: AppChipStyle.roseBadge,
                ),
              ],
            ),
          ),
        ),
      );

      final btnText = tester.widget<Text>(find.text('Save Split'));
      expect(btnText.style?.color, Colors.white);
      expect(btnText.style?.fontWeight, FontWeight.w600);

      final badgeText = tester.widget<Text>(find.text('Active'));
      expect(badgeText.style?.color, Colors.white);
      expect(badgeText.style?.fontWeight, FontWeight.w600);
    });

    testWidgets('frosted bottom bar switches active tab cleanly', (
      tester,
    ) async {
      var tab = 0;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => MaterialApp(
            theme: AppTheme.dark(),
            home: Scaffold(
              extendBody: true,
              body: const SizedBox.expand(),
              bottomNavigationBar: FrostedBottomBar(
                currentIndex: tab,
                onTap: (i) => setState(() => tab = i),
                items: const <FrostedNavItem>[
                  FrostedNavItem(
                    icon: Icons.receipt_long_rounded,
                    label: 'Expenses',
                  ),
                  FrostedNavItem(
                    icon: Icons.account_balance_wallet_rounded,
                    label: 'Balances',
                  ),
                  FrostedNavItem(
                    icon: Icons.donut_large_rounded,
                    label: 'Summary',
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Balances'));
      await tester.pumpAndSettle();
      final bar = tester.widget<FrostedBottomBar>(find.byType(FrostedBottomBar));
      expect(bar.currentIndex, 1);
    });

    testWidgets('delete confirmation sheet opens and cancels cleanly', (
      tester,
    ) async {
      bool? confirmed;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Builder(
              builder: (context) => PillButton(
                label: 'Delete',
                variant: PillButtonVariant.destructive,
                onPressed: () async {
                  confirmed = await showConfirmDeleteSheet(
                    context: context,
                    title: 'Delete preview item?',
                    message: 'Confirmation sheet check.',
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete preview item?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Delete preview item?'), findsNothing);
      expect(confirmed, isFalse);
    });
  });
}

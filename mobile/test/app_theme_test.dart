import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/core/theme/app_theme.dart';
import 'package:sakuku/core/theme/finance_widgets.dart';

void main() {
  test('theme uses the shared colorful palette and rounded surfaces', () {
    final theme = AppTheme.light;
    final cardShape = theme.cardTheme.shape! as RoundedRectangleBorder;

    expect(theme.colorScheme.primary, AppPalette.primary);
    expect(theme.scaffoldBackgroundColor, AppPalette.canvas);
    expect(AppPalette.pinkBlock, const Color(0xFFF25C84));
    expect(AppPalette.tealBlock, const Color(0xFF237463));
    expect(AppPalette.orangeBlock, const Color(0xFFF5A623));
    expect(AppPalette.lavender, const Color(0xFF9085E8));
    expect(cardShape.borderRadius, BorderRadius.circular(AppRadius.large));
    expect(
      theme.filledButtonTheme.style?.backgroundColor?.resolve({}),
      AppPalette.darkInk,
    );
  });

  test('wallet names resolve to visible, relevant finance icons', () {
    expect(financeWalletIcon('SeaBank', 'bank'), Icons.savings_rounded);
    expect(financeWalletIcon('BNI', 'bank'), Icons.account_balance_rounded);
    expect(
      financeWalletIcon('DANA', 'e_wallet'),
      Icons.account_balance_wallet_rounded,
    );
  });

  testWidgets('bottom navigation retains the four main destinations', (
    tester,
  ) async {
    var selectedIndex = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            bottomNavigationBar: FinanceNavigationBar(
              selectedIndex: selectedIndex,
              onDestinationSelected: (index) {
                setState(() => selectedIndex = index);
              },
            ),
          ),
        ),
      ),
    );

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Dompet'), findsOneWidget);
    expect(find.text('Anggaran'), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);
    final navigation = tester.widget<Container>(
      find.byKey(const ValueKey('finance-navigation-bar')),
    );
    final decoration = navigation.decoration! as BoxDecoration;
    expect(decoration.color, AppPalette.darkInk);
    expect(decoration.borderRadius, BorderRadius.circular(36));

    await tester.tap(find.text('Dompet'));
    await tester.pumpAndSettle();

    expect(selectedIndex, 1);
  });
}

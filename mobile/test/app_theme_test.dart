import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/core/theme/app_theme.dart';
import 'package:sakuku/core/theme/finance_widgets.dart';

void main() {
  test('theme uses the shared colorful palette and rounded surfaces', () {
    final theme = AppTheme.light;
    final cardShape = theme.cardTheme.shape! as RoundedRectangleBorder;

    expect(theme.colorScheme.primary, AppPalette.primary);
    expect(theme.scaffoldBackgroundColor, AppPalette.canvas);
    expect(theme.textTheme.headlineLarge?.fontFamily, 'Rubik');
    expect(theme.textTheme.bodyMedium?.fontFamily, 'Plus Jakarta Sans');
    expect(theme.textTheme.titleLarge?.fontFamily, 'Plus Jakarta Sans');
    expect(AppPalette.pinkBlock, const Color(0xFFF25C84));
    expect(AppPalette.tealBlock, const Color(0xFF237463));
    expect(AppPalette.orangeBlock, const Color(0xFFF5A623));
    expect(AppPalette.lavender, const Color(0xFF9085E8));
    expect(cardShape.borderRadius, BorderRadius.circular(AppRadius.xLarge));
    expect(AppRadius.extraLarge, 36);
    expect(
      theme.filledButtonTheme.style?.backgroundColor?.resolve({}),
      AppPalette.darkInk,
    );
  });

  test('local font and logo assets are bundled', () async {
    for (final asset in [
      'assets/fonts/rubik/Rubik-Variable.ttf',
      'assets/fonts/plus_jakarta_sans/PlusJakartaSans-Variable.ttf',
      'assets/branding/sakuku-logo.png',
      'assets/branding/sakuku-mark.png',
    ]) {
      final data = await rootBundle.load(asset);
      expect(data.lengthInBytes, greaterThan(0), reason: asset);
    }
  });

  test('wallet names resolve to visible, relevant finance icons', () {
    expect(financeWalletIcon('SeaBank', 'bank'), Icons.savings_rounded);
    expect(financeWalletIcon('BNI', 'bank'), Icons.account_balance_rounded);
    expect(financeCategoryColor('Makan & Minum'), AppPalette.orangeBlock);
    expect(financeCategoryColor('Transportasi'), AppPalette.tealBlock);
    expect(financeCategoryColor('Belanja & Hiburan'), AppPalette.pinkBlock);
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
    final destinations = find.descendant(
      of: find.byType(FinanceNavigationBar),
      matching: find.byType(AnimatedContainer),
    );
    Color selectedColor() {
      return (tester
                  .widget<AnimatedContainer>(destinations.at(selectedIndex))
                  .decoration!
              as BoxDecoration)
          .color!;
    }

    expect(selectedColor(), AppPalette.pinkBlock);

    await tester.tap(find.text('Dompet'));
    await tester.pumpAndSettle();

    expect(selectedIndex, 1);
    expect(selectedColor(), AppPalette.tealBlock);

    await tester.tap(find.text('Anggaran'));
    await tester.pumpAndSettle();

    expect(selectedIndex, 2);
    expect(selectedColor(), AppPalette.orangeBlock);

    await tester.tap(find.text('Pengaturan'));
    await tester.pumpAndSettle();

    expect(selectedIndex, 3);
    expect(selectedColor(), AppPalette.lavender);
  });

  testWidgets('wallet banner shows the live count and visible balance', (
    tester,
  ) async {
    var toggled = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: WalletBalanceBanner(
            activeWalletCount: 3,
            balance: 1500000,
            hidden: false,
            onToggle: () => toggled = true,
            onRefresh: () {},
            refreshEnabled: true,
          ),
        ),
      ),
    );

    expect(find.text('Dompet Saya'), findsOneWidget);
    expect(find.text('3 Aktif'), findsOneWidget);
    expect(find.text('Total Saldo Aktif'), findsOneWidget);
    expect(find.text('Rp1.500.000'), findsOneWidget);

    await tester.tap(find.byTooltip('Sembunyikan saldo'));
    expect(toggled, isTrue);
  });
}

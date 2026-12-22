import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/core/theme/app_theme.dart';
import 'package:sakuku/core/theme/finance_widgets.dart';

void main() {
  test(
    'theme uses the shared pastel financial palette and rounded surfaces',
    () {
      final theme = AppTheme.light;
      final cardShape = theme.cardTheme.shape! as RoundedRectangleBorder;

      expect(theme.colorScheme.primary, AppPalette.primary);
      expect(theme.scaffoldBackgroundColor, AppPalette.canvas);
      expect(cardShape.borderRadius, BorderRadius.circular(AppRadius.large));
      expect(theme.navigationBarTheme.indicatorColor, AppPalette.lavender);
    },
  );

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

    await tester.tap(find.text('Dompet'));
    await tester.pumpAndSettle();

    expect(selectedIndex, 1);
  });
}

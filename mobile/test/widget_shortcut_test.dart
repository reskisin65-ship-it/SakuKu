import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/features/shortcuts/presentation/widget_shortcut_settings_screen.dart';

void main() {
  testWidgets('WidgetShortcutSettingsScreen renders widget preview, pin button, and app shortcuts info', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: WidgetShortcutSettingsScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Widget & Jalan Pintas'), findsOneWidget);
    expect(find.text('SakuKu • Total Saldo'), findsOneWidget);
    expect(find.text('Sematkan Widget ke Layar Utama'), findsOneWidget);
    expect(find.text('Jalan Pintas Ikon Aplikasi'), findsOneWidget);
  });
}

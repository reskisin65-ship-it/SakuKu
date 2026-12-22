import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/features/security/presentation/pin_dialog.dart';

void main() {
  testWidgets('PIN setup requires six matching digits before returning', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    String? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showPinSetupDialog(context);
              },
              child: const Text('Buat PIN'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buat PIN'));
    await tester.pumpAndSettle();
    for (final digit in '123456'.split('')) {
      await tester.tap(find.text(digit));
    }
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    expect(find.text('Konfirmasi PIN 6 digit'), findsOneWidget);
    for (final digit in '123455'.split('')) {
      await tester.tap(find.text(digit));
    }
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('PIN tidak sama. Coba ulangi.'), findsOneWidget);
    for (final digit in '123456'.split('')) {
      await tester.tap(find.text(digit));
    }
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(result, '123456');
  });
}

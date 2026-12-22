import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/features/notifications/data/bank_notification_models.dart';
import 'package:sakuku/features/notifications/presentation/notification_listener_settings.dart';

void main() {
  testWidgets('preset uses a switch and has no destination-wallet dropdown', (
    tester,
  ) async {
    const source = NotificationSource(
      id: 'seabank',
      label: 'SeaBank',
      packages: ['id.co.bankbkemobile.digitalbank'],
      kind: NotificationSourceKind.bank,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NotificationSourcePresetTile(
            source: source,
            installedApps: const [],
            enabled: false,
            error: null,
            busy: false,
            onChanged: (_) {},
          ),
        ),
      ),
    );

    expect(find.byType(SwitchListTile), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<int>), findsNothing);
    expect(find.text('SeaBank'), findsOneWidget);
    expect(find.text('Dompet tujuan'), findsNothing);
  });
}

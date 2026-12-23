import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/features/notifications/presentation/daily_reminder_settings.dart';

void main() {
  testWidgets('shows and saves the selected reminder time', (tester) async {
    String savedTime = '20:00';

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => DailyReminderSettings(
              enabled: true,
              time: savedTime,
              saving: false,
              error: null,
              onEnabledChanged: (_) async {},
              onTimeChanged: (time) async {
                savedTime = dailyReminderTimeForApi(time);
                setState(() {});
              },
              timePicker: (context, initialTime) async {
                expect(initialTime, const TimeOfDay(hour: 20, minute: 0));
                return const TimeOfDay(hour: 21, minute: 30);
              },
            ),
          ),
        ),
      ),
    );

    expect(find.text('Jam pengingat'), findsOneWidget);
    expect(find.text('20.00'), findsOneWidget);

    await tester.tap(find.text('20.00'));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();

    expect(savedTime, '21:30');
    expect(find.text('21.30'), findsOneWidget);
  });

  testWidgets('shows saving and error feedback and disables controls', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DailyReminderSettings(
            enabled: true,
            time: '20:00',
            saving: true,
            error: 'Gagal menyimpan jam pengingat.',
            onEnabledChanged: _unexpectedToggle,
            onTimeChanged: _unexpectedTime,
          ),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Gagal menyimpan jam pengingat.'), findsOneWidget);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
      isNull,
    );
    expect(
      tester
          .widget<ListTile>(
            find.ancestor(
              of: find.text('Jam pengingat'),
              matching: find.byType(ListTile),
            ),
          )
          .onTap,
      isNull,
    );
    await tester.tap(find.byType(Switch));
    await tester.pump();
  });
}

Future<void> _unexpectedToggle(bool enabled) async {
  throw StateError('A disabled toggle must not run.');
}

Future<void> _unexpectedTime(TimeOfDay time) async {
  throw StateError('A disabled time picker must not run.');
}

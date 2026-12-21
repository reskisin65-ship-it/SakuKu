import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/features/notifications/data/notification_payload.dart';

void main() {
  test('budget warning payload maps to budget destination', () {
    expect(
      notificationDestination({
        'type': 'budget_warning',
        'budget_id': '12',
        'threshold': '80',
      }),
      NotificationDestination.budget,
    );
  });

  test('daily reminder payload maps to transactions destination', () {
    expect(
      notificationDestination({
        'type': 'daily_reminder',
        'route': 'transactions',
      }),
      NotificationDestination.transactions,
    );
  });

  test('unknown payload has no destination', () {
    expect(notificationDestination({'type': 'other'}), isNull);
  });
}

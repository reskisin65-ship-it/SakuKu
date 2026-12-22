import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/features/notifications/data/bank_notification_models.dart';
import 'package:sakuku/features/notifications/data/notification_confirmation_queue.dart';
import 'package:sakuku/features/notifications/data/notification_parser.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database database;
  late NotificationConfirmationQueue queue;

  setUp(() {
    queue = NotificationConfirmationQueue(
      opener: (_) async {
        database = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
        return database;
      },
    );
  });

  tearDown(() async {
    await queue.close();
  });

  test('persists extracted fields without notification text', () async {
    final source = notificationSourcePresetForId('seabank')!;
    const notificationText =
        'Simulasi fiktif: transfer real-time senilai Rp20.000.';
    final candidate = NotificationParser.parse(
      source,
      NotificationEvent(
        packageName: 'id.co.bankbkemobile.digitalbank',
        postTime: DateTime(2026, 12, 22, 10).millisecondsSinceEpoch,
        title: 'Realtime Transfer',
        text: notificationText,
        subText: null,
        bigText: null,
      ),
    )!;

    expect(await queue.enqueuePending(candidate), isTrue);
    expect(await queue.enqueuePending(candidate), isFalse);
    final row = (await database.query('notification_confirmation_queue'))
        .single;
    expect(row['source_label'], 'SeaBank');
    expect(row['transaction_type'], 'pengeluaran');
    expect(row.containsKey('transaction_date'), isTrue);
    expect(row.containsKey('text'), isFalse);
    expect(row.containsKey('title'), isFalse);
    expect(row.values, isNot(contains(notificationText)));

    final restored = (await queue.getPending()).single;
    expect(restored.sourceName, 'SeaBank');
    expect(restored.transactionType, 'pengeluaran');
    expect(restored.transactionDate, candidate.transactionDate);
  });
}

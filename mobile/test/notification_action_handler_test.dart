import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sakuku/core/network/api_client.dart';
import 'package:sakuku/features/notifications/data/bank_notification_models.dart';
import 'package:sakuku/features/notifications/data/notification_action_handler.dart';
import 'package:sakuku/features/notifications/data/notification_confirmation_queue.dart';
import 'package:sakuku/features/notifications/data/notification_storage.dart';
import 'package:sakuku/features/transactions/data/connectivity_monitor.dart';
import 'package:sakuku/features/transactions/data/offline_transaction_queue.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late NotificationConfirmationQueue confirmationQueue;
  late Database confirmationDatabase;
  late OfflineTransactionQueue offlineQueue;
  late Database offlineDatabase;

  setUp(() async {
    confirmationQueue = NotificationConfirmationQueue(
      opener: (_) async {
        confirmationDatabase = await databaseFactoryFfi.openDatabase(
          inMemoryDatabasePath,
        );
        return confirmationDatabase;
      },
    );
    offlineQueue = OfflineTransactionQueue(
      opener: (_) async {
        offlineDatabase = await databaseFactoryFfi.openDatabase(
          inMemoryDatabasePath,
        );
        return offlineDatabase;
      },
    );
  });

  tearDown(() async {
    await confirmationQueue.close();
    await offlineQueue.close();
  });

  NotificationActionProcessor createProcessor({
    required ConnectivityMonitor connectivity,
    Future<String?> Function()? readSessionToken,
    ApiClient Function(String baseUrl)? createApiClient,
    Future<void> Function(String identity)? cancelNotification,
    Future<void> Function(String identity)? showFailure,
  }) {
    return NotificationActionProcessor(
      queue: confirmationQueue,
      offlineQueue: offlineQueue,
      readSessionToken: readSessionToken ?? () async => 'available',
      createApiClient:
          createApiClient ?? (baseUrl) => ApiClient(baseUrl: baseUrl),
      connectivity: connectivity,
      storage: NotificationStorage(),
      cancelNotification: cancelNotification ?? (_) async {},
      showFailure: showFailure ?? (_) async {},
    );
  }

  test(
    'background Yes queues offline and confirms the pending identity',
    () async {
      final candidate = _candidate();
      await confirmationQueue.enqueuePending(candidate);
      final cancelled = <String>[];
      final processor = createProcessor(
        connectivity: _FakeConnectivity([]),
        cancelNotification: (identity) async => cancelled.add(identity),
      );

      await processor.handle(_payload(candidate), 'yes');

      expect(await offlineQueue.count(), 1);
      expect(
        (await confirmationQueue.getByIdentity(candidate.identity))?.identity,
        candidate.identity,
      );
      expect(
        (await confirmationDatabase.query(
          'notification_confirmation_queue',
          columns: ['status'],
        )).single['status'],
        'confirmed',
      );
      expect(await confirmationQueue.getPending(), isEmpty);
      expect(cancelled, [candidate.identity]);
    },
  );

  test('background No ignores the identity without recording', () async {
    final candidate = _candidate();
    await confirmationQueue.enqueuePending(candidate);
    final cancelled = <String>[];
    final processor = createProcessor(
      connectivity: _FakeConnectivity([]),
      cancelNotification: (identity) async => cancelled.add(identity),
    );

    await processor.handle(_payload(candidate), 'no');

    expect(await offlineQueue.count(), 0);
    expect(
      (await confirmationDatabase.query(
        'notification_confirmation_queue',
        columns: ['status'],
      )).single['status'],
      'ignored',
    );
    expect(cancelled, [candidate.identity]);
  });

  test(
    'unreachable API queues transaction and preserves confirmation outcome',
    () async {
      final candidate = _candidate();
      await confirmationQueue.enqueuePending(candidate);
      String? apiBaseUrl;
      final processor = createProcessor(
        connectivity: _FakeConnectivity([ConnectivityResult.wifi]),
        createApiClient: (baseUrl) {
          apiBaseUrl = baseUrl;
          return ApiClient(client: _UnreachableClient(), baseUrl: baseUrl);
        },
      );

      await processor.handle(_payload(candidate), 'yes');

      expect(apiBaseUrl, 'https://api.example.invalid/api/v1');
      expect(await offlineQueue.count(), 1);
      expect(
        (await offlineDatabase.query('transaction_queue')).single['status'],
        'pending',
      );
      expect(
        (await confirmationQueue.getByIdentity(candidate.identity))?.identity,
        candidate.identity,
      );
      expect(
        (await confirmationDatabase.query(
          'notification_confirmation_queue',
          columns: ['status'],
        )).single['status'],
        'confirmed',
      );
    },
  );

  test(
    'failed action restores pending confirmation and reports failure',
    () async {
      final candidate = _candidate();
      await confirmationQueue.enqueuePending(candidate);
      final failures = <String>[];
      final processor = createProcessor(
        connectivity: _FakeConnectivity([]),
        readSessionToken: () async => null,
        showFailure: (identity) async => failures.add(identity),
      );

      await processor.handle(_payload(candidate), 'yes');

      expect(
        (await confirmationQueue.getByIdentity(candidate.identity))?.identity,
        candidate.identity,
      );
      expect(
        (await confirmationDatabase.query(
          'notification_confirmation_queue',
          columns: ['status'],
        )).single['status'],
        'pending',
      );
      expect(failures, [candidate.identity]);
    },
  );
}

BankNotificationCandidate _candidate() => BankNotificationCandidate(
  sourceId: 'org.fictional.bank',
  sourceLabel: 'Bank Fiktif',
  postTime: DateTime(2026, 12, 22, 10).millisecondsSinceEpoch,
  transactionDate: DateTime(2026, 12, 22, 10),
  amount: 20000,
  merchant: null,
  suggestedCategoryName: 'Lainnya',
  transactionType: 'pengeluaran',
  walletId: 1,
  categoryId: 10,
);

String _payload(BankNotificationCandidate candidate) =>
    '{"type":"recording_confirmation","identity":"${candidate.identity}",'
    '"api_base_url":"https://api.example.invalid/api/v1"}';

class _FakeConnectivity implements ConnectivityMonitor {
  const _FakeConnectivity(this.results);

  final List<ConnectivityResult> results;

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => results;

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      const Stream.empty();
}

class _UnreachableClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    throw const SocketException('API unavailable in test');
  }
}

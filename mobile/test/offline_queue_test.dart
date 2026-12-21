import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuku/core/network/api_client.dart';
import 'package:sakuku/features/transactions/data/connectivity_monitor.dart';
import 'package:sakuku/features/transactions/data/offline_sync_service.dart';
import 'package:sakuku/features/transactions/data/offline_transaction_queue.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late OfflineTransactionQueue queue;

  setUp(() {
    queue = OfflineTransactionQueue(
      opener: (_) => databaseFactoryFfi.openDatabase(inMemoryDatabasePath),
    );
  });

  tearDown(() async {
    await queue.close();
  });

  test('queue saves, retrieves, rejects, retries, and deduplicates', () async {
    final payload = _payload('client-1');

    expect(await queue.enqueue(payload), isTrue);
    expect(await queue.enqueue(payload), isFalse);
    expect(await queue.count(), 1);

    var items = await queue.getAll();
    expect(items.single.payload['client_uuid'], 'client-1');
    expect(items.single.status, 'pending');

    await queue.markRejected('client-1', 'Kategori tidak cocok.');
    items = await queue.getAll();
    expect(items.single.status, 'rejected');
    expect(items.single.lastError, 'Kategori tidak cocok.');

    await queue.retry('client-1');
    expect((await queue.getPending()).single.status, 'pending');

    await queue.delete('client-1');
    expect(await queue.count(), 0);
  });

  test('sync removes created and existing items', () async {
    final created = _payload('client-2');
    final existing = _payload('client-3');
    await queue.enqueue(created);
    await queue.enqueue(existing);

    final client = ApiClient(
      client: MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['items'], [created, existing]);
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Berhasil.',
            'data': {
              'results': [
                {'client_uuid': 'client-2', 'status': 'created'},
                {'client_uuid': 'client-3', 'status': 'existing'},
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final service = OfflineSyncService(
      apiClient: client,
      sessionTokenProvider: () => 'session-token',
      queue: queue,
      connectivity: _FakeConnectivityMonitor(),
    );

    await service.sync();
    expect(await queue.count(), 0);
    service.dispose();
  });

  test('sync keeps rejected item with reason', () async {
    final payload = _payload('client-4');
    await queue.enqueue(payload);

    final client = ApiClient(
      client: MockClient((_) async {
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Berhasil.',
            'data': {
              'results': [
                {
                  'client_uuid': 'client-4',
                  'status': 'rejected',
                  'reason': 'Kategori tidak cocok.',
                },
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final service = OfflineSyncService(
      apiClient: client,
      sessionTokenProvider: () => 'session-token',
      queue: queue,
      connectivity: _FakeConnectivityMonitor(),
    );

    await service.sync();

    final item = (await queue.getAll()).single;
    expect(item.status, 'rejected');
    expect(item.lastError, 'Kategori tidak cocok.');
    service.dispose();
  });

  test('network failure keeps item and increments attempts', () async {
    final payload = _payload('client-5');
    await queue.enqueue(payload);

    final client = ApiClient(
      client: MockClient((_) async {
        throw http.ClientException('offline');
      }),
    );
    final service = OfflineSyncService(
      apiClient: client,
      sessionTokenProvider: () => 'session-token',
      queue: queue,
      connectivity: _FakeConnectivityMonitor(),
    );

    await service.sync();

    final item = (await queue.getAll()).single;
    expect(item.status, 'pending');
    expect(item.attemptCount, 1);
    service.dispose();
  });
}

Map<String, dynamic> _payload(String clientUuid) {
  return {
    'client_uuid': clientUuid,
    'wallet_id': 1,
    'category_id': 2,
    'type': 'pengeluaran',
    'amount': 500,
    'transaction_date': '2026-12-21T10:00:00+07:00',
    'note': null,
  };
}

class _FakeConnectivityMonitor implements ConnectivityMonitor {
  @override
  Future<List<ConnectivityResult>> checkConnectivity() async {
    return [ConnectivityResult.wifi];
  }

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      const Stream.empty();
}

// ignore_for_file: prefer_initializing_formals

import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import 'connectivity_monitor.dart';
import 'offline_transaction.dart';
import 'offline_transaction_queue.dart';

enum OfflineSubmissionStatus { synced, queued, rejected }

class OfflineSubmissionResult {
  OfflineSubmissionResult({required this.status, this.reason});

  final OfflineSubmissionStatus status;
  final String? reason;
}

class OfflineSyncService extends ChangeNotifier {
  OfflineSyncService({
    required ApiClient apiClient,
    required String? Function() sessionTokenProvider,
    required OfflineTransactionQueue queue,
    required ConnectivityMonitor connectivity,
  }) : _apiClient = apiClient,
       _sessionTokenProvider = sessionTokenProvider,
       _queue = queue,
       _connectivity = connectivity;

  final ApiClient _apiClient;
  final String? Function() _sessionTokenProvider;
  final OfflineTransactionQueue _queue;
  final ConnectivityMonitor _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  bool _syncing = false;
  int _pendingCount = 0;
  List<OfflineTransaction> _items = [];

  int get pendingCount => _pendingCount;
  List<OfflineTransaction> get items => List.unmodifiable(_items);

  Future<void> initialize() async {
    await load();
    await sync();
    _connectivitySubscription ??= _connectivity.onConnectivityChanged.listen(
      (_) => sync(),
    );
  }

  Future<void> load() async {
    _items = await _queue.getAll();
    _pendingCount = _items.length;
    notifyListeners();
  }

  Future<void> sync() async {
    if (_syncing) {
      return;
    }
    _syncing = true;

    try {
      if (!await _isOnline()) {
        return;
      }

      final sessionToken = _sessionTokenProvider();
      if (sessionToken == null) {
        return;
      }

      final pending = await _queue.getPending();
      for (var offset = 0; offset < pending.length; offset += 50) {
        final batch = pending.skip(offset).take(50).toList();
        await _syncBatch(sessionToken, batch);
      }
    } on Object {
      debugPrint('Sinkronisasi antrean transaksi gagal.');
    } finally {
      _syncing = false;
      await load();
    }
  }

  /// Integration point for F06/F07: call this with the transaction payload.
  Future<OfflineSubmissionResult> submitTransaction(
    Map<String, dynamic> payload,
  ) async {
    final clientUuid = payload['client_uuid'];
    if (clientUuid is! String || clientUuid.isEmpty) {
      throw ArgumentError('client_uuid wajib diisi.');
    }

    if (!await _isOnline()) {
      await _queue.enqueue(payload);
      await load();
      return OfflineSubmissionResult(status: OfflineSubmissionStatus.queued);
    }

    final sessionToken = _sessionTokenProvider();
    if (sessionToken == null) {
      throw StateError('Sesi pengguna tidak tersedia.');
    }

    try {
      final results = await _syncBatchApi(sessionToken, [payload]);
      final result = results.first;
      final status = result['status'];
      if (status == 'created' || status == 'existing') {
        await _queue.delete(clientUuid);
        await load();
        return OfflineSubmissionResult(status: OfflineSubmissionStatus.synced);
      }
      if (status == 'rejected') {
        await _queue.enqueue(payload);
        await _queue.markRejected(
          clientUuid,
          result['reason'] as String? ?? 'Transaksi ditolak.',
        );
        await load();
        return OfflineSubmissionResult(
          status: OfflineSubmissionStatus.rejected,
          reason: result['reason'] as String?,
        );
      }
    } on ApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        rethrow;
      }
    } on Object {
      // Network failures are queued for automatic retry.
    }

    await _queue.enqueue(payload);
    await _queue.markNetworkFailure(
      clientUuid,
      'Pengiriman gagal. Akan dicoba lagi.',
    );
    await load();
    return OfflineSubmissionResult(status: OfflineSubmissionStatus.queued);
  }

  Future<void> retry(String clientUuid) async {
    await _queue.retry(clientUuid);
    await sync();
  }

  Future<void> retryRejected() async {
    await _queue.retryRejected();
    await sync();
  }

  Future<void> remove(String clientUuid) async {
    await _queue.delete(clientUuid);
    await load();
  }

  Future<void> _syncBatch(
    String sessionToken,
    List<OfflineTransaction> batch,
  ) async {
    try {
      final results = await _syncBatchApi(
        sessionToken,
        batch.map((item) => item.payload).toList(),
      );
      final resultByUuid = <String, Map<String, dynamic>>{
        for (final result in results)
          if (result['client_uuid'] is String)
            result['client_uuid'] as String: result,
      };

      for (final item in batch) {
        final result = resultByUuid[item.clientUuid];
        final status = result?['status'];
        if (status == 'created' || status == 'existing') {
          await _queue.delete(item.clientUuid);
        } else if (status == 'rejected') {
          await _queue.markRejected(
            item.clientUuid,
            result?['reason'] as String? ?? 'Transaksi ditolak.',
          );
        } else {
          await _queue.markNetworkFailure(
            item.clientUuid,
            'Respons sinkronisasi tidak lengkap.',
          );
        }
      }
    } on Object {
      for (final item in batch) {
        await _queue.markNetworkFailure(
          item.clientUuid,
          'Pengiriman gagal. Akan dicoba lagi.',
        );
      }
    }
  }

  Future<List<Map<String, dynamic>>> _syncBatchApi(
    String sessionToken,
    List<Map<String, dynamic>> items,
  ) async {
    final response = await _apiClient.syncTransactions(sessionToken, items);
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw StateError('Respons sinkronisasi tidak valid.');
    }
    final results = data['results'];
    if (results is! List) {
      throw StateError('Respons sinkronisasi tidak valid.');
    }
    return results.whereType<Map<String, dynamic>>().toList();
  }

  Future<bool> _isOnline() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return results.any((result) => result != ConnectivityResult.none);
    } on Object {
      debugPrint('Pemeriksaan koneksi gagal.');
      return false;
    }
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }
}

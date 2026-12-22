// ignore_for_file: prefer_initializing_formals

import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/session_storage.dart';
import '../../transactions/data/connectivity_monitor.dart';
import '../../transactions/data/offline_sync_service.dart';
import '../../transactions/data/offline_transaction_queue.dart';
import 'bank_notification_models.dart';
import 'notification_confirmation_queue.dart';
import 'notification_copy.dart';
import 'notification_storage.dart';

@pragma('vm:entry-point')
void notificationActionBackgroundCallback(NotificationResponse response) {
  final action = response.actionId;
  final payload = response.payload;
  if ((action != 'yes' && action != 'no') ||
      payload == null ||
      payload.isEmpty) {
    return;
  }
  debugPrint('Aksi notifikasi pencatatan diterima.');
  unawaited(_handleBackgroundAction(payload, action!));
}

Future<void> _handleBackgroundAction(String payload, String action) async {
  ui.DartPluginRegistrant.ensureInitialized();
  final queue = NotificationConfirmationQueue();
  final offlineQueue = OfflineTransactionQueue();
  final plugin = FlutterLocalNotificationsPlugin();
  try {
    await NotificationActionProcessor(
      queue: queue,
      offlineQueue: offlineQueue,
      readSessionToken: SessionStorage().readToken,
      createApiClient: (baseUrl) => ApiClient(baseUrl: baseUrl),
      connectivity: ConnectivityPlusMonitor(Connectivity()),
      storage: NotificationStorage(),
      cancelNotification: (identity) =>
          plugin.cancel(id: notificationIdForIdentity(identity)),
      showFailure: (identity) => _showActionFailure(plugin, identity),
    ).handle(payload, action);
  } finally {
    await offlineQueue.close();
    await queue.close();
  }
}

class NotificationActionProcessor {
  NotificationActionProcessor({
    required NotificationConfirmationQueue queue,
    required OfflineTransactionQueue offlineQueue,
    required Future<String?> Function() readSessionToken,
    required ApiClient Function(String baseUrl) createApiClient,
    required ConnectivityMonitor connectivity,
    required NotificationStorage storage,
    required Future<void> Function(String identity) cancelNotification,
    required Future<void> Function(String identity) showFailure,
  }) : _queue = queue,
       _offlineQueue = offlineQueue,
       _readSessionToken = readSessionToken,
       _createApiClient = createApiClient,
       _connectivity = connectivity,
       _storage = storage,
       _cancelNotification = cancelNotification,
       _showFailure = showFailure;

  final NotificationConfirmationQueue _queue;
  final OfflineTransactionQueue _offlineQueue;
  final Future<String?> Function() _readSessionToken;
  final ApiClient Function(String baseUrl) _createApiClient;
  final ConnectivityMonitor _connectivity;
  final NotificationStorage _storage;
  final Future<void> Function(String identity) _cancelNotification;
  final Future<void> Function(String identity) _showFailure;

  Future<void> handle(String payload, String action) async {
    String? identity;
    OfflineSyncService? sync;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map<String, dynamic> ||
          (decoded['type'] != 'recording_confirmation' &&
              decoded['type'] != 'a11_confirmation') ||
          decoded['identity'] is! String) {
        return;
      }
      identity = decoded['identity'] as String;
      final candidate = await _queue.getPendingByIdentity(identity);
      if (candidate == null) {
        return;
      }

      if (action == 'no') {
        if (!await _queue.markIgnored(candidate)) {
          return;
        }
        await _cancelNotification(candidate.identity);
        final pairedIdentity = candidate.pairedIdentity;
        if (pairedIdentity != null) {
          await _cancelNotification(pairedIdentity);
        }
        return;
      }
      if (action != 'yes' || !await _queue.markProcessing(identity)) {
        return;
      }

      final token = await _readSessionToken();
      if (token == null || token.isEmpty) {
        throw StateError('Sesi pengguna tidak tersedia.');
      }
      final baseUrl = _apiBaseUrl(decoded);
      final apiClient = _createApiClient(baseUrl);
      sync = OfflineSyncService(
        apiClient: apiClient,
        sessionTokenProvider: () => token,
        queue: _offlineQueue,
        connectivity: _connectivity,
      );

      await _submitCandidate(candidate, token, apiClient, sync);
      await _queue.markConfirmed(candidate);
      await _cancelNotification(candidate.identity);
      final pairedIdentity = candidate.pairedIdentity;
      if (pairedIdentity != null) {
        await _cancelNotification(pairedIdentity);
      }
    } on Object {
      if (identity != null) {
        await _queue.resetProcessing(identity);
        try {
          await _showFailure(identity);
        } on Object {
          debugPrint('Pesan kegagalan notifikasi tidak dapat ditampilkan.');
        }
      }
      debugPrint('Aksi notifikasi pencatatan gagal diproses.');
    } finally {
      sync?.dispose();
    }
  }

  Future<void> _submitCandidate(
    BankNotificationCandidate candidate,
    String token,
    ApiClient apiClient,
    OfflineSyncService sync,
  ) async {
    if (candidate.isTransfer) {
      final destinationWalletId = candidate.transferToWalletId;
      final transferAmount = candidate.transferAmount;
      if (candidate.walletId == null ||
          destinationWalletId == null ||
          transferAmount == null) {
        throw StateError('Data transfer belum lengkap.');
      }
      final transferResult = await sync.submitTransfer({
        'client_uuid': candidate.clientUuid,
        'from_wallet_id': candidate.walletId,
        'to_wallet_id': destinationWalletId,
        'amount': transferAmount,
        'transaction_date': candidate.transactionDate.toIso8601String(),
        'note': null,
      });
      if (transferResult.status == OfflineSubmissionStatus.rejected) {
        throw StateError(transferResult.reason ?? 'Transfer ditolak.');
      }
      if (candidate.adminFeeAmount > 0) {
        final categoryId = await _categoryId(
          candidate,
          'pengeluaran',
          token,
          apiClient,
          _storage,
        );
        final feeResult = await sync.submitTransaction({
          'client_uuid': notificationFeeUuid(candidate),
          'wallet_id': candidate.walletId,
          'category_id': categoryId,
          'type': 'pengeluaran',
          'amount': candidate.adminFeeAmount,
          'transaction_date': candidate.transactionDate.toIso8601String(),
          'note': 'Biaya administrasi transfer',
        });
        if (feeResult.status == OfflineSubmissionStatus.rejected) {
          throw StateError(feeResult.reason ?? 'Biaya admin ditolak.');
        }
      }
      return;
    }

    final walletId = candidate.walletId;
    if (walletId == null) {
      throw StateError('Dompet transaksi tidak tersedia.');
    }
    final categoryId = await _categoryId(
      candidate,
      candidate.transactionType,
      token,
      apiClient,
      _storage,
    );
    final result = await sync.submitTransaction({
      'client_uuid': candidate.clientUuid,
      'wallet_id': walletId,
      'category_id': categoryId,
      'type': candidate.transactionType,
      'amount': candidate.amount,
      'transaction_date': candidate.transactionDate.toIso8601String(),
      'note': candidate.merchant,
    });
    if (result.status == OfflineSubmissionStatus.rejected) {
      throw StateError(result.reason ?? 'Transaksi ditolak.');
    }
  }
}

String _apiBaseUrl(Map<String, dynamic> payload) {
  final value = payload['api_base_url'];
  if (value == null) {
    return ApiConfig.baseUrl;
  }
  if (value is! String) {
    throw const FormatException('Alamat API notifikasi tidak valid.');
  }
  final uri = Uri.tryParse(value);
  if (uri == null ||
      !uri.hasAuthority ||
      (uri.scheme != 'http' && uri.scheme != 'https')) {
    throw const FormatException('Alamat API notifikasi tidak valid.');
  }
  return value;
}

Future<int> _categoryId(
  BankNotificationCandidate candidate,
  String type,
  String token,
  ApiClient apiClient,
  NotificationStorage storage,
) async {
  final cached = type == candidate.transactionType
      ? candidate.categoryId
      : await storage.readA11CategoryId(type);
  if (cached != null) {
    return cached;
  }

  final response = await apiClient.categories(token, type);
  final data = response['data'] as Map<String, dynamic>;
  final categories = data['categories'] as List<dynamic>;
  final matching = categories
      .whereType<Map<String, dynamic>>()
      .where((category) => category['type'] == type)
      .toList();
  Map<String, dynamic>? category;
  for (final item in matching) {
    if ((item['name'] as String?)?.toLowerCase() ==
        candidate.suggestedCategoryName.toLowerCase()) {
      category = item;
      break;
    }
  }
  if (category == null) {
    for (final item in matching) {
      if (item['is_default'] == true) {
        category = item;
        break;
      }
    }
  }
  category ??= matching.isEmpty ? null : matching.first;
  final id = category?['id'];
  if (id is! int) {
    throw StateError('Kategori transaksi tidak tersedia.');
  }
  final ids = await storage.readA11CategoryIds();
  ids[type] = id;
  await storage.writeA11CategoryIds(ids);
  return id;
}

Future<void> _showActionFailure(
  FlutterLocalNotificationsPlugin plugin,
  String identity,
) async {
  try {
    await plugin.show(
      id: notificationIdForIdentity(identity),
      title: 'SakuKu belum dapat mencatat transaksi',
      body: NotificationCopy.retryFromQueue,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'sakuku_recording_confirmations',
          NotificationCopy.confirmationChannel,
          channelDescription: NotificationCopy.confirmationChannelDescription,
          importance: Importance.high,
          priority: Priority.high,
          actions: [
            AndroidNotificationAction(
              'edit',
              'Buka SakuKu',
              showsUserInterface: true,
            ),
          ],
        ),
      ),
      payload: jsonEncode({
        'type': 'recording_confirmation',
        'identity': identity,
        'api_base_url': ApiConfig.baseUrl,
      }),
    );
  } on Object {
    debugPrint('Notifikasi kegagalan pencatatan tidak dapat ditampilkan.');
  }
}

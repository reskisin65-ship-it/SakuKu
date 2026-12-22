import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/session_storage.dart';
import '../../transactions/data/connectivity_monitor.dart';
import '../../transactions/data/offline_sync_service.dart';
import '../../transactions/data/offline_transaction_queue.dart';
import 'bank_notification_models.dart';
import 'notification_confirmation_queue.dart';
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
  unawaited(_handleBackgroundAction(payload, action!));
}

Future<void> _handleBackgroundAction(String payload, String action) async {
  NotificationConfirmationQueue? queue;
  OfflineTransactionQueue? offlineQueue;
  OfflineSyncService? sync;
  String? identity;
  try {
    ui.DartPluginRegistrant.ensureInitialized();
    final data = jsonDecode(payload);
    if (data is! Map<String, dynamic> ||
        data['type'] != 'a11_confirmation' ||
        data['identity'] is! String) {
      return;
    }

    identity = data['identity'] as String;
    queue = NotificationConfirmationQueue();
    final candidate = await queue.getPendingByIdentity(identity);
    if (candidate == null) {
      return;
    }
    final plugin = FlutterLocalNotificationsPlugin();

    if (action == 'no') {
      if (!await queue.markIgnored(candidate)) {
        return;
      }
      await plugin.cancel(id: candidate.notificationId);
      final pairedIdentity = candidate.pairedIdentity;
      if (pairedIdentity != null) {
        await plugin.cancel(id: notificationIdForIdentity(pairedIdentity));
      }
      return;
    }

    if (!await queue.markProcessing(identity)) {
      return;
    }
    final token = await SessionStorage().readToken();
    if (token == null || token.isEmpty) {
      throw StateError('Sesi pengguna tidak tersedia.');
    }
    final apiClient = ApiClient();
    offlineQueue = OfflineTransactionQueue();
    sync = OfflineSyncService(
      apiClient: apiClient,
      sessionTokenProvider: () => token,
      queue: offlineQueue,
      connectivity: ConnectivityPlusMonitor(Connectivity()),
    );
    final storage = NotificationStorage();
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
          storage,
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
    } else {
      final type = candidate.transactionType;
      final categoryId = await _categoryId(
        candidate,
        type,
        token,
        apiClient,
        storage,
      );
      if (candidate.walletId == null) {
        throw StateError('Dompet transaksi tidak tersedia.');
      }
      final result = await sync.submitTransaction({
        'client_uuid': candidate.clientUuid,
        'wallet_id': candidate.walletId,
        'category_id': categoryId,
        'type': type,
        'amount': candidate.amount,
        'transaction_date': candidate.transactionDate.toIso8601String(),
        'note': candidate.merchant,
      });
      if (result.status == OfflineSubmissionStatus.rejected) {
        throw StateError(result.reason ?? 'Transaksi ditolak.');
      }
    }
    await queue.markConfirmed(candidate);
    await plugin.cancel(id: candidate.notificationId);
    final pairedIdentity = candidate.pairedIdentity;
    if (pairedIdentity != null) {
      await plugin.cancel(id: notificationIdForIdentity(pairedIdentity));
    }
  } on Object {
    if (identity != null) {
      await queue?.resetProcessing(identity);
    }
    debugPrint('Aksi notifikasi A11 gagal diproses.');
    await _showActionFailure(payload);
  } finally {
    sync?.dispose();
    await offlineQueue?.close();
    await queue?.close();
  }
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

Future<void> _showActionFailure(String payload) async {
  try {
    final data = jsonDecode(payload);
    if (data is! Map<String, dynamic> || data['identity'] is! String) {
      return;
    }
    final identity = data['identity'] as String;
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.show(
      id: notificationIdForIdentity(identity),
      title: 'SakuKu belum dapat mencatat transaksi',
      body: 'Buka antrean A11 untuk mencoba lagi.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'sakuku_a11_confirmations',
          'Konfirmasi transaksi A11',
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
      payload: payload,
    );
  } on Object {
    debugPrint('Notifikasi kegagalan A11 tidak dapat ditampilkan.');
  }
}

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../core/network/api_client.dart';
import '../../transactions/data/offline_sync_service.dart';
import 'bank_notification_models.dart';
import 'notification_confirmation_queue.dart';
import 'notification_listener_bridge.dart';
import 'notification_parser.dart';
import 'notification_storage.dart';

class NotificationListenerController extends ChangeNotifier {
  NotificationListenerController({
    required this._storage,
    required this._bridge,
    required this._queue,
    required this._offlineSync,
  });

  final NotificationStorage _storage;
  final NotificationListenerBridge _bridge;
  final NotificationConfirmationQueue _queue;
  final OfflineSyncService _offlineSync;

  bool _initialized = false;
  bool _permissionGranted = false;
  Map<String, int> _sourceWalletIds = {};
  List<BankNotificationCandidate> _pending = [];
  String? _error;

  bool get initialized => _initialized;
  bool get permissionGranted => _permissionGranted;
  String? get error => _error;
  List<BankNotificationCandidate> get pending => List.unmodifiable(_pending);

  int? sourceWalletId(String sourceId) => _sourceWalletIds[sourceId];

  Future<void> initialize() async {
    _sourceWalletIds = await _storage.readNotificationListenerSources();
    _pending = await _queue.getPending();
    await _bridge.initialize(_handleEvent);
    await _setEnabledPackages();
    await refreshPermission();
    _initialized = true;
    notifyListeners();
  }

  Future<void> refreshPermission() async {
    try {
      _permissionGranted = await _bridge.isPermissionGranted();
      _error = null;
    } on PlatformException catch (error) {
      _error = error.message ?? 'Tidak dapat membaca izin Akses Notifikasi.';
    }
    notifyListeners();
  }

  Future<void> openSettings() async {
    try {
      await _bridge.openSettings();
      _error = null;
    } on PlatformException catch (error) {
      _error = error.message ?? 'Pengaturan Akses Notifikasi gagal dibuka.';
    }
    notifyListeners();
  }

  Future<void> setSourceWallet(String sourceId, int? walletId) async {
    if (walletId == null) {
      _sourceWalletIds.remove(sourceId);
    } else {
      _sourceWalletIds[sourceId] = walletId;
    }
    await _storage.writeNotificationListenerSources(_sourceWalletIds);
    await _setEnabledPackages();
    notifyListeners();
  }

  Future<OfflineSubmissionResult> confirm(
    BankNotificationCandidate candidate, {
    required int walletId,
    required int categoryId,
    double? amount,
    String? merchant,
    DateTime? transactionDate,
  }) async {
    final submittedAmount = amount ?? candidate.amount;
    if (submittedAmount <= 0) {
      throw ArgumentError('Nominal harus lebih besar dari nol.');
    }
    final payload = {
      'client_uuid': candidate.clientUuid,
      'wallet_id': walletId,
      'category_id': categoryId,
      'type': 'pengeluaran',
      'amount': submittedAmount,
      'transaction_date': (transactionDate ?? candidate.transactionDate)
          .toIso8601String(),
      'note': merchant ?? candidate.merchant,
    };
    try {
      final result = await _offlineSync.submitTransaction(payload);
      if (result.status == OfflineSubmissionStatus.synced ||
          result.status == OfflineSubmissionStatus.queued) {
        await _queue.remove(candidate.identity);
        _pending.removeWhere((item) => item.identity == candidate.identity);
        _error = null;
      } else {
        _error = result.reason ?? 'Transaksi ditolak.';
      }
      notifyListeners();
      return result;
    } on ApiException catch (error) {
      _error = error.message;
      notifyListeners();
      rethrow;
    } on StateError catch (error) {
      _error = error.message;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> ignore(BankNotificationCandidate candidate) async {
    await _queue.markIgnored(candidate);
    _pending.removeWhere((item) => item.identity == candidate.identity);
    notifyListeners();
  }

  Future<void> _setEnabledPackages() async {
    final enabled = <String>[
      for (final source in bankNotificationSources)
        if (_sourceWalletIds.containsKey(source.id)) ...source.packages,
    ];
    try {
      await _bridge.setEnabledPackages(enabled);
      _error = null;
    } on PlatformException catch (error) {
      _error = error.message ?? 'Konfigurasi aplikasi sumber gagal.';
    }
  }

  Future<void> _handleEvent(Map<String, dynamic> map) async {
    final event = NotificationEvent.fromMap(map);
    final source = bankNotificationSourceForPackage(event.packageName);
    if (source == null) {
      return;
    }
    final walletId = _sourceWalletIds[source.id];
    if (walletId == null) {
      return;
    }
    final candidate = NotificationParser.parse(
      source,
      event,
    )?.copyWith(walletId: walletId);
    if (candidate == null) {
      return;
    }
    final inserted = await _queue.enqueuePending(candidate);
    if (inserted) {
      _pending.add(candidate);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    unawaited(_bridge.dispose());
    super.dispose();
  }
}

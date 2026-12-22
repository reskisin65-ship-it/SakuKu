import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../core/network/api_client.dart';
import '../../transactions/data/offline_sync_service.dart';
import 'bank_notification_models.dart';
import 'notification_confirmation_queue.dart';
import 'notification_copy.dart';
import 'notification_listener_bridge.dart';
import 'notification_parser.dart';
import 'notification_storage.dart';
import 'notification_transfer_matcher.dart';

typedef A11TimerFactory = Timer Function(
  Duration duration,
  void Function() callback,
);

class NotificationListenerController extends ChangeNotifier {
  NotificationListenerController({
    required this._storage,
    required this._bridge,
    required this._queue,
    required this._offlineSync,
    required this._showConfirmation,
    required this._showAutomaticInfo,
    required this._cancelConfirmation,
    DateTime Function()? clock,
    A11TimerFactory? timerFactory,
  }) : _clock = clock ?? DateTime.now,
       _timerFactory = timerFactory ?? Timer.new;

  final NotificationStorage _storage;
  final NotificationListenerBridge _bridge;
  final NotificationConfirmationQueue _queue;
  final OfflineSyncService _offlineSync;
  final Future<bool> Function(BankNotificationCandidate) _showConfirmation;
  final Future<void> Function(
    BankNotificationCandidate,
    OfflineSubmissionResult,
  )
  _showAutomaticInfo;
  final Future<void> Function(String identity) _cancelConfirmation;
  final DateTime Function() _clock;
  final A11TimerFactory _timerFactory;

  bool _initialized = false;
  bool _permissionGranted = false;
  Map<String, int> _sourceWalletIds = {};
  Map<String, NotificationSourceKind> _customSourceKinds = {};
  final Map<String, String> _presetErrors = {};
  bool _autoRecordEnabled = false;
  bool _recordingNotificationsEnabled = true;
  List<BankNotificationCandidate> _pending = [];
  List<InstalledNotificationApp> _installedApps = [];
  bool _loadingInstalledApps = false;
  String? _error;
  final Map<String, Timer> _timers = {};

  bool get initialized => _initialized;
  bool get permissionGranted => _permissionGranted;
  String? get error => _error;
  List<BankNotificationCandidate> get pending => List.unmodifiable(_pending);
  Map<String, int> get sourceWalletIds => Map.unmodifiable(_sourceWalletIds);
  List<InstalledNotificationApp> get installedApps =>
      List.unmodifiable(_installedApps);
  bool get loadingInstalledApps => _loadingInstalledApps;
  bool get autoRecordEnabled => _autoRecordEnabled;
  bool get recordingNotificationsEnabled => _recordingNotificationsEnabled;

  int? sourceWalletId(String sourceId) => _sourceWalletIds[sourceId];
  bool presetEnabled(String sourceId) => _sourceWalletIds.containsKey(sourceId);
  String? presetError(String sourceId) => _presetErrors[sourceId];
  NotificationSourceKind sourceKindForPackage(String packageName) =>
      _customSourceKinds[packageName] ?? NotificationSourceKind.custom;

  List<String> get customSourcePackages => [
    for (final sourceId in _sourceWalletIds.keys)
      if (notificationSourcePresetForId(sourceId) == null) sourceId,
  ];

  InstalledNotificationApp? installedAppForPackage(String packageName) {
    for (final app in _installedApps) {
      if (app.packageName == packageName) {
        return app;
      }
    }
    return null;
  }

  Future<void> loadInstalledApps({List<String>? packageNames}) async {
    _loadingInstalledApps = true;
    _error = null;
    notifyListeners();
    try {
      _installedApps = await _bridge.getInstalledApps(
        packageNames: packageNames,
      );
    } on PlatformException catch (error) {
      _error = error.message ?? 'Tidak dapat memuat daftar aplikasi.';
    } finally {
      _loadingInstalledApps = false;
      notifyListeners();
    }
  }

  Future<void> initialize() async {
    _sourceWalletIds = await _storage.readNotificationListenerSources();
    final previousSourceIds = _sourceWalletIds.length;
    for (final source in notificationSourcePresets) {
      _sourceWalletIds.remove(source.id);
    }
    if (_sourceWalletIds.length != previousSourceIds) {
      await _storage.writeNotificationListenerSources(_sourceWalletIds);
    }
    final storedKinds = await _storage.readNotificationListenerSourceKinds();
    _customSourceKinds = {
      for (final entry in storedKinds.entries)
        for (final kind in NotificationSourceKind.values)
          if (entry.value == kind.name) entry.key: kind,
    };
    _autoRecordEnabled = await _storage.readA11AutoRecordEnabled();
    _recordingNotificationsEnabled = await _storage
        .readRecordingNotificationsEnabled();
    await _queue.restoreProcessing();
    _pending = await _queue.getPending();
    await _bridge.initialize(_handleEvent);
    await _setEnabledPackages();
    await refreshPermission();
    _initialized = true;
    notifyListeners();
    await refreshPending();
  }

  Future<void> refreshPending() async {
    _pending = await _queue.getPending();
    notifyListeners();
    final now = _clock().millisecondsSinceEpoch;
    for (final candidate in _pending) {
      if (candidate.holdUntilMilliseconds != null &&
          !candidate.notificationSent) {
        _scheduleCandidate(candidate);
      } else if (!candidate.notificationSent) {
        unawaited(_processDueCandidate(candidate.identity, now));
      }
    }
  }

  Future<void> cacheCategoryIds({
    required int? expenseCategoryId,
    required int? incomeCategoryId,
  }) async {
    final categoryIds = await _storage.readA11CategoryIds();
    if (expenseCategoryId != null) {
      categoryIds['pengeluaran'] = expenseCategoryId;
    }
    if (incomeCategoryId != null) {
      categoryIds['pendapatan'] = incomeCategoryId;
    }
    await _storage.writeA11CategoryIds(categoryIds);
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

  Future<bool> setSourceWallet(String sourceId, int? walletId) async {
    final previousWalletIds = Map<String, int>.from(_sourceWalletIds);
    final previousKinds = Map<String, NotificationSourceKind>.from(
      _customSourceKinds,
    );
    if (walletId == null) {
      _sourceWalletIds.remove(sourceId);
      if (notificationSourcePresetForId(sourceId) == null) {
        _customSourceKinds.remove(sourceId);
        await _storage.writeNotificationListenerSourceKinds({
          for (final entry in _customSourceKinds.entries)
            entry.key: entry.value.name,
        });
      }
    } else {
      _sourceWalletIds[sourceId] = walletId;
    }
    await _storage.writeNotificationListenerSources(_sourceWalletIds);
    final updated = await _setEnabledPackages();
    if (!updated) {
      _sourceWalletIds = previousWalletIds;
      _customSourceKinds = previousKinds;
      await _storage.writeNotificationListenerSources(_sourceWalletIds);
      await _storage.writeNotificationListenerSourceKinds({
        for (final entry in _customSourceKinds.entries)
          entry.key: entry.value.name,
      });
      await _setEnabledPackages();
      notifyListeners();
      return false;
    }
    _presetErrors.remove(sourceId);
    notifyListeners();
    return true;
  }

  void reportPresetError(String sourceId, String message) {
    _presetErrors[sourceId] = message;
    notifyListeners();
  }

  Future<void> setAutoRecordEnabled(bool enabled) async {
    await _storage.writeA11AutoRecordEnabled(enabled);
    _autoRecordEnabled = enabled;
    notifyListeners();
  }

  Future<void> setRecordingNotificationsEnabled(bool enabled) async {
    await _storage.writeRecordingNotificationsEnabled(enabled);
    _recordingNotificationsEnabled = enabled;
    notifyListeners();
    if (enabled) {
      await deliverReadyNotifications();
    }
  }

  Future<void> deliverReadyNotifications() async {
    final now = _clock().millisecondsSinceEpoch;
    final candidates = await _queue.getNotificationReady(now);
    for (final candidate in candidates) {
      await _processDueCandidate(candidate.identity, now);
    }
  }

  Future<void> setCustomSourceKind(
    String packageName,
    NotificationSourceKind kind,
  ) async {
    _customSourceKinds[packageName] = kind;
    await _storage.writeNotificationListenerSourceKinds({
      for (final entry in _customSourceKinds.entries)
        entry.key: entry.value.name,
    });
    notifyListeners();
  }

  Future<bool> setCustomSource(
    String packageName,
    int walletId,
    NotificationSourceKind kind,
  ) async {
    final previousWalletIds = Map<String, int>.from(_sourceWalletIds);
    final previousKinds = Map<String, NotificationSourceKind>.from(
      _customSourceKinds,
    );
    _sourceWalletIds[packageName] = walletId;
    _customSourceKinds[packageName] = kind;
    await _storage.writeNotificationListenerSources(_sourceWalletIds);
    await _storage.writeNotificationListenerSourceKinds({
      for (final entry in _customSourceKinds.entries)
        entry.key: entry.value.name,
    });
    final updated = await _setEnabledPackages();
    if (!updated) {
      _sourceWalletIds = previousWalletIds;
      _customSourceKinds = previousKinds;
      await _storage.writeNotificationListenerSources(_sourceWalletIds);
      await _storage.writeNotificationListenerSourceKinds({
        for (final entry in _customSourceKinds.entries)
          entry.key: entry.value.name,
      });
      await _setEnabledPackages();
      notifyListeners();
      return false;
    }
    notifyListeners();
    return true;
  }

  Future<OfflineSubmissionResult> confirm(
    BankNotificationCandidate candidate, {
    required int walletId,
    int? categoryId,
    double? amount,
    String? merchant,
    DateTime? transactionDate,
    String? transactionType,
    int? transferToWalletId,
  }) async {
    final type = transactionType ?? candidate.transactionType;
    final submittedAmount = amount ?? candidate.amount;
    if (submittedAmount <= 0) {
      throw ArgumentError('Nominal harus lebih besar dari nol.');
    }
    if (!await _queue.markProcessing(candidate.identity)) {
      throw StateError('Transaksi sudah diproses atau tidak lagi menunggu.');
    }
    _cancelTimer(candidate.identity);
    try {
      final OfflineSubmissionResult result;
      if (type == 'transfer') {
        final destinationWalletId =
            transferToWalletId ?? candidate.transferToWalletId;
        if (destinationWalletId == null || destinationWalletId == walletId) {
          throw StateError('Pilih dompet pasangan yang berbeda.');
        }
        final transferAmount = candidate.isTransfer && amount == null
            ? candidate.transferAmount ?? submittedAmount
            : submittedAmount;
        result = await _offlineSync.submitTransfer({
          'client_uuid': candidate.clientUuid,
          'from_wallet_id': walletId,
          'to_wallet_id': destinationWalletId,
          'amount': transferAmount,
          'transaction_date': (transactionDate ?? candidate.transactionDate)
              .toIso8601String(),
          'note': null,
        });
        if (result.status == OfflineSubmissionStatus.rejected) {
          await _queue.resetProcessing(candidate.identity);
          _error = result.reason ?? 'Transfer ditolak.';
          notifyListeners();
          return result;
        }
        if (candidate.adminFeeAmount > 0) {
          final feeCategoryId =
              categoryId ??
              candidate.categoryId ??
              await _storage.readA11CategoryId('pengeluaran');
          if (feeCategoryId == null) {
            throw StateError('Kategori biaya admin tidak tersedia.');
          }
          final feeResult = await _offlineSync.submitTransaction({
            'client_uuid': notificationFeeUuid(candidate),
            'wallet_id': walletId,
            'category_id': feeCategoryId,
            'type': 'pengeluaran',
            'amount': candidate.adminFeeAmount,
            'transaction_date': (transactionDate ?? candidate.transactionDate)
                .toIso8601String(),
            'note': 'Biaya administrasi transfer',
          });
          if (feeResult.status == OfflineSubmissionStatus.rejected) {
            await _queue.resetProcessing(candidate.identity);
            _error = feeResult.reason ?? 'Biaya admin ditolak.';
            notifyListeners();
            return feeResult;
          }
        }
      } else {
        final resolvedCategoryId =
            categoryId ??
            (type == candidate.transactionType ? candidate.categoryId : null) ??
            await _storage.readA11CategoryId(type);
        if (resolvedCategoryId == null) {
          throw StateError('Kategori transaksi tidak tersedia.');
        }
        result = await _offlineSync.submitTransaction({
          'client_uuid': candidate.clientUuid,
          'wallet_id': walletId,
          'category_id': resolvedCategoryId,
          'type': type,
          'amount': submittedAmount,
          'transaction_date': (transactionDate ?? candidate.transactionDate)
              .toIso8601String(),
          'note': merchant ?? candidate.merchant,
        });
      }
      if (result.status == OfflineSubmissionStatus.synced ||
          result.status == OfflineSubmissionStatus.queued) {
        await _queue.markConfirmed(candidate);
        _pending.removeWhere((item) => item.identity == candidate.identity);
        final pairedIdentity = candidate.pairedIdentity;
        if (pairedIdentity != null) {
          _pending.removeWhere((item) => item.identity == pairedIdentity);
        }
        await _cancelConfirmation(candidate.identity);
        if (pairedIdentity != null) {
          await _cancelConfirmation(pairedIdentity);
        }
        _error = null;
      } else {
        await _queue.resetProcessing(candidate.identity);
        _error = result.reason ?? 'Transaksi ditolak.';
      }
      notifyListeners();
      return result;
    } on ApiException catch (error) {
      await _queue.resetProcessing(candidate.identity);
      _error = error.message;
      notifyListeners();
      rethrow;
    } on StateError catch (error) {
      await _queue.resetProcessing(candidate.identity);
      _error = error.message;
      notifyListeners();
      rethrow;
    } on Object {
      await _queue.resetProcessing(candidate.identity);
      _error = NotificationCopy.recordingFailed;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> ignore(BankNotificationCandidate candidate) async {
    if (!await _queue.markIgnored(candidate)) {
      return;
    }
    _cancelTimer(candidate.identity);
    _pending.removeWhere((item) => item.identity == candidate.identity);
    final pairedIdentity = candidate.pairedIdentity;
    if (pairedIdentity != null) {
      _pending.removeWhere((item) => item.identity == pairedIdentity);
    }
    await _cancelConfirmation(candidate.identity);
    if (pairedIdentity != null) {
      await _cancelConfirmation(pairedIdentity);
    }
    notifyListeners();
  }

  Future<void> handleLocalAction(String identity, String action) async {
    final candidate = await _queue.getPendingByIdentity(identity);
    if (candidate == null) {
      await _cancelConfirmation(identity);
      return;
    }
    if (action == 'no') {
      await ignore(candidate);
      return;
    }
    if (action == 'yes') {
      final walletId = candidate.walletId;
      if (walletId == null) {
        throw StateError('Dompet transaksi tidak tersedia.');
      }
      await confirm(
        candidate,
        walletId: walletId,
        categoryId: candidate.categoryId,
      );
    }
  }

  Future<BankNotificationCandidate?> pendingCandidate(String identity) =>
      _queue.getPendingByIdentity(identity);

  Future<bool> _setEnabledPackages() async {
    final enabled = notificationPackagesForSelections(_sourceWalletIds);
    try {
      await _bridge.setEnabledPackages(enabled);
      _error = null;
      return true;
    } on PlatformException catch (error) {
      _error = error.message ?? 'Konfigurasi aplikasi sumber gagal.';
      return false;
    }
  }

  Future<void> _handleEvent(Map<String, dynamic> map) async {
    final event = NotificationEvent.fromMap(map);
    final preset = notificationSourcePresetForPackage(event.packageName);
    final sourceId = preset?.id ?? event.packageName;
    final walletId = _sourceWalletIds[sourceId];
    if (walletId == null) {
      return;
    }
    final source =
        preset ??
        NotificationSource(
          id: sourceId,
          label: event.sourceLabel ?? event.packageName,
          packages: [event.packageName],
          kind: sourceKindForPackage(event.packageName),
        );
    final parsed = NotificationParser.parse(source, event);
    if (parsed == null) {
      return;
    }
    final potentialPartner = _hasPotentialPartner(sourceId, walletId);
    final waitDuration = potentialPartner
        ? _autoRecordEnabled
              ? const Duration(minutes: 5)
              : const Duration(seconds: 60)
        : Duration.zero;
    final categoryId = await _storage.readA11CategoryId(parsed.transactionType);
    final candidate = parsed.copyWith(
      walletId: walletId,
      categoryId: categoryId,
      autoRecord: _autoRecordEnabled,
      holdUntilMilliseconds: waitDuration == Duration.zero
          ? null
          : _clock().add(waitDuration).millisecondsSinceEpoch,
    );
    final inserted = await _queue.enqueuePending(candidate);
    if (inserted) {
      _pending.add(candidate);
      notifyListeners();
      final pair = await _findPair(candidate);
      if (pair != null) {
        await _completePair(pair);
      } else if (waitDuration > Duration.zero) {
        _scheduleCandidate(candidate);
      } else {
        await _processDueCandidate(
          candidate.identity,
          _clock().millisecondsSinceEpoch,
        );
      }
    }
  }

  bool _hasPotentialPartner(String sourceId, int walletId) {
    final currentPreset = notificationSourcePresetForPackage(sourceId)?.id;
    return _sourceWalletIds.entries.any(
      (entry) =>
          entry.key != currentPreset &&
          entry.key != sourceId &&
          entry.value != walletId,
    );
  }

  Future<NotificationTransferPair?> _findPair(
    BankNotificationCandidate candidate,
  ) async {
    for (final other in await _queue.getUnmatchedPending()) {
      if (other.identity == candidate.identity) {
        continue;
      }
      final pair = NotificationTransferMatcher.match(candidate, other);
      if (pair != null) {
        return pair;
      }
    }
    return null;
  }

  Future<void> _completePair(NotificationTransferPair pair) async {
    final paired = await _queue.pairTransfer(
      pair.transfer,
      pair.incoming.identity,
    );
    if (!paired) {
      await refreshPending();
      return;
    }
    _cancelTimer(pair.outgoing.identity);
    _cancelTimer(pair.incoming.identity);
    await _cancelConfirmation(pair.outgoing.identity);
    await _cancelConfirmation(pair.incoming.identity);
    _pending.removeWhere(
      (item) =>
          item.identity == pair.outgoing.identity ||
          item.identity == pair.incoming.identity,
    );
    _pending.add(pair.transfer);
    notifyListeners();
    if (pair.transfer.autoRecord) {
      await _processAutomatically(pair.transfer);
    } else {
      await _sendConfirmation(pair.transfer);
    }
  }

  void _scheduleCandidate(BankNotificationCandidate candidate) {
    _cancelTimer(candidate.identity);
    final dueAt = candidate.holdUntilMilliseconds!;
    final delay = Duration(
      milliseconds: (dueAt - _clock().millisecondsSinceEpoch)
          .clamp(0, 1 << 62)
          .toInt(),
    );
    _timers[candidate.identity] = _timerFactory(
      delay,
      () => unawaited(_processDueCandidate(candidate.identity, dueAt)),
    );
  }

  Future<void> _processDueCandidate(String identity, int now) async {
    _cancelTimer(identity);
    final candidate = await _queue.getPendingByIdentity(identity);
    if (candidate == null) {
      _pending.removeWhere((item) => item.identity == identity);
      return;
    }
    final holdUntil = candidate.holdUntilMilliseconds;
    if (holdUntil != null && holdUntil > now) {
      _scheduleCandidate(candidate);
      return;
    }
    if (candidate.autoRecord) {
      await _processAutomatically(candidate);
    } else {
      await _sendConfirmation(candidate);
    }
  }

  Future<void> _processAutomatically(
    BankNotificationCandidate candidate,
  ) async {
    try {
      final result = await confirm(
        candidate,
        walletId: candidate.walletId ?? 0,
        categoryId: candidate.categoryId,
      );
      if (_recordingNotificationsEnabled &&
          (result.status == OfflineSubmissionStatus.synced ||
              result.status == OfflineSubmissionStatus.queued)) {
        try {
          await _showAutomaticInfo(candidate, result);
        } on Object {
          _error = 'Transaksi tersimpan, tetapi notifikasi informasinya gagal ditampilkan.';
          notifyListeners();
        }
      }
    } on ApiException catch (error) {
      _error = error.message;
      notifyListeners();
    } on StateError catch (error) {
      _error = error.message;
      notifyListeners();
    } on Object {
      _error = NotificationCopy.automaticRecordingFailed;
      notifyListeners();
    }
  }

  Future<void> _sendConfirmation(BankNotificationCandidate candidate) async {
    if (!_recordingNotificationsEnabled) {
      return;
    }
    try {
      final sent = await _showConfirmation(candidate);
      if (!sent) {
        return;
      }
      await _queue.markNotificationSent(candidate.identity);
      final index = _pending.indexWhere(
        (item) => item.identity == candidate.identity,
      );
      if (index >= 0) {
        _pending[index] = candidate.copyWith(notificationSent: true);
      }
      notifyListeners();
    } on Object {
      _error = NotificationCopy.confirmationFailed;
      notifyListeners();
    }
  }

  void _cancelTimer(String identity) {
    _timers.remove(identity)?.cancel();
  }

  @override
  void dispose() {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    unawaited(_bridge.dispose());
    super.dispose();
  }
}

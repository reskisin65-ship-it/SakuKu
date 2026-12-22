import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/core/network/api_client.dart';
import 'package:sakuku/features/notifications/data/bank_notification_models.dart';
import 'package:sakuku/features/notifications/data/notification_confirmation_queue.dart';
import 'package:sakuku/features/notifications/data/notification_copy.dart';
import 'package:sakuku/features/notifications/data/notification_listener_bridge.dart';
import 'package:sakuku/features/notifications/data/notification_listener_controller.dart';
import 'package:sakuku/features/notifications/data/notification_storage.dart';
import 'package:sakuku/features/transactions/data/connectivity_monitor.dart';
import 'package:sakuku/features/transactions/data/offline_sync_service.dart';
import 'package:sakuku/features/transactions/data/offline_transaction_queue.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late NotificationConfirmationQueue confirmationQueue;
  late Database confirmationDatabase;
  late OfflineTransactionQueue offlineQueue;
  late OfflineSyncService offlineSync;
  late _MemoryNotificationStorage storage;
  late _FakeNotificationBridge bridge;
  late NotificationListenerController controller;
  late DateTime clock;
  late List<BankNotificationCandidate> shown;
  late List<OfflineSubmissionResult> automaticInfo;
  late List<String> cancelled;
  late List<_FakeTimer> timers;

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
      opener: (_) => databaseFactoryFfi.openDatabase(inMemoryDatabasePath),
    );
    offlineSync = OfflineSyncService(
      apiClient: ApiClient(),
      sessionTokenProvider: () => null,
      queue: offlineQueue,
      connectivity: _OfflineConnectivity(),
    );
    storage = _MemoryNotificationStorage();
    bridge = _FakeNotificationBridge();
    clock = DateTime(2026, 12, 22, 10);
    shown = [];
    automaticInfo = [];
    cancelled = [];
    timers = [];
    controller = NotificationListenerController(
      storage: storage,
      bridge: bridge,
      queue: confirmationQueue,
      offlineSync: offlineSync,
      showConfirmation: (candidate) async {
        shown.add(candidate);
        return true;
      },
      showAutomaticInfo: (candidate, result) async {
        automaticInfo.add(result);
      },
      cancelConfirmation: (identity) async => cancelled.add(identity),
      clock: () => clock,
      timerFactory: (duration, callback) {
        final timer = _FakeTimer(callback);
        timers.add(timer);
        return timer;
      },
    );
    await controller.initialize();
  });

  tearDown(() async {
    controller.dispose();
    offlineSync.dispose();
    await confirmationQueue.close();
    await offlineQueue.close();
  });

  test('holds the first side, then confirms one paired transfer', () async {
    await _enableBankAndWallet(controller);
    bridge.emit(_outgoingEvent(clock));
    await _waitUntil(() async => timers.isNotEmpty);

    expect(shown, isEmpty);
    expect(controller.pending, hasLength(1));
    expect(timers, hasLength(1));

    bridge.emit(_incomingEvent(clock.add(const Duration(seconds: 20))));
    await _waitUntil(() async {
      if (shown.isEmpty) {
        return false;
      }
      return (await confirmationQueue.getByIdentity(shown.single.identity))
              ?.notificationSent ==
          true;
    });

    expect(shown, hasLength(1));
    expect(shown.single.isTransfer, isTrue);
    expect(shown.single.transferToWalletId, 2);
    expect(controller.pending, hasLength(1));
    expect(controller.pending.single.isTransfer, isTrue);
    expect(cancelled, hasLength(2));
  });

  test('fake timer sends a single-side confirmation at its deadline', () async {
    await _enableBankAndWallet(controller);
    bridge.emit(_outgoingEvent(clock));
    await _waitUntil(() async => timers.isNotEmpty);

    clock = clock.add(const Duration(seconds: 60));
    timers.single.fire();
    await _waitUntil(() async {
      if (shown.isEmpty) {
        return false;
      }
      return (await confirmationQueue.getByIdentity(shown.single.identity))
              ?.notificationSent ==
          true;
    });

    expect(shown, hasLength(1));
    expect(shown.single.isTransfer, isFalse);
    expect(
      (await confirmationQueue.getByIdentity(shown.single.identity))
          ?.notificationSent,
      isTrue,
    );
  });

  test('late pairing replaces the already-shown notification', () async {
    await _enableBankAndWallet(controller);
    bridge.emit(_outgoingEvent(clock));
    await _waitUntil(() async => timers.isNotEmpty);
    clock = clock.add(const Duration(seconds: 60));
    timers.single.fire();
    await _waitUntil(() async {
      if (shown.isEmpty) {
        return false;
      }
      return (await confirmationQueue.getByIdentity(shown.single.identity))
              ?.notificationSent ==
          true;
    });
    final firstIdentity = shown.single.identity;

    bridge.emit(_incomingEvent(clock.add(const Duration(seconds: 20))));
    await _waitUntil(() async {
      if (shown.length < 2) {
        return false;
      }
      return (await confirmationQueue.getByIdentity(shown.last.identity))
              ?.notificationSent ==
          true;
    });

    expect(shown, hasLength(2));
    expect(shown.last.isTransfer, isTrue);
    expect(cancelled, contains(firstIdentity));
    expect(controller.pending, hasLength(1));
    expect(controller.pending.single.isTransfer, isTrue);
  });

  test(
    'automatic mode records a paired transfer without confirmation',
    () async {
      await _enableBankAndWallet(controller);
      await controller.setAutoRecordEnabled(true);
      bridge.emit(_outgoingEvent(clock));
      await _waitUntil(() async => timers.isNotEmpty);
      bridge.emit(_incomingEvent(clock.add(const Duration(seconds: 20))));
      await _waitUntil(
        () async =>
            await offlineQueue.count() == 1 && controller.pending.isEmpty,
      );

      final queuedTransfers = await offlineQueue.getAll();
      expect(shown, isEmpty);
      expect(queuedTransfers, hasLength(1));
      expect(queuedTransfers.single.payload['operation'], 'wallet_transfer');
      expect(queuedTransfers.single.payload['from_wallet_id'], 1);
      expect(queuedTransfers.single.payload['to_wallet_id'], 2);
    },
  );

  test('automatic pairing records transfer and reasonable admin fee', () async {
    await _enableBankAndWallet(controller);
    await controller.setAutoRecordEnabled(true);
    bridge.emit(_outgoingEvent(clock, amount: 21000));
    await _waitUntil(() async => timers.isNotEmpty);
    bridge.emit(
      _incomingEvent(clock.add(const Duration(seconds: 20)), amount: 20000),
    );
    await _waitUntil(
      () async => await offlineQueue.count() == 2 && controller.pending.isEmpty,
    );

    final queued = await offlineQueue.getAll();
    final transfer = queued.singleWhere(
      (item) => item.payload['operation'] == 'wallet_transfer',
    );
    final fee = queued.singleWhere(
      (item) => item.payload['operation'] != 'wallet_transfer',
    );
    expect(transfer.payload['amount'], 20000);
    expect(fee.payload['type'], 'pengeluaran');
    expect(fee.payload['amount'], 1000);
    expect(fee.payload['wallet_id'], 1);
  });

  test('automatic mode off sends a single-side confirmation', () async {
    await controller.setSourceWallet('seabank', 1);
    bridge.emit(_outgoingEvent(clock));
    await _waitUntil(() async {
      if (shown.isEmpty) {
        return false;
      }
      return (await confirmationQueue.getByIdentity(shown.single.identity))
              ?.notificationSent ==
          true;
    });

    expect(shown, hasLength(1));
    expect(shown.single.autoRecord, isFalse);
  });

  test(
    'both notification choices off leaves transaction in app queue',
    () async {
      await _enableBankAndWallet(controller);
      await controller.setRecordingNotificationsEnabled(false);
      bridge.emit(_outgoingEvent(clock));
      await _waitUntil(() => Future.value(controller.pending.isNotEmpty));

      expect(shown, isEmpty);
      expect(automaticInfo, isEmpty);
      expect(await offlineQueue.count(), 0);
      expect(controller.pending, hasLength(1));
      expect(storage.recordingNotifications, isFalse);
    },
  );

  test(
    'automatic recording with notifications shows info only when enabled',
    () async {
      await _enableBankAndWallet(controller);
      await controller.setAutoRecordEnabled(true);
      bridge.emit(_outgoingEvent(clock));
      await _waitUntil(() async => timers.isNotEmpty);
      clock = clock.add(const Duration(minutes: 5));
      timers.single.fire();
      await _waitUntil(
        () async => automaticInfo.isNotEmpty && controller.pending.isEmpty,
      );

      expect(shown, isEmpty);
      expect(automaticInfo, hasLength(1));
      expect(automaticInfo.single.status, OfflineSubmissionStatus.queued);
    },
  );

  test('automatic recording without notifications is silent', () async {
    await _enableBankAndWallet(controller);
    await controller.setAutoRecordEnabled(true);
    await controller.setRecordingNotificationsEnabled(false);
    bridge.emit(_outgoingEvent(clock));
    await _waitUntil(() async => timers.isNotEmpty);
    clock = clock.add(const Duration(minutes: 5));
    timers.single.fire();
    await _waitUntil(
      () async => await offlineQueue.count() == 1 && controller.pending.isEmpty,
    );

    expect(shown, isEmpty);
    expect(automaticInfo, isEmpty);
    expect(controller.pending, isEmpty);
  });

  test(
    'notification copy shown to users does not expose internal feature code',
    () {
      expect(
        [
          NotificationCopy.notificationsSetting,
          NotificationCopy.autoRecordSetting,
          NotificationCopy.confirmationBody(
            _candidate(identityTime: DateTime(2026), sourceId: 'sample'),
          ),
          NotificationCopy.retryFromQueue,
          NotificationCopy.recordingFailed,
          NotificationCopy.automaticRecordingFailed,
        ].join(' '),
        isNot(contains('A11')),
      );
    },
  );

  test('local Yes queues a transaction and No ignores its identity', () async {
    final yesCandidate = _candidate(identityTime: clock, sourceId: 'yes');
    final noCandidate = _candidate(
      identityTime: clock.add(const Duration(seconds: 1)),
      sourceId: 'no',
    );
    await confirmationQueue.enqueuePending(yesCandidate);
    await confirmationQueue.enqueuePending(noCandidate);

    await controller.handleLocalAction(yesCandidate.identity, 'yes');
    await controller.handleLocalAction(noCandidate.identity, 'no');

    expect(await offlineQueue.count(), 1);
    expect(
      (await confirmationQueue.getByIdentity(yesCandidate.identity)),
      isNotNull,
    );
    final noRow = await confirmationQueue.getByIdentity(noCandidate.identity);
    expect(noRow, isNotNull);
    expect(await confirmationQueue.getPending(), isEmpty);
    final statuses = await confirmationDatabase.query(
      'notification_confirmation_queue',
      columns: ['status'],
    );
    expect(
      statuses.map((row) => row['status']),
      containsAll(['confirmed', 'ignored']),
    );
  });
}

Future<void> _waitUntil(Future<bool> Function() condition) async {
  for (var attempt = 0; attempt < 50; attempt++) {
    if (await condition()) {
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

Future<void> _enableBankAndWallet(
  NotificationListenerController controller,
) async {
  await controller.setSourceWallet('seabank', 1);
  await controller.setSourceWallet('dana', 2);
}

NotificationEvent _outgoingEvent(DateTime time, {double amount = 20000}) {
  return NotificationEvent(
    packageName: 'id.co.bankbkemobile.digitalbank',
    postTime: time.millisecondsSinceEpoch,
    title: 'Transfer simulasi fiktif',
    text: 'Transfer simulasi fiktif Rp${amount.toStringAsFixed(0)} berhasil.',
    subText: null,
    bigText: null,
  );
}

NotificationEvent _incomingEvent(DateTime time, {double amount = 20000}) {
  return NotificationEvent(
    packageName: 'id.dana',
    postTime: time.millisecondsSinceEpoch,
    title: 'Dana masuk simulasi',
    text: 'Dana masuk simulasi fiktif Rp${amount.toStringAsFixed(0)}.',
    subText: null,
    bigText: null,
  );
}

BankNotificationCandidate _candidate({
  required DateTime identityTime,
  required String sourceId,
}) {
  return BankNotificationCandidate(
    sourceId: sourceId,
    sourceLabel: 'Aplikasi Fiktif',
    postTime: identityTime.millisecondsSinceEpoch,
    transactionDate: identityTime,
    amount: 20000,
    merchant: null,
    suggestedCategoryName: 'Lainnya',
    transactionType: 'pengeluaran',
    walletId: 1,
    categoryId: 10,
  );
}

class _MemoryNotificationStorage extends NotificationStorage {
  final Map<String, int> sourceWalletIds = {};
  final Map<String, String> sourceKinds = {};
  final Map<String, int> categoryIds = {'pengeluaran': 10, 'pendapatan': 11};
  bool autoRecord = false;
  bool recordingNotifications = true;

  @override
  Future<Map<String, int>> readNotificationListenerSources() async =>
      Map.of(sourceWalletIds);

  @override
  Future<void> writeNotificationListenerSources(
    Map<String, int> sources,
  ) async {
    sourceWalletIds
      ..clear()
      ..addAll(sources);
  }

  @override
  Future<Map<String, String>> readNotificationListenerSourceKinds() async =>
      Map.of(sourceKinds);

  @override
  Future<void> writeNotificationListenerSourceKinds(
    Map<String, String> kinds,
  ) async {
    sourceKinds
      ..clear()
      ..addAll(kinds);
  }

  @override
  Future<bool> readA11AutoRecordEnabled() async => autoRecord;

  @override
  Future<void> writeA11AutoRecordEnabled(bool enabled) async {
    autoRecord = enabled;
  }

  @override
  Future<bool> readRecordingNotificationsEnabled() async =>
      recordingNotifications;

  @override
  Future<void> writeRecordingNotificationsEnabled(bool enabled) async {
    recordingNotifications = enabled;
  }

  @override
  Future<Map<String, int>> readA11CategoryIds() async => Map.of(categoryIds);

  @override
  Future<void> writeA11CategoryIds(Map<String, int> ids) async {
    categoryIds
      ..clear()
      ..addAll(ids);
  }

  @override
  Future<int?> readA11CategoryId(String transactionType) async =>
      categoryIds[transactionType];
}

class _FakeNotificationBridge extends NotificationListenerBridge {
  void Function(Map<String, dynamic>)? _onEvent;

  @override
  Future<void> initialize(void Function(Map<String, dynamic>) onEvent) async {
    _onEvent = onEvent;
  }

  @override
  Future<bool> isPermissionGranted() async => true;

  @override
  Future<void> setEnabledPackages(List<String> packages) async {}

  void emit(NotificationEvent event) {
    _onEvent?.call({
      'packageName': event.packageName,
      'postTime': event.postTime,
      'title': event.title,
      'text': event.text,
      'subText': event.subText,
      'bigText': event.bigText,
      'sourceLabel': event.sourceLabel,
    });
  }
}

class _OfflineConnectivity implements ConnectivityMonitor {
  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => [
    ConnectivityResult.none,
  ];

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      const Stream.empty();
}

class _FakeTimer implements Timer {
  _FakeTimer(this._callback);

  final void Function() _callback;
  bool _active = true;

  @override
  void cancel() {
    _active = false;
  }

  @override
  bool get isActive => _active;

  @override
  int get tick => 0;

  void fire() {
    if (!_active) {
      return;
    }
    _active = false;
    _callback();
  }
}

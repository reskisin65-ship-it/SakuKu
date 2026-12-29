import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sakuku/core/network/api_client.dart';
import 'package:sakuku/features/budget/data/budget_controller.dart';
import 'package:sakuku/features/budget/data/budget_repository.dart';
import 'package:sakuku/features/shortcuts/data/quick_shortcut_widget_service.dart';
import 'package:sakuku/features/transactions/data/connectivity_monitor.dart';
import 'package:sakuku/features/transactions/data/offline_sync_service.dart';
import 'package:sakuku/features/transactions/data/offline_transaction_queue.dart';
import 'package:sakuku/features/transactions/data/transaction_models.dart';
import 'package:sakuku/features/transactions/data/transaction_repository.dart';
import 'package:sakuku/features/transactions/presentation/transaction_form_screen.dart';
import 'package:sakuku/features/wallet/data/wallet_models.dart';

class _OfflineRepository extends TransactionRepository {
  _OfflineRepository()
    : super(apiClient: ApiClient(), sessionTokenProvider: () => 'token');

  String? capturedClientUuid;

  @override
  Future<List<TransactionCategoryOption>> getCategories(String type) async => [
    const TransactionCategoryOption(id: 7, name: 'Makan', type: 'pengeluaran'),
  ];

  @override
  Future<TransactionItemModel> create({
    required String type,
    required int walletId,
    required int categoryId,
    required double amount,
    required DateTime transactionDate,
    String? note,
    String? receiptFilePath,
    String? clientUuid,
  }) async {
    capturedClientUuid = clientUuid;
    throw const SocketException('Tidak ada koneksi');
  }
}

class _FakeConnectivity implements ConnectivityMonitor {
  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => [
    ConnectivityResult.none,
  ];

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      const Stream.empty();
}

class _RecordingOfflineSync extends OfflineSyncService {
  _RecordingOfflineSync()
    : super(
        apiClient: ApiClient(),
        sessionTokenProvider: () => 'token',
        queue: OfflineTransactionQueue(),
        connectivity: _FakeConnectivity(),
      );

  Map<String, dynamic>? queuedPayload;

  @override
  Future<OfflineSubmissionResult> submitTransaction(
    Map<String, dynamic> payload,
  ) async {
    queuedPayload = payload;
    return OfflineSubmissionResult(status: OfflineSubmissionStatus.queued);
  }
}

void main() {
  testWidgets('transaksi manual saat offline masuk antrean, tidak gagal', (
    tester,
  ) async {
    final repository = _OfflineRepository();
    final offlineSync = _RecordingOfflineSync();
    final wallet = WalletModel(
      id: 3,
      name: 'Tunai',
      type: 'tunai',
      initialBalance: 0,
      balance: 100000,
      icon: null,
      color: null,
      isArchived: false,
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<OfflineSyncService>.value(value: offlineSync),
          ChangeNotifierProvider(
            create: (_) => BudgetController(
              repository: BudgetRepository(
                apiClient: ApiClient(),
                sessionTokenProvider: () => 'token',
              ),
            ),
          ),
        ],
        child: MaterialApp(
          home: TransactionFormScreen(
            repository: repository,
            wallets: [wallet],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '50000');
    await tester.ensureVisible(find.text('Simpan Transaksi'));
    await tester.tap(find.text('Simpan Transaksi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(offlineSync.queuedPayload, isNotNull);
    expect(offlineSync.queuedPayload!['wallet_id'], 3);
    expect(offlineSync.queuedPayload!['category_id'], 7);
    expect(offlineSync.queuedPayload!['amount'], 50000);
    // client_uuid antrean sama dengan percobaan simpan online: anti dobel.
    expect(
      offlineSync.queuedPayload!['client_uuid'],
      repository.capturedClientUuid,
    );
    expect(find.textContaining('akan tersinkron otomatis'), findsOneWidget);
  });

  test('clearWidgetSummary mengirim saldo nol ke widget', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('sakuku/shortcuts_widget');
    MethodCall? captured;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          captured = call;
          return true;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    await QuickShortcutWidgetService(channel: channel).clearWidgetSummary();

    expect(captured?.method, 'updateWidgetSummary');
    final args = captured!.arguments as Map;
    expect(args['balanceText'], 'Rp0');
    expect(args['summaryText'], contains('Rp0'));
  });
}

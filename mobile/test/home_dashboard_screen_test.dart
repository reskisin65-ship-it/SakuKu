import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sakuku/core/network/api_client.dart';
import 'package:sakuku/core/theme/app_theme.dart';
import 'package:sakuku/features/analytics/data/analytics_repository.dart';
import 'package:sakuku/features/analytics/data/financial_insights_models.dart';
import 'package:sakuku/features/home/data/home_controller.dart';
import 'package:sakuku/features/home/data/home_models.dart';
import 'package:sakuku/features/home/data/home_repository.dart';
import 'package:sakuku/features/home/presentation/home_dashboard_screen.dart';
import 'package:sakuku/features/security/data/app_security_storage.dart';
import 'package:sakuku/features/security/data/balance_visibility_controller.dart';
import 'package:sakuku/features/transactions/data/connectivity_monitor.dart';
import 'package:sakuku/features/transactions/data/offline_sync_service.dart';
import 'package:sakuku/features/transactions/data/offline_transaction_queue.dart';

void main() {
  testWidgets('home shows a retry state when no summary data is available', (
    tester,
  ) async {
    final controller = _IdleHomeController();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<HomeController>.value(value: controller),
          Provider<AnalyticsRepository>.value(
            value: _TestAnalyticsRepository(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const HomeDashboardScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Ringkasan belum tersedia.'), findsOneWidget);
    expect(find.text('Muat ulang'), findsOneWidget);
  });

  testWidgets('home renders summary content when data is available', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(384, 840);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = HomeController(
      repository: _DataHomeRepository(_sampleHomeModel()),
    );
    final insightRequests = <String>[];
    final offlineSync = _TestOfflineSyncService();
    final visibility = BalanceVisibilityController(
      storage: _TestAppSecurityStorage(),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<HomeController>.value(value: controller),
          Provider<AnalyticsRepository>.value(
            value: _TestAnalyticsRepository(insightRequests),
          ),
          ChangeNotifierProvider<OfflineSyncService>.value(value: offlineSync),
          ChangeNotifierProvider<BalanceVisibilityController>.value(
            value: visibility,
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const HomeDashboardScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Halo, Reski'), findsOneWidget);
    expect(find.text('Pemasukan'), findsOneWidget);
    expect(find.text('Pengeluaran'), findsOneWidget);
    expect(find.text('Sisa Bulan Ini'), findsOneWidget);
    expect(find.text('Wawasan Keuangan'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('BCA'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('BCA'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('SeaBank'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('SeaBank'), findsOneWidget);
    expect(insightRequests, hasLength(1));

    await tester.drag(find.byType(ListView).first, const Offset(0, 2000));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bulan berikutnya'));
    await tester.pumpAndSettle();
    final nextPeriod = DateTime(DateTime.now().year, DateTime.now().month + 1);
    expect(insightRequests.last, '${nextPeriod.month}/${nextPeriod.year}');

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    offlineSync.dispose();
    visibility.dispose();
  });
}

class _IdleHomeController extends HomeController {
  _IdleHomeController() : super(repository: _UnusedHomeRepository());

  @override
  Future<void> load(int month, int year) async {}
}

class _UnusedHomeRepository implements HomeRepository {
  @override
  Future<HomeModel> load(int month, int year) {
    throw UnimplementedError();
  }
}

class _DataHomeRepository implements HomeRepository {
  _DataHomeRepository(this._data);

  final HomeModel _data;

  @override
  Future<HomeModel> load(int month, int year) async => _data;
}

class _TestAnalyticsRepository extends AnalyticsRepository {
  _TestAnalyticsRepository([this.requests])
    : super(apiClient: ApiClient(), sessionTokenProvider: () => null);

  final List<String>? requests;

  @override
  Future<FinancialInsightsData> getInsights({
    required int month,
    required int year,
  }) async {
    requests?.add('$month/$year');
    return const FinancialInsightsData(
      month: 12,
      year: 2026,
      hasExpenses: false,
      largestCategory: LargestExpenseCategory(
        available: false,
        reason: 'no_expenses',
        categoryName: null,
        amount: null,
        percentage: null,
      ),
      monthComparison: MonthlyExpenseComparison(
        available: false,
        reason: 'no_expenses',
        currentAmount: null,
        previousAmount: null,
        difference: null,
        percentageChange: null,
        trend: null,
      ),
      dailyAverage: DailyExpenseAverage(
        available: false,
        reason: 'no_expenses',
        amount: null,
        elapsedDays: 0,
      ),
      monthEndForecast: MonthEndExpenseForecast(
        available: false,
        reason: 'no_expenses',
        amount: null,
        daysInMonth: 31,
      ),
      safeDailySpending: SafeDailySpending(
        available: false,
        reason: 'no_budget',
        amount: null,
        remainingBudget: null,
        daysRemaining: null,
      ),
      highestExpenseDay: HighestExpenseDay(
        available: false,
        reason: 'no_expenses',
        date: null,
        amount: null,
      ),
    );
  }
}

class _TestOfflineSyncService extends OfflineSyncService {
  _TestOfflineSyncService()
    : super(
        apiClient: ApiClient(),
        sessionTokenProvider: _noSession,
        queue: OfflineTransactionQueue(),
        connectivity: _TestConnectivityMonitor(),
      );

  static String? _noSession() => null;
}

class _TestConnectivityMonitor implements ConnectivityMonitor {
  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => [
    ConnectivityResult.none,
  ];

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      const Stream<List<ConnectivityResult>>.empty();
}

class _TestAppSecurityStorage implements AppSecurityStorage {
  @override
  Future<void> delete(String key) async {}

  @override
  Future<String?> read(String key) async => null;

  @override
  Future<void> write(String key, String value) async {}
}

HomeModel _sampleHomeModel() {
  final now = DateTime.now();
  return HomeModel(
    user: HomeUser(name: 'Reski', email: 'reski@example.com', role: 'user'),
    period: HomePeriod(month: now.month, year: now.year),
    totalBalance: 1250000,
    wallets: [
      HomeWallet(
        id: 1,
        name: 'BCA',
        type: 'bank',
        balance: 1500000,
        icon: null,
        color: null,
      ),
      HomeWallet(
        id: 2,
        name: 'BNI',
        type: 'bank',
        balance: 2750000,
        icon: null,
        color: null,
      ),
      HomeWallet(
        id: 3,
        name: 'BRI',
        type: 'bank',
        balance: 3000000,
        icon: null,
        color: null,
      ),
      HomeWallet(
        id: 4,
        name: 'DANA',
        type: 'e_wallet',
        balance: 125000,
        icon: null,
        color: null,
      ),
      HomeWallet(
        id: 5,
        name: 'Mandiri',
        type: 'bank',
        balance: 900000,
        icon: null,
        color: null,
      ),
      HomeWallet(
        id: 6,
        name: 'SeaBank',
        type: 'bank',
        balance: 600000,
        icon: null,
        color: null,
      ),
    ],
    summary: HomeSummary(income: 2500000, expense: 750000, net: 1750000),
    expenseCategories: [],
    budgets: [],
    recentTransactions: [],
  );
}

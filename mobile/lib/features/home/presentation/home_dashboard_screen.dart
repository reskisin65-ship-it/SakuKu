import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/finance_widgets.dart';
import '../../../core/config/api_config.dart';
import '../../analytics/data/analytics_repository.dart';
import '../../analytics/data/financial_insights_models.dart';
import '../../analytics/presentation/financial_insights_section.dart';
import '../../budget/data/budget_status.dart';
import '../../budget/presentation/budget_list_screen.dart';
import '../../wallet/data/wallet_format.dart';
import '../../wallet/presentation/wallet_form_screen.dart';
import '../../wallet/presentation/wallet_list_screen.dart';
import '../../wallet/presentation/wallet_transfer_screen.dart';
import '../../wallet/data/wallet_controller.dart';
import '../../transactions/data/transaction_repository.dart';
import '../../transactions/presentation/transaction_form_screen.dart';
import '../../shortcuts/data/quick_shortcut_widget_service.dart';
import '../../transactions/data/offline_sync_service.dart';
import '../../transactions/presentation/pending_transactions_screen.dart';
import '../../security/data/balance_visibility_controller.dart';
import '../../auth/data/auth_controller.dart';
import '../data/home_controller.dart';
import '../data/home_models.dart';
import 'home_components.dart';

class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  late DateTime _period;
  final QuickShortcutWidgetService _widgetService = QuickShortcutWidgetService();
  String? _lastSyncedWidgetPayload;
  FinancialInsightsData? _insights;
  bool _insightsLoading = true;
  String? _insightsError;

  void _initShortcutsAndWidget() {
    _widgetService.refreshDynamicShortcuts();
    _widgetService.attachQuickActionHandler(_handleQuickAction);
    _widgetService.consumeInitialQuickAction().then((action) {
      if (action != null && mounted) {
        _handleQuickAction(action);
      }
    });
  }

  void _handleQuickAction(String action) {
    if (!mounted) return;
    final repo = context.read<TransactionRepository>();
    final wallets = context.read<WalletController>().wallets;
    final type = action == 'pendapatan' ? 'pendapatan' : 'pengeluaran';
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => TransactionFormScreen(
          repository: repo,
          wallets: wallets,
          initialType: type,
        ),
      ),
    );
  }

  void _syncHomeWidget(HomeModel data) {
    final totalBalance = data.wallets.fold(0.0, (sum, w) => sum + w.balance);
    final balanceText = formatRupiah(totalBalance);
    final summaryText =
        'Masuk: ${formatRupiah(data.summary.income)}  •  Keluar: ${formatRupiah(data.summary.expense)}';
    final periodText = '${data.period.month}/${data.period.year}';
    final signature = '$balanceText|$summaryText|$periodText';
    if (_lastSyncedWidgetPayload == signature) return;
    _lastSyncedWidgetPayload = signature;
    _widgetService.updateWidgetSummary(
      balanceText: balanceText,
      summaryText: summaryText,
      periodText: periodText,
    );
  }
  @override
  void initState() {
    super.initState();
    _initShortcutsAndWidget();
    final now = DateTime.now();
    _period = DateTime(now.year, now.month);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HomeController>().load(_period.month, _period.year);
      _loadInsights();
    });
  }

  Future<void> _loadInsights() async {
    if (!mounted) return;
    final month = _period.month;
    final year = _period.year;
    setState(() {
      _insightsLoading = true;
      _insightsError = null;
    });

    try {
      final insights = await context.read<AnalyticsRepository>().getInsights(
        month: month,
        year: year,
      );
      if (!mounted || month != _period.month || year != _period.year) return;
      setState(() {
        _insights = insights;
        _insightsLoading = false;
      });
    } catch (error) {
      if (!mounted || month != _period.month || year != _period.year) return;
      setState(() {
        _insightsError = error.toString();
        _insightsLoading = false;
      });
    }
  }

  Future<void> _refreshData(HomeController controller) async {
    await Future.wait([
      controller.load(_period.month, _period.year),
      _loadInsights(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<HomeController>(
      builder: (context, controller, _) {
        final data = controller.data;
        if (data != null) { _syncHomeWidget(data); }
        return Scaffold(
          appBar: data == null
              ? AppBar(
                  title: const Text('SakuKu'),
                  actions: [
                    IconButton(
                      tooltip: 'Muat ulang',
                      onPressed: controller.loading
                          ? null
                          : () => _refreshData(controller),
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                )
              : null,
          body: RefreshIndicator(
            onRefresh: () => _refreshData(controller),
            child: SafeArea(
              top: data != null,
              bottom: false,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  if (controller.loading && data == null)
                    const Padding(
                      padding: EdgeInsets.only(top: 100),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (controller.error != null && data == null)
                    _ErrorState(
                      message: controller.error!,
                      onRetry: () => _refreshData(controller),
                    )
                  else if (data != null)
                    ..._buildData(context, data, controller),
                  if (!controller.loading &&
                      data == null &&
                      controller.error == null)
                    _EmptyHomeState(onRetry: () => _refreshData(controller)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildData(
    BuildContext context,
    HomeModel data,
    HomeController controller,
  ) {
    final pendingCount = context.watch<OfflineSyncService>().pendingCount;
    final photoUrl = context.watch<AuthController?>()?.user?.photoUrl;
    final visibility = context.watch<BalanceVisibilityController>();
    final today = DateTime.now();
    return [
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppPalette.lavender,
                foregroundColor: AppPalette.ink,
                                foregroundImage: photoUrl == null
                    ? null
                    : NetworkImage(
                        Uri.parse(ApiConfig.baseUrl)
                            .resolve(
                              photoUrl.startsWith('http')
                                  ? photoUrl
                                  : '/$photoUrl',
                            )
                            .toString(),
                      ),
                      
                child: Text(
                  data.user.name.trim().isEmpty
                      ? 'S'
                      : data.user.name.trim()[0].toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Halo, ${data.user.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      '${_weekdayName(today.weekday)}, ${today.day} '
                      '${_monthName(today.month)} ${today.year}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Muat ulang',
                visualDensity: VisualDensity.compact,
                onPressed: controller.loading
                    ? null
                    : () => controller.load(_period.month, _period.year),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppPalette.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Bulan sebelumnya',
                    onPressed: () => _changePeriod(-1, controller),
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text(
                    '${_monthName(_period.month).substring(0, 3)} ${_period.year}',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  IconButton(
                    tooltip: 'Bulan berikutnya',
                    onPressed: () => _changePeriod(1, controller),
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.expand_more),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      BalanceCard(
        balance: data.totalBalance,
        hidden: visibility.hidden,
        onToggle: visibility.toggle,
        walletCount: data.wallets.length,
      ),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _SummaryTile(
              label: 'Pemasukan',
              value: data.summary.income,
              hidden: visibility.hidden,
              icon: Icons.trending_up_rounded,
              color: Colors.white,
              iconColor: AppPalette.tealBlock,
              backgroundColor: AppPalette.tealBlock,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _SummaryTile(
              label: 'Pengeluaran',
              value: data.summary.expense,
              hidden: visibility.hidden,
              icon: Icons.trending_down_rounded,
              color: AppPalette.ink,
              iconColor: AppPalette.ink,
              backgroundColor: AppPalette.orangeBlock,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _SummaryTile(
              label: 'Sisa Bulan Ini',
              value: data.summary.net,
              hidden: visibility.hidden,
              icon: Icons.savings_outlined,
              color: AppPalette.ink,
              iconColor: AppPalette.ink,
              backgroundColor: AppPalette.lavender,
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
      if (data.budgets.isNotEmpty) ...[
        _FeaturedBudgetCard(
          budget: data.budgets.first,
          hidden: visibility.hidden,
          onTap: () => _push(context, const BudgetListScreen()),
        ),
        const SizedBox(height: 20),
      ],
      FinancialInsightsSection(
        data: _insights,
        loading: _insightsLoading,
        error: _insightsError,
        hidden: visibility.hidden,
        onRetry: _loadInsights,
      ),
      const SizedBox(height: 20),
      FinanceSectionHeading(
        title: 'Dompet Saya',
        trailing: TextButton(
          onPressed: () => _push(context, const WalletListScreen()),
          child: const Text('Lihat semua'),
        ),
      ),
      const SizedBox(height: 10),
      if (data.wallets.isEmpty)
        const Card(
          child: FinanceEmptyState(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Belum ada dompet.',
            description: 'Tambahkan dompet untuk melihat saldomu di sini.',
          ),
        )
      else
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 1.95,
          children: [
            for (final wallet in data.wallets)
              _WalletSummaryCard(
                name: wallet.name,
                type: wallet.type,
                balance: wallet.balance,
                hidden: visibility.hidden,
                onTap: () => _push(context, const WalletListScreen()),
              ),
          ],
        ),
      const SizedBox(height: 20),
      ExpenseCategoryChart(
        categories: data.expenseCategories,
        hidden: visibility.hidden,
      ),
      const SizedBox(height: 12),
      RecentTransactionsList(
        transactions: data.recentTransactions,
        hidden: visibility.hidden,
      ),
      const SizedBox(height: 20),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            FilledButton.icon(
              onPressed: () => _push(context, const WalletFormScreen()),
              icon: const Icon(Icons.add),
              label: const Text('Tambah dompet'),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => _push(context, const WalletTransferScreen()),
              icon: const Icon(Icons.swap_horiz),
              label: const Text('Transfer'),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => _push(context, const BudgetListScreen()),
              icon: const Icon(Icons.pie_chart),
              label: const Text('Anggaran'),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () =>
                  _push(context, const PendingTransactionsScreen()),
              icon: const Icon(Icons.sync),
              label: Text(
                pendingCount > 0
                    ? 'Antrean ($pendingCount)'
                    : 'Antrean transaksi',
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      if (controller.error != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            controller.error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
    ];
  }

  Future<void> _changePeriod(int delta, HomeController controller) async {
    setState(() {
      _period = DateTime(_period.year, _period.month + delta);
    });
    await Future.wait([
      controller.load(_period.month, _period.year),
      _loadInsights(),
    ]);
  }

  void _push(BuildContext context, Widget child) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => child));
  }

  String _monthName(int month) {
    const names = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return names[month - 1];
  }

  String _weekdayName(int weekday) {
    const names = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    return names[weekday - 1];
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.value,
    required this.hidden,
    required this.icon,
    required this.color,
    required this.iconColor,
    required this.backgroundColor,
  });

  final String label;
  final double value;
  final bool hidden;
  final IconData icon;
  final Color color;
  final Color iconColor;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.medium),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FinanceIconBadge(
            icon: icon,
            backgroundColor: Colors.white,
            foregroundColor: iconColor,
            size: 32,
            iconSize: 17,
          ),
          const SizedBox(height: 7),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: color, fontSize: 11),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              hidden ? hiddenBalance : formatRupiah(value),
              style: TextStyle(color: color, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeaturedBudgetCard extends StatelessWidget {
  const _FeaturedBudgetCard({
    required this.budget,
    required this.hidden,
    required this.onTap,
  });

  final HomeBudget budget;
  final bool hidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final visual = budgetStatusVisual(budget.status);
    final statusStyle = switch (visual) {
      BudgetStatusVisual.safe => (AppPalette.mint, AppPalette.mintInk, 'Aman'),
      BudgetStatusVisual.warning => (
        AppPalette.peach,
        AppPalette.peachInk,
        'Peringatan',
      ),
      BudgetStatusVisual.exceeded => (
        AppPalette.rose,
        AppPalette.roseInk,
        'Terlampaui',
      ),
    };
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.large),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Anggaran Bulan Ini',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          hidden
                              ? 'Terpakai $hiddenBalance dari $hiddenBalance'
                              : 'Terpakai ${formatRupiah(budget.spent)} dari '
                                    '${formatRupiah(budget.amountLimit)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${budget.percentage.toStringAsFixed(0)}%',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      color: AppPalette.tealBlock,
                      fontSize: 28,
                      height: 32 / 28,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SegmentedProgressBar(
                value: budget.percentage.clamp(0, 100) / 100,
                color: AppPalette.tealBlock,
                height: 16,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusStyle.$1,
                      borderRadius: BorderRadius.circular(AppRadius.extraLarge),
                    ),
                    child: Text(
                      statusStyle.$3,
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(color: statusStyle.$2),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    hidden
                        ? 'Sisa $hiddenBalance'
                        : 'Sisa ${formatRupiah(budget.remaining)}',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WalletSummaryCard extends StatelessWidget {
  const _WalletSummaryCard({
    required this.name,
    required this.type,
    required this.balance,
    required this.hidden,
    required this.onTap,
  });

  final String name;
  final String type;
  final double balance;
  final bool hidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, background, foreground) = switch (type) {
      'bank' => (
        financeWalletIcon(name, type),
        AppPalette.peach,
        AppPalette.peachInk,
      ),
      'e_wallet' => (
        financeWalletIcon(name, type),
        AppPalette.lavender,
        AppPalette.ink,
      ),
      _ => (financeWalletIcon(name, type), AppPalette.mint, AppPalette.mintInk),
    };
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.large),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              FinanceIconBadge(
                icon: icon,
                backgroundColor: background,
                foregroundColor: foreground,
                size: 40,
                iconSize: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        hidden ? hiddenBalance : formatRupiah(balance),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppPalette.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyHomeState extends StatelessWidget {
  const _EmptyHomeState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: FinanceEmptyState(
        icon: Icons.home_outlined,
        title: 'Ringkasan belum tersedia.',
        description: 'Muat ulang untuk mencoba memuat data keuanganmu.',
        action: FilledButton(
          onPressed: onRetry,
          child: const Text('Muat ulang'),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: FinanceEmptyState(
        icon: Icons.cloud_off_outlined,
        title: message,
        action: FilledButton(
          onPressed: onRetry,
          child: const Text('Coba lagi'),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/finance_widgets.dart';
import '../../budget/data/budget_status.dart';
import '../../budget/presentation/budget_list_screen.dart';
import '../../wallet/data/wallet_format.dart';
import '../../wallet/presentation/wallet_form_screen.dart';
import '../../wallet/presentation/wallet_list_screen.dart';
import '../../wallet/presentation/wallet_transfer_screen.dart';
import '../../transactions/data/offline_sync_service.dart';
import '../../transactions/presentation/pending_transactions_screen.dart';
import '../../security/data/balance_visibility_controller.dart';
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

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _period = DateTime(now.year, now.month);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HomeController>().load(_period.month, _period.year);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<HomeController>(
      builder: (context, controller, _) {
        final data = controller.data;
        return Scaffold(
          appBar: AppBar(
            title: const Text('SakuKu'),
            actions: [
              IconButton(
                tooltip: 'Muat ulang',
                onPressed: controller.loading
                    ? null
                    : () => controller.load(_period.month, _period.year),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () => controller.load(_period.month, _period.year),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                if (controller.loading && data == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 100),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (controller.error != null && data == null)
                  _ErrorState(
                    message: controller.error!,
                    onRetry: () => controller.load(_period.month, _period.year),
                  )
                else if (data != null)
                  ..._buildData(context, data, controller),
              ],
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
    final visibility = context.watch<BalanceVisibilityController>();
    return [
      FinanceGradientPanel(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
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
                        'Halo, ${data.user.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Ringkasan keuanganmu',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.82),
                        ),
                      ),
                    ],
                  ),
                ),
                const FinanceIconBadge(
                  icon: Icons.account_balance_wallet_rounded,
                  backgroundColor: Color(0x33FFFFFF),
                  foregroundColor: Colors.white,
                  size: 48,
                  iconSize: 27,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.center,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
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
                      '${_monthName(_period.month)} ${_period.year}',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    IconButton(
                      tooltip: 'Bulan berikutnya',
                      onPressed: () => _changePeriod(1, controller),
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _SummaryTile(
                    label: 'Pendapatan',
                    value: data.summary.income,
                    hidden: visibility.hidden,
                    icon: Icons.south_west_rounded,
                    color: AppPalette.mintInk,
                    backgroundColor: AppPalette.mint,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SummaryTile(
                    label: 'Pengeluaran',
                    value: data.summary.expense,
                    hidden: visibility.hidden,
                    icon: Icons.north_east_rounded,
                    color: AppPalette.peachInk,
                    backgroundColor: AppPalette.peach,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SummaryTile(
                    label: 'Sisa bulan ini',
                    value: data.summary.net,
                    hidden: visibility.hidden,
                    icon: Icons.savings_outlined,
                    color: AppPalette.primaryDark,
                    backgroundColor: AppPalette.lavender,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      BalanceCard(
        balance: data.totalBalance,
        hidden: visibility.hidden,
        onToggle: visibility.toggle,
      ),
      const SizedBox(height: 20),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton.icon(
            onPressed: () => _push(context, const WalletFormScreen()),
            icon: const Icon(Icons.add),
            label: const Text('Tambah dompet'),
          ),
          OutlinedButton.icon(
            onPressed: () => _push(context, const WalletTransferScreen()),
            icon: const Icon(Icons.swap_horiz),
            label: const Text('Transfer'),
          ),
          OutlinedButton.icon(
            onPressed: () => _push(context, const BudgetListScreen()),
            icon: const Icon(Icons.pie_chart),
            label: const Text('Anggaran'),
          ),
          OutlinedButton.icon(
            onPressed: () => _push(context, const PendingTransactionsScreen()),
            icon: const Icon(Icons.sync),
            label: Text(
              pendingCount > 0
                  ? 'Antrean ($pendingCount)'
                  : 'Antrean transaksi',
            ),
          ),
          OutlinedButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Fitur tambah transaksi sedang disiapkan.'),
                ),
              );
            },
            icon: const Icon(Icons.receipt_long),
            label: const Text('Tambah transaksi'),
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
      FinanceSectionHeading(
        title: 'Dompet aktif',
        trailing: TextButton(
          onPressed: () => _push(context, const WalletListScreen()),
          child: const Text('Semua'),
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
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.72,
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
      BudgetProgressList(
        budgets: data.budgets,
        hidden: visibility.hidden,
        onTap: () => _push(context, const BudgetListScreen()),
      ),
      const SizedBox(height: 12),
      RecentTransactionsList(
        transactions: data.recentTransactions,
        hidden: visibility.hidden,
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

  void _changePeriod(int delta, HomeController controller) {
    setState(() {
      _period = DateTime(_period.year, _period.month + delta);
    });
    controller.load(_period.month, _period.year);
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
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.value,
    required this.hidden,
    required this.icon,
    required this.color,
    required this.backgroundColor,
  });

  final String label;
  final double value;
  final bool hidden;
  final IconData icon;
  final Color color;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.medium),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FinanceIconBadge(
            icon: icon,
            backgroundColor: backgroundColor,
            foregroundColor: color,
            size: 30,
            iconSize: 17,
          ),
          const SizedBox(height: 7),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppPalette.muted, fontSize: 11),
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
    final color = budgetStatusColor(visual, Theme.of(context).colorScheme);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.large),
      child: FinanceGradientPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                FinanceIconBadge(
                  icon: financeCategoryIcon(budget.categoryName),
                  backgroundColor: Color(0x33FFFFFF),
                  foregroundColor: Colors.white,
                  size: 44,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Anggaran bulan ini',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(color: Colors.white),
                      ),
                      Text(
                        budget.categoryName,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.82),
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${budget.percentage.toStringAsFixed(0)}%',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SegmentedProgressBar(
              value: budget.percentage.clamp(0, 100) / 100,
              color: color,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    hidden
                        ? 'Sisa $hiddenBalance'
                        : 'Sisa ${formatRupiah(budget.remaining)}',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: Colors.white),
                  ),
                ),
                Text(
                  'Detail',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Colors.white,
                    decoration: TextDecoration.underline,
                    decorationColor: Colors.white,
                  ),
                ),
              ],
            ),
          ],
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
        Icons.account_balance_rounded,
        AppPalette.peach,
        AppPalette.peachInk,
      ),
      'e_wallet' => (
        Icons.phone_android_rounded,
        AppPalette.lavender,
        AppPalette.primaryDark,
      ),
      _ => (Icons.payments_outlined, AppPalette.mint, AppPalette.mintInk),
    };
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.large),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              FinanceIconBadge(
                icon: icon,
                backgroundColor: background,
                foregroundColor: foreground,
                size: 38,
                iconSize: 20,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge,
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

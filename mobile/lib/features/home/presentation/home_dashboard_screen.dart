import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
      Text(
        'Halo, ${data.user.name}',
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 16),
      Row(
        children: [
          IconButton(
            tooltip: 'Bulan sebelumnya',
            onPressed: () => _changePeriod(-1, controller),
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Text(
              '${_monthName(_period.month)} ${_period.year}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          IconButton(
            tooltip: 'Bulan berikutnya',
            onPressed: () => _changePeriod(1, controller),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
      const SizedBox(height: 12),
      BalanceCard(
        balance: data.totalBalance,
        hidden: visibility.hidden,
        onToggle: visibility.toggle,
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: _SummaryTile(
              label: 'Pendapatan',
              value: data.summary.income,
              color: Colors.green,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _SummaryTile(
              label: 'Pengeluaran',
              value: data.summary.expense,
              color: Theme.of(context).colorScheme.error,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _SummaryTile(
              label: 'Selisih',
              value: data.summary.net,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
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
      ExpenseCategoryChart(categories: data.expenseCategories),
      const SizedBox(height: 12),
      BudgetProgressList(
        budgets: data.budgets,
        hidden: visibility.hidden,
        onTap: () => _push(context, const BudgetListScreen()),
      ),
      const SizedBox(height: 12),
      RecentTransactionsList(transactions: data.recentTransactions),
      const SizedBox(height: 20),
      if (controller.error != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            controller.error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      Text('Dompet aktif', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      if (data.wallets.isEmpty)
        const Card(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              'Belum ada dompet. Tambahkan dompet pertama.',
              textAlign: TextAlign.center,
            ),
          ),
        )
      else
        ...data.wallets.map(
          (wallet) => Card(
            child: ListTile(
              leading: const Icon(Icons.account_balance_wallet),
              title: Text(wallet.name),
              subtitle: Text(wallet.type),
              trailing: Text(
                visibility.hidden
                    ? hiddenBalance
                    : formatRupiah(wallet.balance),
              ),
              onTap: () => _push(context, const WalletListScreen()),
            ),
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
    required this.color,
  });

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label),
            const SizedBox(height: 6),
            Text(
              formatRupiah(value),
              style: TextStyle(color: color, fontWeight: FontWeight.bold),
            ),
          ],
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
    return Padding(
      padding: const EdgeInsets.only(top: 100),
      child: Column(
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/finance_widgets.dart';
import '../../analytics/data/analytics_repository.dart';
import '../../analytics/presentation/analytics_screen.dart';
import '../../budget/presentation/budget_list_screen.dart';
import '../../home/data/home_controller.dart';
import '../../home/presentation/home_dashboard_screen.dart';
import '../../home/presentation/settings_screen.dart';
import '../../transactions/data/transaction_repository.dart';
import '../../transactions/presentation/transaction_form_screen.dart';
import '../../transactions/presentation/transaction_list_screen.dart';
import '../../wallet/data/wallet_controller.dart';
import '../../wallet/presentation/wallet_list_screen.dart';
import '../data/auth_controller.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  Future<void> _reloadHomeAndWallets(BuildContext context) async {
    final now = DateTime.now();
    await Future.wait([
      context.read<HomeController>().load(now.month, now.year),
      context.read<WalletController>().load(),
    ]);
  }

  Future<void> _openCreateTransaction(BuildContext context) async {
    final walletController = context.read<WalletController>();
    if (walletController.wallets.isEmpty) {
      await walletController.load();
    }
    if (!context.mounted) return;

    final activeWallets = walletController.wallets
        .where((w) => !w.isArchived)
        .toList();

    if (activeWallets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Buat dompet aktif terlebih dahulu sebelum mencatat transaksi.',
          ),
        ),
      );
      return;
    }

    final result = await Navigator.of(context).push<Object?>(
      MaterialPageRoute(
        builder: (_) => TransactionFormScreen(
          repository: context.read<TransactionRepository>(),
          wallets: activeWallets,
          initialType: 'pengeluaran',
        ),
      ),
    );

    if (result != null && context.mounted) {
      await _reloadHomeAndWallets(context);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaksi berhasil disimpan.')),
        );
      }
    }
  }

  Future<void> _openTransactionHistory(BuildContext context) async {
    final walletController = context.read<WalletController>();
    await walletController.load(includeArchived: true);
    if (!context.mounted) return;

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => TransactionListScreen(
          repository: context.read<TransactionRepository>(),
          wallets: walletController.wallets,
        ),
      ),
    );
    if (context.mounted) {
      await _reloadHomeAndWallets(context);
    }
  }

  void _openAnalytics(BuildContext context) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => AnalyticsScreen(
          repository: context.read<AnalyticsRepository>(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthController>(
      builder: (context, auth, _) {
        if (auth.user == null) {
          return const SizedBox.shrink();
        }

        return Scaffold(
          body: IndexedStack(
            index: _selectedIndex,
            children: const [
              HomeDashboardScreen(),
              WalletListScreen(),
              BudgetListScreen(),
              SettingsScreen(),
            ],
          ),
          floatingActionButton: _selectedIndex == 0
              ? Wrap(
                  spacing: 8,
                  children: [
                    FloatingActionButton.small(
                      heroTag: 'btn_history',
                      onPressed: () => _openTransactionHistory(context),
                      backgroundColor: Colors.white,
                      foregroundColor: AppPalette.darkInk,
                      tooltip: 'Riwayat Transaksi',
                      child: const Icon(Icons.receipt_long_rounded),
                    ),
                    FloatingActionButton.small(
                      heroTag: 'btn_analytics',
                      onPressed: () => _openAnalytics(context),
                      backgroundColor: const Color(0xFFEA4C73),
                      foregroundColor: Colors.white,
                      tooltip: 'Laporan & Grafik (F10 & F11)',
                      child: const Icon(Icons.bar_chart_rounded),
                    ),
                    FloatingActionButton.extended(
                      heroTag: 'btn_add_tx',
                      onPressed: () => _openCreateTransaction(context),
                      backgroundColor: AppPalette.darkInk,
                      foregroundColor: Colors.white,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Transaksi'),
                    ),
                  ],
                )
              : null,
          bottomNavigationBar: FinanceNavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
          ),
        );
      },
    );
  }
}

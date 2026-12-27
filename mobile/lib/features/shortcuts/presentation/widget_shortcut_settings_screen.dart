import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/finance_widgets.dart';
import '../../home/data/home_controller.dart';
import '../../transactions/data/transaction_repository.dart';
import '../../transactions/presentation/transaction_form_screen.dart';
import '../../wallet/data/wallet_controller.dart';
import '../../wallet/data/wallet_format.dart';
import '../data/quick_shortcut_widget_service.dart';

class WidgetShortcutSettingsScreen extends StatefulWidget {
  const WidgetShortcutSettingsScreen({
    super.key,
    this.service,
  });

  final QuickShortcutWidgetService? service;

  @override
  State<WidgetShortcutSettingsScreen> createState() =>
      _WidgetShortcutSettingsScreenState();
}

class _WidgetShortcutSettingsScreenState
    extends State<WidgetShortcutSettingsScreen> {
  late final QuickShortcutWidgetService _service;
  bool _pinning = false;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? QuickShortcutWidgetService();
  }

  Future<void> _pinWidget(HomeController? homeCtrl) async {
    setState(() => _pinning = true);
    final homeData = homeCtrl?.data;
    if (homeData != null) {
      final totalBalance = homeData.wallets.fold(0.0, (sum, w) => sum + w.balance);
      await _service.updateWidgetSummary(
        balanceText: formatRupiah(totalBalance),
        summaryText:
            'Masuk:   •  Keluar: ',
        periodText: '/',
      );
    }
    await _service.refreshDynamicShortcuts();
    final pinned = await _service.requestPinWidget();
    if (!mounted) return;
    setState(() => _pinning = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          pinned
              ? 'Permintaan sematkan widget dikirim ke layar utama.'
              : 'Tambahkan widget "Ringkasan Saldo SakuKu" secara manual dari menu Widget layar utama HP.',
        ),
      ),
    );
  }

  Future<void> _openQuickTransaction(String type) async {
    final repo = context.read<TransactionRepository>();
    final wallets = context.read<WalletController>().wallets;
    await Navigator.push(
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

  @override
  Widget build(BuildContext context) {
    final homeCtrl = context.watch<HomeController?>();
    final homeData = homeCtrl?.data;
    final totalBalance = homeData != null
        ? homeData.wallets.fold(0.0, (sum, w) => sum + w.balance)
        : 0.0;
    final balanceText = formatRupiah(totalBalance);
    final summaryLine = homeData != null
        ? 'Masuk:   •  Keluar: '
        : 'Masuk: Rp0  •  Keluar: Rp0';

    return Scaffold(
      appBar: const FinanceAppBar(title: 'Widget & Jalan Pintas'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const FinanceSectionHeading(title: 'Pratinjau Widget Layar Utama'),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppPalette.canvas,
              borderRadius: BorderRadius.circular(AppRadius.medium),
              border: Border.all(color: AppPalette.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'SakuKu • Total Saldo',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppPalette.muted,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppPalette.mint,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Sinkron Otomatis',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppPalette.mintInk,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  balanceText,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppPalette.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  summaryLine,
                  style: const TextStyle(fontSize: 12, color: AppPalette.muted),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppPalette.darkInk,
                        ),
                        onPressed: () => _openQuickTransaction('pengeluaran'),
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Pengeluaran'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppPalette.primary,
                        ),
                        onPressed: () => _openQuickTransaction('pendapatan'),
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Pendapatan'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppPalette.darkInk,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: _pinning ? null : () => _pinWidget(homeCtrl),
            icon: const Icon(Icons.widgets_outlined),
            label: Text(
              _pinning
                  ? 'Menyiapkan Widget...'
                  : 'Sematkan Widget ke Layar Utama',
            ),
          ),
          const SizedBox(height: 22),
          const FinanceSectionHeading(title: 'Jalan Pintas Ikon Aplikasi'),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppPalette.surface,
              borderRadius: BorderRadius.circular(AppRadius.medium),
              border: Border.all(color: AppPalette.border),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tekan & tahan ikon SakuKu di layar utama HP untuk memunculkan jalan pintas cepat:',
                  style: TextStyle(fontSize: 13, color: AppPalette.muted),
                ),
                SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.remove_circle_outline, color: AppPalette.roseInk),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Catat Pengeluaran — langsung buka form pengeluaran',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.add_circle_outline, color: AppPalette.primaryDark),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Catat Pendapatan — langsung buka form pendapatan',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

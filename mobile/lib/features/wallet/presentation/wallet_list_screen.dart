import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/finance_widgets.dart';
import '../../security/data/balance_visibility_controller.dart';
import '../data/wallet_controller.dart';
import '../data/wallet_format.dart';
import '../data/wallet_models.dart';
import 'wallet_form_screen.dart';
import 'wallet_transfer_screen.dart';

class WalletListScreen extends StatefulWidget {
  const WalletListScreen({super.key});

  @override
  State<WalletListScreen> createState() => _WalletListScreenState();
}

class _WalletListScreenState extends State<WalletListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WalletController>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final visibility = context.watch<BalanceVisibilityController>();
    return Consumer<WalletController>(
      builder: (context, controller, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Dompet Saya'),
            actions: [
              IconButton(
                tooltip: 'Muat ulang',
                onPressed: controller.loading
                    ? null
                    : () => controller.load(
                        includeArchived: controller.includeArchived,
                      ),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () =>
                controller.load(includeArchived: controller.includeArchived),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                _TotalBalanceCard(
                  balance: controller.totalBalance,
                  hidden: visibility.hidden,
                  onToggle: visibility.toggle,
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: controller.mutating
                            ? null
                            : () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const WalletTransferScreen(),
                                ),
                              ),
                        icon: const Icon(Icons.swap_horiz),
                        label: const Text('Transfer'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppPalette.darkInk,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: controller.mutating
                            ? null
                            : () => _openForm(context, null),
                        icon: const Icon(Icons.add_circle_outline),
                        label: const Text('Tambah Dompet'),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppPalette.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                FinanceSectionHeading(
                  title: 'Daftar dompet',
                  trailing: Text(
                    '${controller.wallets.length} dompet',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Card(
                  child: SwitchListTile(
                    secondary: const FinanceIconBadge(
                      icon: Icons.inventory_2_outlined,
                      size: 40,
                    ),
                    title: const Text('Tampilkan dompet arsip'),
                    value: controller.includeArchived,
                    onChanged: controller.loading
                        ? null
                        : (value) => controller.load(includeArchived: value),
                  ),
                ),
                if (controller.loading && controller.wallets.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 80),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (controller.error != null && controller.wallets.isEmpty)
                  _ErrorState(
                    message: controller.error!,
                    onRetry: () => controller.load(
                      includeArchived: controller.includeArchived,
                    ),
                  )
                else if (controller.wallets.isEmpty)
                  const Card(
                    child: FinanceEmptyState(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'Belum ada dompet.',
                      description: 'Tambahkan dompet pertamamu untuk mulai.',
                    ),
                  )
                else
                  ...controller.wallets.asMap().entries.map(
                    (entry) => _WalletTile(
                      visualIndex: entry.key,
                      wallet: entry.value,
                      hidden: visibility.hidden,
                      onEdit: () => _openForm(context, entry.value),
                      onArchive: () => _archive(context, entry.value),
                      onUnarchive: () => _unarchive(context, entry.value),
                      onDelete: () => _delete(context, entry.value),
                    ),
                  ),
                if (controller.error != null && controller.wallets.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      controller.error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openForm(BuildContext context, WalletModel? wallet) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => WalletFormScreen(wallet: wallet)),
    );
  }

  Future<void> _archive(BuildContext context, WalletModel wallet) async {
    final controller = context.read<WalletController>();
    final success = await controller.archive(wallet.id);
    if (context.mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dompet berhasil diarsipkan.')),
      );
    }
  }

  Future<void> _unarchive(BuildContext context, WalletModel wallet) async {
    final controller = context.read<WalletController>();
    final success = await controller.unarchive(wallet.id);
    if (context.mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dompet berhasil dibatalkan arsip.')),
      );
    }
  }

  Future<void> _delete(BuildContext context, WalletModel wallet) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus dompet?'),
        content: const Text(
          'Dompet bertransaksi akan diarsipkan, bukan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    final controller = context.read<WalletController>();
    final success = await controller.delete(wallet.id);
    if (!context.mounted) {
      return;
    }
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(controller.lastMessage ?? 'Dompet berhasil diproses.'),
        ),
      );
    }
  }
}

class _TotalBalanceCard extends StatelessWidget {
  const _TotalBalanceCard({
    required this.balance,
    required this.hidden,
    required this.onToggle,
  });

  final double balance;
  final bool hidden;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppPalette.tealBlock,
        borderRadius: BorderRadius.circular(AppRadius.extraLarge),
      ),
      child: Row(
        children: [
          const FinanceIconBadge(
            icon: Icons.account_balance_wallet_rounded,
            backgroundColor: Colors.white,
            foregroundColor: AppPalette.tealBlock,
            size: 50,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Saldo Aktif',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
                ),
                const SizedBox(height: 8),
                Text(
                  hidden ? hiddenBalance : formatRupiah(balance),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: hidden ? 'Tampilkan saldo' : 'Sembunyikan saldo',
            onPressed: onToggle,
            color: Colors.white,
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.18),
            ),
            icon: Icon(hidden ? Icons.visibility_off : Icons.visibility),
          ),
        ],
      ),
    );
  }
}

class _WalletTile extends StatelessWidget {
  const _WalletTile({
    required this.visualIndex,
    required this.wallet,
    required this.hidden,
    required this.onEdit,
    required this.onArchive,
    required this.onUnarchive,
    required this.onDelete,
  });

  final int visualIndex;
  final WalletModel wallet;
  final bool hidden;
  final VoidCallback onEdit;
  final VoidCallback onArchive;
  final VoidCallback onUnarchive;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final (icon, background, foreground) = switch (visualIndex % 4) {
      0 => (
        Icons.account_balance_rounded,
        AppPalette.orangeBlock,
        AppPalette.ink,
      ),
      1 => (Icons.savings_rounded, AppPalette.tealBlock, Colors.white),
      2 => (
        Icons.account_balance_wallet_rounded,
        AppPalette.lavender,
        AppPalette.ink,
      ),
      _ => (Icons.payments_outlined, AppPalette.pinkBlock, AppPalette.ink),
    };
    return Card(
      color: background,
      child: ListTile(
        leading: FinanceIconBadge(
          icon: icon,
          backgroundColor: Colors.white,
          foregroundColor: foreground,
          size: 48,
        ),
        title: Text(
          wallet.name,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: foreground),
        ),
        subtitle: Text(
          '${switch (wallet.type) {
            'e_wallet' => 'E-Wallet',
            'bank' => 'Bank',
            _ => 'Tunai',
          }} · ${wallet.isArchived ? 'Arsip' : 'Aktif'}',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: foreground.withValues(alpha: 0.84)),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              hidden ? hiddenBalance : formatRupiah(wallet.balance),
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: foreground),
            ),
            PopupMenuButton<String>(
              iconColor: foreground,
              onSelected: (value) {
                switch (value) {
                  case 'edit':
                    onEdit();
                  case 'archive':
                    onArchive();
                  case 'unarchive':
                    onUnarchive();
                  case 'delete':
                    onDelete();
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'edit', child: Text('Ubah')),
                if (wallet.isArchived)
                  const PopupMenuItem(
                    value: 'unarchive',
                    child: Text('Batalkan arsip'),
                  )
                else
                  const PopupMenuItem(
                    value: 'archive',
                    child: Text('Arsipkan'),
                  ),
                const PopupMenuItem(value: 'delete', child: Text('Hapus')),
              ],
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

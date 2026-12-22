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
          body: SafeArea(
            bottom: false,
            child: RefreshIndicator(
              onRefresh: () =>
                  controller.load(includeArchived: controller.includeArchived),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                children: [
                  WalletBalanceBanner(
                    activeWalletCount: controller.wallets
                        .where((wallet) => !wallet.isArchived)
                        .length,
                    balance: controller.totalBalance,
                    hidden: visibility.hidden,
                    onToggle: visibility.toggle,
                    onRefresh: () => controller.load(
                      includeArchived: controller.includeArchived,
                    ),
                    refreshEnabled: !controller.loading,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: controller.mutating
                                ? null
                                : () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          const WalletTransferScreen(),
                                    ),
                                  ),
                            icon: const Icon(Icons.swap_horiz_rounded),
                            label: const Text('Transfer'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppPalette.darkInk,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: controller.mutating
                                ? null
                                : () => _openForm(context, null),
                            icon: const Icon(Icons.add_circle_outline_rounded),
                            label: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('Tambah Dompet'),
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppPalette.ink,
                              side: BorderSide.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: FinanceSectionHeading(
                      title: 'Daftar dompet',
                      trailing: Text(
                        '${controller.wallets.length} dompet',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                    child: Card(
                      child: SwitchListTile(
                        secondary: const FinanceIconBadge(
                          icon: Icons.inventory_2_outlined,
                          size: 40,
                        ),
                        title: const Text('Tampilkan dompet arsip'),
                        value: controller.includeArchived,
                        onChanged: controller.loading
                            ? null
                            : (value) =>
                                  controller.load(includeArchived: value),
                      ),
                    ),
                  ),
                  if (controller.loading && controller.wallets.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 80),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (controller.error != null &&
                      controller.wallets.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _ErrorState(
                        message: controller.error!,
                        onRetry: () => controller.load(
                          includeArchived: controller.includeArchived,
                        ),
                      ),
                    )
                  else if (controller.wallets.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Card(
                        child: FinanceEmptyState(
                          icon: Icons.account_balance_wallet_outlined,
                          title: 'Belum ada dompet.',
                          description:
                              'Tambahkan dompet pertamamu untuk mulai.',
                        ),
                      ),
                    )
                  else
                    ...controller.wallets.asMap().entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: _WalletTile(
                          visualIndex: entry.key,
                          wallet: entry.value,
                          hidden: visibility.hidden,
                          onEdit: () => _openForm(context, entry.value),
                          onArchive: () => _archive(context, entry.value),
                          onUnarchive: () => _unarchive(context, entry.value),
                          onDelete: () => _delete(context, entry.value),
                        ),
                      ),
                    ),
                  if (controller.error != null && controller.wallets.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.all(20),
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
    final walletIcon = financeWalletIcon(wallet.name, wallet.type);
    final (icon, background, foreground) = switch (visualIndex % 4) {
      0 => (walletIcon, AppPalette.orangeBlock, AppPalette.ink),
      1 => (walletIcon, AppPalette.tealBlock, Colors.white),
      2 => (walletIcon, AppPalette.lavender, AppPalette.ink),
      _ => (walletIcon, AppPalette.pinkBlock, AppPalette.ink),
    };
    return Card(
      color: background,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        child: Row(
          children: [
            FinanceIconBadge(
              icon: icon,
              backgroundColor: Colors.white,
              foregroundColor: AppPalette.ink,
              size: 48,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    wallet.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: foreground),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${switch (wallet.type) {
                      'e_wallet' => 'E-Wallet',
                      'bank' => 'Bank',
                      _ => 'Tunai',
                    }} · ${wallet.isArchived ? 'Arsip' : 'Aktif'}',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: foreground.withValues(alpha: 0.84)),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  hidden ? hiddenBalance : formatRupiah(wallet.balance),
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: foreground),
                ),
              ),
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

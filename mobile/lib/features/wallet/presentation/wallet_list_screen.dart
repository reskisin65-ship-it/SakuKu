import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
            title: const Text('Dompet'),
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
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tampilkan dompet arsip'),
                  value: controller.includeArchived,
                  onChanged: controller.loading
                      ? null
                      : (value) => controller.load(includeArchived: value),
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
                  const Padding(
                    padding: EdgeInsets.only(top: 80),
                    child: Center(
                      child: Text(
                        'Belum ada dompet. Tambahkan dompet pertama.',
                      ),
                    ),
                  )
                else
                  ...controller.wallets.map(
                    (wallet) => _WalletTile(
                      wallet: wallet,
                      hidden: visibility.hidden,
                      onEdit: () => _openForm(context, wallet),
                      onArchive: () => _archive(context, wallet),
                      onUnarchive: () => _unarchive(context, wallet),
                      onDelete: () => _delete(context, wallet),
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
          floatingActionButton: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FloatingActionButton.extended(
                heroTag: 'transfer',
                onPressed: controller.mutating
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const WalletTransferScreen(),
                        ),
                      ),
                icon: const Icon(Icons.swap_horiz),
                label: const Text('Transfer'),
              ),
              const SizedBox(height: 12),
              FloatingActionButton(
                heroTag: 'add-wallet',
                onPressed: controller.mutating
                    ? null
                    : () => _openForm(context, null),
                child: const Icon(Icons.add),
              ),
            ],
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total saldo aktif'),
                  const SizedBox(height: 8),
                  Text(
                    hidden ? hiddenBalance : formatRupiah(balance),
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: hidden ? 'Tampilkan saldo' : 'Sembunyikan saldo',
              onPressed: onToggle,
              icon: Icon(hidden ? Icons.visibility_off : Icons.visibility),
            ),
          ],
        ),
      ),
    );
  }
}

class _WalletTile extends StatelessWidget {
  const _WalletTile({
    required this.wallet,
    required this.hidden,
    required this.onEdit,
    required this.onArchive,
    required this.onUnarchive,
    required this.onDelete,
  });

  final WalletModel wallet;
  final bool hidden;
  final VoidCallback onEdit;
  final VoidCallback onArchive;
  final VoidCallback onUnarchive;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(switch (wallet.type) {
          'bank' => Icons.account_balance,
          'e_wallet' => Icons.phone_android,
          _ => Icons.payments,
        }),
        title: Text(wallet.name),
        subtitle: Text(
          '${wallet.type} · ${wallet.isArchived ? 'Arsip' : 'Aktif'}',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(hidden ? hiddenBalance : formatRupiah(wallet.balance)),
            PopupMenuButton<String>(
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
    return Padding(
      padding: const EdgeInsets.only(top: 80),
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

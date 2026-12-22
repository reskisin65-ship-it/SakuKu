import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/finance_widgets.dart';
import '../../security/data/balance_visibility_controller.dart';
import '../../wallet/data/wallet_format.dart';
import '../data/offline_sync_service.dart';
import '../data/offline_transaction.dart';

class PendingTransactionsScreen extends StatefulWidget {
  const PendingTransactionsScreen({super.key});

  @override
  State<PendingTransactionsScreen> createState() =>
      _PendingTransactionsScreenState();
}

class _PendingTransactionsScreenState extends State<PendingTransactionsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OfflineSyncService>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final visibility = context.watch<BalanceVisibilityController>();
    return Consumer<OfflineSyncService>(
      builder: (context, sync, _) {
        return Scaffold(
          appBar: const FinanceAppBar(
            title: 'Transaksi Offline',
            showBackButton: true,
          ),
          body: sync.items.isEmpty
              ? const Center(
                  child: FinanceEmptyState(
                    icon: Icons.sync_rounded,
                    title: 'Tidak ada transaksi menunggu sinkronisasi.',
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppPalette.orangeBlock,
                        borderRadius: BorderRadius.circular(AppRadius.xLarge),
                      ),
                      child: Row(
                        children: [
                          const FinanceIconBadge(
                            icon: Icons.cloud_off_outlined,
                            backgroundColor: AppPalette.darkInk,
                            foregroundColor: Colors.white,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${sync.pendingCount} Transaksi Tertunda',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Akan otomatis terkirim saat internet tersambung.',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: AppPalette.ink),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    ...sync.items.map(
                      (item) => _PendingTransactionTile(
                        item: item,
                        hidden: visibility.hidden,
                        onRetry: () => sync.retry(item.clientUuid),
                        onDelete: () => _confirmDelete(context, sync, item),
                      ),
                    ),
                  ],
                ),
          bottomNavigationBar: sync.items.isEmpty
              ? null
              : SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: sync.retryRejected,
                        icon: const Icon(Icons.sync_rounded),
                        label: const Text('Sinkronkan Sekarang'),
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    OfflineSyncService sync,
    OfflineTransaction item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus antrean?'),
        content: const Text('Transaksi ini akan dihapus dari antrean lokal.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await sync.remove(item.clientUuid);
    }
  }
}

class _PendingTransactionTile extends StatelessWidget {
  const _PendingTransactionTile({
    required this.item,
    required this.hidden,
    required this.onRetry,
    required this.onDelete,
  });

  final OfflineTransaction item;
  final bool hidden;
  final VoidCallback onRetry;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final rejected = item.status == 'rejected';
    final amount = item.payload['amount'];
    final transactionType = item.payload['type'] as String? ?? '';
    final note = item.payload['note'] as String? ?? '';
    final isIncome = transactionType == 'pendapatan';
    final amountColor = rejected
        ? AppPalette.roseInk
        : isIncome
        ? AppPalette.mintInk
        : AppPalette.roseInk;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                FinanceIconBadge(
                  icon: financeCategoryIcon(
                    note.isNotEmpty ? note : transactionType,
                  ),
                  backgroundColor: isIncome
                      ? AppPalette.lavender
                      : AppPalette.pinkBlock,
                  foregroundColor: AppPalette.ink,
                  size: 44,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        note.isEmpty ? 'Transaksi Offline' : note,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${item.createdAt.day} ${_monthName(item.createdAt.month)} '
                        '${item.createdAt.year}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (amount is num)
                  Text(
                    '${isIncome ? '+' : '-'}${hidden ? hiddenBalance : formatRupiah(amount.toDouble())}',
                    style: TextStyle(
                      color: amountColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: rejected ? AppPalette.rose : AppPalette.peach,
                borderRadius: BorderRadius.circular(AppRadius.extraLarge),
              ),
              child: Text(
                rejected ? 'Gagal Sinkron' : 'Menunggu Sinkron',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: rejected ? AppPalette.roseInk : AppPalette.peachInk,
                ),
              ),
            ),
            if (item.attemptCount > 0) Text('Percobaan: ${item.attemptCount}'),
            if (item.lastError != null)
              Text(
                item.lastError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba lagi'),
                ),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hapus'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _monthName(int month) {
    const names = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return names[month - 1];
  }
}

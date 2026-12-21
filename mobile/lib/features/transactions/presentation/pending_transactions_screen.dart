import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
    return Consumer<OfflineSyncService>(
      builder: (context, sync, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Antrean transaksi')),
          body: sync.items.isEmpty
              ? const Center(
                  child: Text('Tidak ada transaksi menunggu sinkronisasi.'),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      '${sync.pendingCount} transaksi menunggu sinkronisasi',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: sync.retryRejected,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba lagi semua'),
                    ),
                    const SizedBox(height: 12),
                    ...sync.items.map(
                      (item) => _PendingTransactionTile(
                        item: item,
                        onRetry: () => sync.retry(item.clientUuid),
                        onDelete: () => _confirmDelete(context, sync, item),
                      ),
                    ),
                  ],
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
    required this.onRetry,
    required this.onDelete,
  });

  final OfflineTransaction item;
  final VoidCallback onRetry;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final rejected = item.status == 'rejected';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              rejected ? 'Ditolak' : 'Belum tersinkron',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text('Jumlah: ${item.payload['amount']}'),
            Text('Percobaan: ${item.attemptCount}'),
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
}

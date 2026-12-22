import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../budget/data/budget_controller.dart';
import '../../budget/data/budget_models.dart';
import '../../transactions/data/offline_sync_service.dart';
import '../../wallet/data/wallet_controller.dart';
import '../../wallet/data/wallet_models.dart';
import '../data/bank_notification_models.dart';
import '../data/notification_listener_controller.dart';
import 'notification_confirmation_screen.dart';

class NotificationListenerSettings extends StatefulWidget {
  const NotificationListenerSettings({super.key});

  @override
  State<NotificationListenerSettings> createState() =>
      _NotificationListenerSettingsState();
}

class _NotificationListenerSettingsState
    extends State<NotificationListenerSettings>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WalletController>().load();
      context.read<BudgetController>().loadCategories();
      context.read<NotificationListenerController>().refreshPermission();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(
        context.read<NotificationListenerController>().refreshPermission(),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer3<
      NotificationListenerController,
      WalletController,
      BudgetController
    >(
      builder: (context, listener, wallets, budgets, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: const Icon(Icons.notification_important_outlined),
              title: const Text('Akses Notifikasi'),
              subtitle: Text(
                listener.permissionGranted ? 'Izin aktif' : 'Izin belum aktif',
              ),
              trailing: FilledButton(
                onPressed: listener.openSettings,
                child: const Text('Buka pengaturan'),
              ),
            ),
            if (listener.error != null)
              Text(
                listener.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const SizedBox(height: 8),
            for (final source in bankNotificationSources)
              _SourceTile(
                source: source,
                wallets: wallets.wallets,
                selectedWalletId: listener.sourceWalletId(source.id),
                onChanged: (walletId) =>
                    listener.setSourceWallet(source.id, walletId),
              ),
            const SizedBox(height: 12),
            Text(
              'Konfirmasi transaksi',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (listener.pending.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Tidak ada notifikasi menunggu konfirmasi.'),
              )
            else
              for (final candidate in listener.pending)
                _PendingCandidateTile(
                  candidate: candidate,
                  categoryId: _suggestedCategoryId(
                    budgets.categories,
                    candidate.suggestedCategoryName,
                  ),
                  onYes: () => _confirm(
                    context,
                    listener,
                    budgets.categories,
                    candidate,
                  ),
                  onEdit: () => _edit(context, budgets.categories, candidate),
                  onNo: () => listener.ignore(candidate),
                ),
          ],
        );
      },
    );
  }

  Future<void> _confirm(
    BuildContext context,
    NotificationListenerController listener,
    List<CategoryModel> categories,
    BankNotificationCandidate candidate,
  ) async {
    final walletId = candidate.walletId;
    final categoryId = _suggestedCategoryId(
      categories,
      candidate.suggestedCategoryName,
    );
    if (walletId == null || categoryId == null) {
      _showMessage(context, 'Pilih dompet dan kategori terlebih dahulu.');
      return;
    }
    OfflineSubmissionResult result;
    try {
      result = await listener.confirm(
        candidate,
        walletId: walletId,
        categoryId: categoryId,
      );
    } on ApiException {
      if (!context.mounted) {
        return;
      }
      _showMessage(context, listener.error ?? 'Transaksi ditolak.');
      return;
    } on StateError {
      if (!context.mounted) {
        return;
      }
      _showMessage(context, listener.error ?? 'Sesi tidak tersedia.');
      return;
    }
    if (!context.mounted) {
      return;
    }
    _showMessage(
      context,
      result.status == OfflineSubmissionStatus.queued
          ? 'Transaksi masuk antrean offline.'
          : result.status == OfflineSubmissionStatus.synced
          ? 'Transaksi berhasil disimpan.'
          : result.reason ?? 'Transaksi ditolak.',
    );
  }

  void _edit(
    BuildContext context,
    List<CategoryModel> categories,
    BankNotificationCandidate candidate,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NotificationConfirmationScreen(
          candidate: candidate,
          initialWalletId: candidate.walletId,
          initialCategoryId: _suggestedCategoryId(
            categories,
            candidate.suggestedCategoryName,
          ),
        ),
      ),
    );
  }

  int? _suggestedCategoryId(
    List<CategoryModel> categories,
    String suggestedName,
  ) {
    for (final category in categories) {
      if (category.name.toLowerCase() == suggestedName.toLowerCase()) {
        return category.id;
      }
    }
    return null;
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({
    required this.source,
    required this.wallets,
    required this.selectedWalletId,
    required this.onChanged,
  });

  final BankNotificationSource source;
  final List<WalletModel> wallets;
  final int? selectedWalletId;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(source.label, style: Theme.of(context).textTheme.titleMedium),
            DropdownButtonFormField<int?>(
              initialValue: selectedWalletId,
              decoration: const InputDecoration(labelText: 'Dompet tujuan'),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Belum dipilih'),
                ),
                ...wallets.map(
                  (wallet) => DropdownMenuItem<int?>(
                    value: wallet.id,
                    child: Text(wallet.name),
                  ),
                ),
              ],
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _PendingCandidateTile extends StatelessWidget {
  const _PendingCandidateTile({
    required this.candidate,
    required this.categoryId,
    required this.onYes,
    required this.onEdit,
    required this.onNo,
  });

  final BankNotificationCandidate candidate;
  final int? categoryId;
  final VoidCallback onYes;
  final VoidCallback onEdit;
  final VoidCallback onNo;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${candidate.sourceName} · Rp ${candidate.amount.toStringAsFixed(0)}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (candidate.merchant != null)
              Text('Merchant / tujuan: ${candidate.merchant}'),
            Text('Kategori usulan: ${candidate.suggestedCategoryName}'),
            Text(
              categoryId == null
                  ? 'Kategori usulan belum tersedia.'
                  : 'Kategori usulan tersedia.',
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilledButton(onPressed: onYes, child: const Text('Ya')),
                OutlinedButton(
                  onPressed: onEdit,
                  child: const Text('Edit dulu'),
                ),
                TextButton(onPressed: onNo, child: const Text('Tidak')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

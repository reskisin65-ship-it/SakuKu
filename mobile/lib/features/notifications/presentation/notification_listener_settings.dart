import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../budget/data/budget_controller.dart';
import '../../budget/data/budget_models.dart';
import '../../transactions/data/offline_sync_service.dart';
import '../../wallet/data/wallet_controller.dart';
import '../../wallet/data/wallet_models.dart';
import '../data/bank_notification_models.dart';
import '../data/notification_listener_bridge.dart';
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
      context.read<BudgetController>().loadIncomeCategories();
      final listener = context.read<NotificationListenerController>();
      listener.refreshPermission();
      unawaited(
        listener.loadInstalledApps(
          packageNames: {
            for (final source in notificationSourcePresets) ...source.packages,
            ...listener.customSourcePackages,
          }.toList(),
        ),
      );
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
            Text('Bank', style: Theme.of(context).textTheme.titleMedium),
            for (final source in notificationSourcePresets.where(
              (source) => source.kind == NotificationSourceKind.bank,
            ))
              _SourceTile(
                source: source,
                installedApps: listener.installedApps,
                wallets: wallets.wallets,
                selectedWalletId: listener.sourceWalletId(source.id),
                onChanged: (walletId) =>
                    listener.setSourceWallet(source.id, walletId),
              ),
            const SizedBox(height: 8),
            Text('E-wallet', style: Theme.of(context).textTheme.titleMedium),
            for (final source in notificationSourcePresets.where(
              (source) => source.kind == NotificationSourceKind.eWallet,
            ))
              _SourceTile(
                source: source,
                installedApps: listener.installedApps,
                wallets: wallets.wallets,
                selectedWalletId: listener.sourceWalletId(source.id),
                onChanged: (walletId) =>
                    listener.setSourceWallet(source.id, walletId),
              ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.apps_outlined),
              title: const Text('Aplikasi lain'),
              subtitle: const Text('Pilih aplikasi terpasang sebagai sumber.'),
              trailing: OutlinedButton(
                onPressed: listener.loadingInstalledApps
                    ? null
                    : () =>
                          _addCustomSource(context, listener, wallets.wallets),
                child: const Text('Tambah'),
              ),
            ),
            if (listener.loadingInstalledApps) const LinearProgressIndicator(),
            for (final packageName in listener.customSourcePackages)
              _CustomSourceTile(
                app: listener.installedAppForPackage(packageName),
                packageName: packageName,
                wallets: wallets.wallets,
                selectedWalletId: listener.sourceWalletId(packageName),
                sourceKind: listener.sourceKindForPackage(packageName),
                onChanged: (walletId) =>
                    listener.setSourceWallet(packageName, walletId),
                onKindChanged: (kind) =>
                    listener.setCustomSourceKind(packageName, kind),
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
                    _categoriesForType(budgets, candidate.transactionType),
                    candidate.suggestedCategoryName,
                  ),
                  onYes: () => _confirm(
                    context,
                    listener,
                    _categoriesForType(budgets, candidate.transactionType),
                    candidate,
                  ),
                  onEdit: () => _edit(
                    context,
                    _categoriesForType(budgets, candidate.transactionType),
                    candidate,
                  ),
                  onNo: () => listener.ignore(candidate),
                ),
          ],
        );
      },
    );
  }

  List<CategoryModel> _categoriesForType(
    BudgetController budgets,
    String transactionType,
  ) {
    return transactionType == 'pendapatan'
        ? budgets.incomeCategories
        : budgets.categories;
  }

  Future<void> _addCustomSource(
    BuildContext context,
    NotificationListenerController listener,
    List<WalletModel> wallets,
  ) async {
    await listener.loadInstalledApps();
    if (!context.mounted) {
      return;
    }
    if (listener.error != null) {
      _showMessage(context, listener.error!);
      return;
    }

    final presetPackages = {
      for (final source in notificationSourcePresets) ...source.packages,
    };
    final selectedPackages = listener.customSourcePackages.toSet();
    final app = await showDialog<InstalledNotificationApp>(
      context: context,
      builder: (_) => _InstalledAppPickerDialog(
        apps: listener.installedApps
            .where(
              (app) =>
                  !presetPackages.contains(app.packageName) &&
                  !selectedPackages.contains(app.packageName),
            )
            .toList(),
      ),
    );
    if (app == null || !context.mounted) {
      return;
    }
    if (wallets.isEmpty) {
      _showMessage(context, 'Buat dompet terlebih dahulu.');
      return;
    }

    final configuration = await _pickCustomSourceConfiguration(
      context,
      wallets,
    );
    if (configuration != null && mounted) {
      await listener.setCustomSource(
        app.packageName,
        configuration.walletId,
        configuration.kind,
      );
    }
  }

  Future<({int walletId, NotificationSourceKind kind})?>
  _pickCustomSourceConfiguration(
    BuildContext context,
    List<WalletModel> wallets,
  ) {
    int? selectedWalletId;
    var selectedKind = NotificationSourceKind.custom;
    return showDialog<({int walletId, NotificationSourceKind kind})>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Atur aplikasi sumber'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<NotificationSourceKind>(
                initialValue: selectedKind,
                decoration: const InputDecoration(labelText: 'Jenis aplikasi'),
                items: NotificationSourceKind.values
                    .map(
                      (kind) => DropdownMenuItem(
                        value: kind,
                        child: Text(_sourceKindLabel(kind)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => selectedKind = value);
                  }
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: selectedWalletId,
                decoration: const InputDecoration(labelText: 'Dompet tujuan'),
                items: wallets
                    .map(
                      (wallet) => DropdownMenuItem(
                        value: wallet.id,
                        child: Text(wallet.name),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => selectedWalletId = value),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: selectedWalletId == null
                  ? null
                  : () => Navigator.pop(context, (
                      walletId: selectedWalletId!,
                      kind: selectedKind,
                    )),
              child: const Text('Pilih'),
            ),
          ],
        ),
      ),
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
    required this.installedApps,
    required this.wallets,
    required this.selectedWalletId,
    required this.onChanged,
  });

  final NotificationSource source;
  final List<InstalledNotificationApp> installedApps;
  final List<WalletModel> wallets;
  final int? selectedWalletId;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    InstalledNotificationApp? installedApp;
    for (final packageName in source.packages) {
      for (final app in installedApps) {
        if (app.packageName == packageName) {
          installedApp = app;
          break;
        }
      }
      if (installedApp != null) {
        break;
      }
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _AppIcon(
                  bytes: installedApp?.iconBytes,
                  fallback: source.kind == NotificationSourceKind.bank
                      ? Icons.account_balance_outlined
                      : Icons.account_balance_wallet_outlined,
                ),
                const SizedBox(width: 12),
                Text(
                  source.label,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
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

class _CustomSourceTile extends StatelessWidget {
  const _CustomSourceTile({
    required this.app,
    required this.packageName,
    required this.wallets,
    required this.selectedWalletId,
    required this.sourceKind,
    required this.onChanged,
    required this.onKindChanged,
  });

  final InstalledNotificationApp? app;
  final String packageName;
  final List<WalletModel> wallets;
  final int? selectedWalletId;
  final NotificationSourceKind sourceKind;
  final ValueChanged<int?> onChanged;
  final ValueChanged<NotificationSourceKind> onKindChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _AppIcon(bytes: app?.iconBytes, fallback: Icons.apps_outlined),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(app?.label ?? packageName),
                      Text(
                        packageName,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus sumber',
                  onPressed: () => onChanged(null),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            DropdownButtonFormField<NotificationSourceKind>(
              initialValue: sourceKind,
              decoration: const InputDecoration(labelText: 'Jenis aplikasi'),
              items: NotificationSourceKind.values
                  .map(
                    (kind) => DropdownMenuItem(
                      value: kind,
                      child: Text(_sourceKindLabel(kind)),
                    ),
                  )
                  .toList(),
              onChanged: (kind) {
                if (kind != null) {
                  onKindChanged(kind);
                }
              },
            ),
            DropdownButtonFormField<int>(
              initialValue: selectedWalletId,
              decoration: const InputDecoration(labelText: 'Dompet tujuan'),
              items: wallets
                  .map(
                    (wallet) => DropdownMenuItem(
                      value: wallet.id,
                      child: Text(wallet.name),
                    ),
                  )
                  .toList(),
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _AppIcon extends StatelessWidget {
  const _AppIcon({required this.bytes, required this.fallback});

  final Uint8List? bytes;
  final IconData fallback;

  @override
  Widget build(BuildContext context) {
    if (bytes == null) {
      return Icon(fallback, size: 40);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.memory(
        bytes!,
        width: 40,
        height: 40,
        errorBuilder: (context, error, stackTrace) => Icon(fallback, size: 40),
      ),
    );
  }
}

class _InstalledAppPickerDialog extends StatefulWidget {
  const _InstalledAppPickerDialog({required this.apps});

  final List<InstalledNotificationApp> apps;

  @override
  State<_InstalledAppPickerDialog> createState() =>
      _InstalledAppPickerDialogState();
}

class _InstalledAppPickerDialogState extends State<_InstalledAppPickerDialog> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final apps = widget.apps.where((app) {
      final query = _query.toLowerCase();
      return app.label.toLowerCase().contains(query) ||
          app.packageName.toLowerCase().contains(query);
    }).toList();
    return AlertDialog(
      title: const Text('Pilih aplikasi terpasang'),
      content: SizedBox(
        width: 420,
        height: 480,
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                labelText: 'Cari aplikasi',
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: apps.isEmpty
                  ? const Center(child: Text('Aplikasi tidak ditemukan.'))
                  : ListView.builder(
                      itemCount: apps.length,
                      itemBuilder: (context, index) {
                        final app = apps[index];
                        return ListTile(
                          leading: _AppIcon(
                            bytes: app.iconBytes,
                            fallback: Icons.apps_outlined,
                          ),
                          title: Text(app.label),
                          subtitle: Text(app.packageName),
                          onTap: () => Navigator.pop(context, app),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
      ],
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
            Text(
              candidate.transactionType == 'pendapatan'
                  ? 'Jenis: Pemasukan'
                  : 'Jenis: Pengeluaran',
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

String _sourceKindLabel(NotificationSourceKind kind) {
  return switch (kind) {
    NotificationSourceKind.bank => 'Bank',
    NotificationSourceKind.eWallet => 'E-wallet',
    NotificationSourceKind.custom => 'Aplikasi umum',
  };
}

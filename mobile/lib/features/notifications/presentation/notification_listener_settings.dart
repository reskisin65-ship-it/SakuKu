import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/finance_widgets.dart';
import '../../../core/network/api_client.dart';
import '../../budget/data/budget_controller.dart';
import '../../budget/data/budget_models.dart';
import '../../transactions/data/offline_sync_service.dart';
import '../../wallet/data/wallet_controller.dart';
import '../../wallet/data/wallet_format.dart';
import '../../wallet/data/wallet_models.dart';
import '../data/bank_notification_models.dart';
import '../data/notification_copy.dart';
import '../data/notification_listener_bridge.dart';
import '../data/notification_listener_controller.dart';
import '../data/notification_service.dart';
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
  bool _sourceUpdateInProgress = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSettings());
  }

  Future<void> _loadSettings() async {
    final wallets = context.read<WalletController>();
    final budgets = context.read<BudgetController>();
    final listener = context.read<NotificationListenerController>();
    final notifications = context.read<NotificationService>();
    await Future.wait([
      wallets.load(),
      budgets.loadCategories(),
      budgets.loadIncomeCategories(),
      listener.refreshPermission(),
      notifications.refreshA11NotificationPermission(),
      listener.refreshPending(),
    ]);
    if (!mounted) {
      return;
    }
    await listener.cacheCategoryIds(
      expenseCategoryId: _defaultCategoryId(budgets.categories),
      incomeCategoryId: _defaultCategoryId(budgets.incomeCategories),
    );
    unawaited(
      listener.loadInstalledApps(
        packageNames: {
          for (final source in notificationSourcePresets) ...source.packages,
          ...listener.customSourcePackages,
        }.toList(),
      ),
    );
  }

  int? _defaultCategoryId(List<CategoryModel> categories) {
    for (final category in categories) {
      if (category.name.toLowerCase() == 'lainnya') {
        return category.id;
      }
    }
    for (final category in categories) {
      if (category.isDefault) {
        return category.id;
      }
    }
    return categories.isEmpty ? null : categories.first.id;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(
        context.read<NotificationListenerController>().refreshPermission(),
      );
      unawaited(
        context.read<NotificationListenerController>().refreshPending(),
      );
      unawaited(
        context.read<NotificationService>().refreshA11NotificationPermission(),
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
    return Consumer4<
      NotificationListenerController,
      WalletController,
      BudgetController,
      NotificationService
    >(
      builder: (context, listener, wallets, budgets, notifications, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: ListTile(
                leading: const FinanceIconBadge(
                  icon: Icons.notifications_active_outlined,
                  backgroundColor: AppPalette.lavender,
                ),
                title: const Text('Akses Notifikasi'),
                subtitle: Text(
                  listener.permissionGranted
                      ? 'Izin aktif'
                      : 'Izin belum aktif',
                ),
                trailing: FilledButton.tonal(
                  onPressed: listener.openSettings,
                  child: const Text('Pengaturan'),
                ),
              ),
            ),
            Card(
              child: ListTile(
                leading: FinanceIconBadge(
                  icon: notifications.a11NotificationPermissionGranted
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                  backgroundColor:
                      notifications.a11NotificationPermissionGranted
                      ? AppPalette.mint
                      : AppPalette.peach,
                  foregroundColor:
                      notifications.a11NotificationPermissionGranted
                      ? AppPalette.mintInk
                      : AppPalette.peachInk,
                ),
                title: const Text(NotificationCopy.permissionTitle),
                subtitle: Text(
                  notifications.a11NotificationPermissionGranted
                      ? 'Ya, Edit, dan Tidak tersedia.'
                      : 'Izin mati; antrean di dalam aplikasi tetap tersedia.',
                ),
                trailing: TextButton(
                  onPressed: () =>
                      _requestA11NotificationPermission(context, notifications),
                  child: Text(
                    notifications.a11NotificationPermissionGranted
                        ? 'Aktif'
                        : 'Izinkan',
                  ),
                ),
              ),
            ),
            if (listener.error != null)
              Text(
                listener.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Nyalakan aplikasi keuanganmu. Pembayaran dan dana masuk '
                'dicatat ke dompet dengan nama yang sama.',
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(NotificationCopy.notificationsSetting),
              subtitle: const Text(
                'Tampilkan konfirmasi dan informasi pencatatan.',
              ),
              value: listener.recordingNotificationsEnabled,
              onChanged: listener.setRecordingNotificationsEnabled,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(NotificationCopy.autoRecordSetting),
              subtitle: const Text(
                'Transaksi dan transfer yang terdeteksi langsung dicatat.',
              ),
              value: listener.autoRecordEnabled,
              onChanged: listener.setAutoRecordEnabled,
            ),
            const SizedBox(height: 8),
            const FinanceSectionHeading(title: 'Bank'),
            const SizedBox(height: 6),
            for (final source in notificationSourcePresets.where(
              (source) => source.kind == NotificationSourceKind.bank,
            ))
              NotificationSourcePresetTile(
                source: source,
                installedApps: listener.installedApps,
                enabled: listener.presetEnabled(source.id),
                error: listener.presetError(source.id),
                busy: wallets.mutating || _sourceUpdateInProgress,
                onChanged: (enabled) =>
                    _togglePreset(source, listener, wallets, enabled),
              ),
            const SizedBox(height: 8),
            const FinanceSectionHeading(title: 'E-wallet'),
            const SizedBox(height: 6),
            for (final source in notificationSourcePresets.where(
              (source) => source.kind == NotificationSourceKind.eWallet,
            ))
              NotificationSourcePresetTile(
                source: source,
                installedApps: listener.installedApps,
                enabled: listener.presetEnabled(source.id),
                error: listener.presetError(source.id),
                busy: wallets.mutating || _sourceUpdateInProgress,
                onChanged: (enabled) =>
                    _togglePreset(source, listener, wallets, enabled),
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

  Future<void> _requestA11NotificationPermission(
    BuildContext context,
    NotificationService notifications,
  ) async {
    if (notifications.a11NotificationPermissionGranted) {
      return;
    }
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(NotificationCopy.permissionPromptTitle),
        content: const Text(NotificationCopy.permissionPromptDescription),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Nanti'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );
    if (accepted != true || !context.mounted) {
      return;
    }
    final granted = await notifications.requestA11NotificationPermission();
    if (granted && context.mounted) {
      await context
          .read<NotificationListenerController>()
          .deliverReadyNotifications();
    }
  }

  List<CategoryModel> _categoriesForType(
    BudgetController budgets,
    String transactionType,
  ) {
    return transactionType == 'pendapatan'
        ? budgets.incomeCategories
        : budgets.categories;
  }

  Future<void> _togglePreset(
    NotificationSource source,
    NotificationListenerController listener,
    WalletController wallets,
    bool enabled,
  ) async {
    if (_sourceUpdateInProgress) {
      return;
    }
    setState(() => _sourceUpdateInProgress = true);
    try {
      if (!enabled) {
        await listener.setSourceWallet(source.id, null);
        return;
      }
      final wallet = await wallets.ensureNamedWallet(
        name: source.label,
        type: _walletTypeFor(source.kind),
      );
      if (wallet == null) {
        listener.reportPresetError(
          source.id,
          wallets.error ?? 'Dompet ${source.label} gagal disiapkan.',
        );
        return;
      }
      final activated = await listener.setSourceWallet(source.id, wallet.id);
      if (!activated) {
        listener.reportPresetError(
          source.id,
          listener.error ?? 'Aplikasi ${source.label} gagal diaktifkan.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sourceUpdateInProgress = false);
      }
    }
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
    final configuration = await _pickCustomSourceConfiguration(
      context,
      wallets,
    );
    if (configuration != null && mounted && context.mounted) {
      final walletController = context.read<WalletController>();
      WalletModel? wallet;
      if (configuration.useExisting) {
        for (final item in wallets) {
          if (item.id == configuration.walletId) {
            wallet = item;
            break;
          }
        }
      } else {
        wallet = await walletController.ensureNamedWallet(
          name: app.label,
          type: _walletTypeFor(configuration.kind),
        );
      }
      if (!mounted || !context.mounted) {
        return;
      }
      if (wallet == null) {
        _showMessage(
          context,
          walletController.error ?? 'Dompet ${app.label} gagal disiapkan.',
        );
        return;
      }
      final enabled = await listener.setCustomSource(
        app.packageName,
        wallet.id,
        configuration.kind,
      );
      if (!enabled && mounted && context.mounted) {
        _showMessage(
          context,
          listener.error ?? 'Aplikasi ${app.label} gagal diaktifkan.',
        );
      }
    }
  }

  Future<({int? walletId, NotificationSourceKind kind, bool useExisting})?>
  _pickCustomSourceConfiguration(
    BuildContext context,
    List<WalletModel> wallets,
  ) {
    int? selectedWalletId;
    var selectedKind = NotificationSourceKind.custom;
    var useExistingWallet = false;
    return showDialog<
      ({int? walletId, NotificationSourceKind kind, bool useExisting})
    >(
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
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Hubungkan ke dompet yang sudah ada'),
                value: useExistingWallet,
                onChanged: wallets.isEmpty
                    ? null
                    : (value) => setState(() {
                        useExistingWallet = value;
                        selectedWalletId = value ? wallets.first.id : null;
                      }),
              ),
              if (useExistingWallet)
                DropdownButtonFormField<int>(
                  initialValue: selectedWalletId,
                  decoration: const InputDecoration(
                    labelText: 'Dompet aplikasi',
                  ),
                  items: wallets
                      .map(
                        (wallet) => DropdownMenuItem(
                          value: wallet.id,
                          child: Text(wallet.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setState(() => selectedWalletId = value),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: useExistingWallet && selectedWalletId == null
                  ? null
                  : () => Navigator.pop(context, (
                      walletId: selectedWalletId,
                      kind: selectedKind,
                      useExisting: useExistingWallet,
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
    final categoryId =
        candidate.categoryId ??
        _suggestedCategoryId(categories, candidate.suggestedCategoryName);
    final categoryRequired =
        !candidate.isTransfer || candidate.adminFeeAmount > 0;
    if (walletId == null) {
      _showMessage(context, 'Dompet aplikasi tidak tersedia.');
      return;
    }
    if (categoryRequired && categoryId == null) {
      _showMessage(context, 'Kategori transaksi belum tersedia.');
      return;
    }
    OfflineSubmissionResult result;
    try {
      result = await listener.confirm(
        candidate,
        walletId: walletId,
        categoryId: categoryRequired ? categoryId : null,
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

  String _walletTypeFor(NotificationSourceKind kind) {
    return switch (kind) {
      NotificationSourceKind.bank => 'bank',
      NotificationSourceKind.eWallet => 'e_wallet',
      NotificationSourceKind.custom => 'tunai',
    };
  }
}

class NotificationSourcePresetTile extends StatelessWidget {
  const NotificationSourcePresetTile({
    super.key,
    required this.source,
    required this.installedApps,
    required this.enabled,
    required this.error,
    required this.busy,
    required this.onChanged,
  });

  final NotificationSource source;
  final List<InstalledNotificationApp> installedApps;
  final bool enabled;
  final String? error;
  final bool busy;
  final ValueChanged<bool> onChanged;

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
      child: Column(
        children: [
          SwitchListTile(
            secondary: _PresetLogo(
              source: source,
              iconBytes: installedApp?.iconBytes,
            ),
            title: Text(source.label),
            subtitle: Text(
              enabled ? 'Dompet ${source.label} aktif' : 'Belum dinyalakan',
            ),
            value: enabled,
            onChanged: busy ? null : onChanged,
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: busy ? null : () => onChanged(true),
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
        ],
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
              decoration: const InputDecoration(labelText: 'Dompet aplikasi'),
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

/// Logo sumber pencatatan: ikon asli aplikasi bila terpasang di perangkat,
/// kalau tidak, lencana warna merek dengan nama singkatnya.
class _PresetLogo extends StatelessWidget {
  const _PresetLogo({required this.source, required this.iconBytes});

  final NotificationSource source;
  final Uint8List? iconBytes;

  static const _brands = <String, (Color, String)>{
    'bca': (Color(0xFF0066AE), 'BCA'),
    'bri': (Color(0xFF00529C), 'BRI'),
    'bni': (Color(0xFFF15A23), 'BNI'),
    'mandiri': (Color(0xFF003D79), 'Livin'),
    'seabank': (Color(0xFFFF6B35), 'Sea'),
    'jago': (Color(0xFFFF7A00), 'Jago'),
    'blu': (Color(0xFF00AEEF), 'blu'),
    'permata': (Color(0xFF00A651), 'Permata'),
    'cimb': (Color(0xFFED1C24), 'CIMB'),
    'danamon': (Color(0xFFF58220), 'Danamon'),
    'btn': (Color(0xFF005BAA), 'BTN'),
    'bsi': (Color(0xFF00A39A), 'BSI'),
    'dana': (Color(0xFF108EE9), 'DANA'),
    'ovo': (Color(0xFF4C3494), 'OVO'),
    'gopay': (Color(0xFF00AED6), 'GoPay'),
    'shopeepay': (Color(0xFFEE4D2D), 'Shopee'),
    'linkaja': (Color(0xFFE31E24), 'LinkAja'),
  };

  @override
  Widget build(BuildContext context) {
    if (iconBytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.memory(
          iconBytes!,
          width: 42,
          height: 42,
          errorBuilder: (context, error, stackTrace) => _badge(),
        ),
      );
    }
    return _badge();
  }

  Widget _badge() {
    final brand = _brands[source.id];
    final color = brand?.$1 ?? AppPalette.primary;
    final label = brand?.$2 ?? source.label;
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          maxLines: 1,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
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
    final displayedAmount = candidate.isTransfer
        ? candidate.transferAmount ?? candidate.amount
        : candidate.amount;
    final icon = candidate.isTransfer
        ? Icons.swap_horiz_rounded
        : financeCategoryIcon(candidate.suggestedCategoryName);
    final badgeColor = candidate.transactionType == 'pendapatan'
        ? AppPalette.mint
        : candidate.isTransfer
        ? AppPalette.lavender
        : AppPalette.peach;
    final badgeInk = candidate.transactionType == 'pendapatan'
        ? AppPalette.mintInk
        : candidate.isTransfer
        ? AppPalette.primaryDark
        : AppPalette.peachInk;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Chip(
                label: const Text('Mutasi Terdeteksi Otomatis'),
                backgroundColor: AppPalette.orangeBlock,
                labelStyle: const TextStyle(
                  color: AppPalette.ink,
                  fontWeight: FontWeight.w600,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ),
            Row(
              children: [
                FinanceIconBadge(
                  icon: icon,
                  backgroundColor: badgeColor,
                  foregroundColor: badgeInk,
                  size: 48,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        candidate.sourceName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        candidate.isTransfer
                            ? 'Transfer ${formatRupiah(displayedAmount)}'
                            : formatRupiah(displayedAmount),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(color: AppPalette.ink),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              candidate.isTransfer
                  ? 'Dari ${candidate.sourceName} ke '
                        '${candidate.transferToWalletName ?? 'dompet pasangan'}'
                  : 'Dari ${candidate.sourceName} · '
                        '${candidate.transactionType == 'pendapatan' ? 'Pemasukan' : 'Pengeluaran'}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (candidate.adminFeeAmount > 0)
              Text('Biaya admin: ${formatRupiah(candidate.adminFeeAmount)}'),
            if (candidate.holdUntilMilliseconds != null &&
                candidate.holdUntilMilliseconds! >
                    DateTime.now().millisecondsSinceEpoch)
              const Text('Menunggu kemungkinan pasangan transfer.'),
            if (candidate.merchant != null)
              Text('Merchant / tujuan: ${candidate.merchant}'),
            if (!candidate.isTransfer || candidate.adminFeeAmount > 0) ...[
              Text('Kategori usulan: ${candidate.suggestedCategoryName}'),
              Text(
                categoryId == null
                    ? 'Kategori usulan belum tersedia.'
                    : 'Kategori usulan tersedia.',
              ),
            ],
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed:
                    categoryId == null &&
                        (!candidate.isTransfer || candidate.adminFeeAmount > 0)
                    ? null
                    : onYes,
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Ya'),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppPalette.orangeBlock,
                      foregroundColor: AppPalette.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onNo,
                    icon: const Icon(Icons.close),
                    label: const Text('Tidak'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppPalette.lavenderSoft,
                      foregroundColor: AppPalette.ink,
                    ),
                  ),
                ),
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

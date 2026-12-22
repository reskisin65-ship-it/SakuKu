import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/finance_widgets.dart';
import '../../../core/network/api_client.dart';
import '../../budget/data/budget_controller.dart';
import '../../transactions/data/offline_sync_service.dart';
import '../../wallet/data/wallet_controller.dart';
import '../../wallet/data/wallet_format.dart';
import '../data/bank_notification_models.dart';
import '../data/notification_listener_controller.dart';

class NotificationConfirmationScreen extends StatefulWidget {
  const NotificationConfirmationScreen({
    super.key,
    required this.candidate,
    required this.initialWalletId,
    required this.initialCategoryId,
  });

  final BankNotificationCandidate candidate;
  final int? initialWalletId;
  final int? initialCategoryId;

  @override
  State<NotificationConfirmationScreen> createState() =>
      _NotificationConfirmationScreenState();
}

class _NotificationConfirmationScreenState
    extends State<NotificationConfirmationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _merchantController = TextEditingController();
  late int? _walletId;
  late int? _categoryId;
  late DateTime _transactionDate;
  late String _transactionType;
  int? _transferWalletId;

  @override
  void initState() {
    super.initState();
    _amountController.text =
        (widget.candidate.transferAmount ?? widget.candidate.amount)
            .toStringAsFixed(0);
    _merchantController.text = widget.candidate.merchant ?? '';
    _walletId = widget.initialWalletId;
    _categoryId = widget.initialCategoryId;
    _transactionDate = widget.candidate.transactionDate;
    _transactionType = widget.candidate.transactionType;
    _transferWalletId = widget.candidate.transferToWalletId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WalletController>().load();
      context.read<BudgetController>().loadCategories();
      context.read<BudgetController>().loadIncomeCategories();
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _merchantController.dispose();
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
        final categories = _transactionType == 'pendapatan'
            ? budgets.incomeCategories
            : budgets.categories;
        final feeCategoryRequired =
            _transactionType == 'transfer' &&
            widget.candidate.adminFeeAmount > 0;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              _transactionType == 'transfer'
                  ? 'Konfirmasi transfer'
                  : _transactionType == 'pendapatan'
                  ? 'Konfirmasi pemasukan'
                  : 'Konfirmasi pengeluaran',
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _CandidateSummary(candidate: widget.candidate),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: _transactionType,
                        decoration: const InputDecoration(labelText: 'Jenis'),
                        items: const [
                          DropdownMenuItem(
                            value: 'pengeluaran',
                            child: Text('Pengeluaran'),
                          ),
                          DropdownMenuItem(
                            value: 'pendapatan',
                            child: Text('Pemasukan'),
                          ),
                          DropdownMenuItem(
                            value: 'transfer',
                            child: Text('Transfer antar dompet'),
                          ),
                        ],
                        onChanged: (type) {
                          if (type == null) {
                            return;
                          }
                          setState(() {
                            if (_transactionType == 'transfer' &&
                                type != 'transfer' &&
                                widget.candidate.isTransfer) {
                              _amountController.text = widget.candidate.amount
                                  .toStringAsFixed(0);
                            } else if (type == 'transfer' &&
                                widget.candidate.isTransfer) {
                              _amountController.text =
                                  (widget.candidate.transferAmount ??
                                          widget.candidate.amount)
                                      .toStringAsFixed(0);
                            }
                            if (type != 'transfer' &&
                                type != _transactionType) {
                              _categoryId = null;
                            }
                            _transactionType = type;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Nominal',
                          prefixText: 'Rp ',
                        ),
                        validator: (value) {
                          final amount = _parseAmount(value);
                          if (amount == null || amount <= 0) {
                            return 'Nominal tidak valid.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _merchantController,
                        decoration: const InputDecoration(
                          labelText: 'Merchant / tujuan',
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: _walletId,
                        decoration: const InputDecoration(
                          labelText: 'Dompet sumber',
                        ),
                        items: wallets.wallets
                            .map(
                              (wallet) => DropdownMenuItem(
                                value: wallet.id,
                                child: Text(wallet.name),
                              ),
                            )
                            .toList(),
                        validator: (value) =>
                            value == null ? 'Pilih dompet.' : null,
                        onChanged: (value) => setState(() {
                          _walletId = value;
                          if (_transferWalletId == value) {
                            _transferWalletId = null;
                          }
                        }),
                      ),
                      if (_transactionType == 'transfer') ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          initialValue: _transferWalletId,
                          decoration: const InputDecoration(
                            labelText: 'Dompet pasangan',
                          ),
                          items: wallets.wallets
                              .where(
                                (wallet) =>
                                    !wallet.isArchived &&
                                    wallet.id != _walletId,
                              )
                              .map(
                                (wallet) => DropdownMenuItem(
                                  value: wallet.id,
                                  child: Text(wallet.name),
                                ),
                              )
                              .toList(),
                          validator: (value) =>
                              value == null ? 'Pilih dompet pasangan.' : null,
                          onChanged: (value) =>
                              setState(() => _transferWalletId = value),
                        ),
                        if (widget.candidate.adminFeeAmount > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'Biaya admin ${formatRupiah(widget.candidate.adminFeeAmount)} '
                              'dicatat sebagai pengeluaran dari dompet sumber.',
                            ),
                          ),
                      ],
                      const SizedBox(height: 12),
                      if (_transactionType != 'transfer' || feeCategoryRequired)
                        DropdownButtonFormField<int>(
                          initialValue:
                              categories.any(
                                (category) => category.id == _categoryId,
                              )
                              ? _categoryId
                              : null,
                          decoration: InputDecoration(
                            labelText: feeCategoryRequired
                                ? 'Kategori biaya admin'
                                : 'Kategori',
                          ),
                          items: categories
                              .where(
                                (category) =>
                                    category.type ==
                                    (_transactionType == 'pendapatan'
                                        ? 'pendapatan'
                                        : 'pengeluaran'),
                              )
                              .map(
                                (category) => DropdownMenuItem(
                                  value: category.id,
                                  child: Text(category.name),
                                ),
                              )
                              .toList(),
                          validator: (value) =>
                              value == null ? 'Pilih kategori.' : null,
                          onChanged: (value) =>
                              setState(() => _categoryId = value),
                        ),
                      const SizedBox(height: 12),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.calendar_today_outlined),
                        title: const Text('Waktu transaksi'),
                        subtitle: Text(_transactionDate.toLocal().toString()),
                        onTap: _pickDate,
                      ),
                      if (listener.error != null)
                        Text(
                          listener.error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: () => _save(context, listener),
                        child: const Text('Simpan transaksi'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _transactionDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (date != null && mounted) {
      setState(() {
        _transactionDate = DateTime(
          date.year,
          date.month,
          date.day,
          _transactionDate.hour,
          _transactionDate.minute,
        );
      });
    }
  }

  Future<void> _save(
    BuildContext context,
    NotificationListenerController listener,
  ) async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final walletId = _walletId;
    final categoryId = _categoryId;
    final categoryRequired =
        _transactionType != 'transfer' || widget.candidate.adminFeeAmount > 0;
    if (walletId == null ||
        (categoryRequired && categoryId == null) ||
        (_transactionType == 'transfer' && _transferWalletId == null)) {
      return;
    }
    OfflineSubmissionResult result;
    try {
      result = await listener.confirm(
        widget.candidate,
        walletId: walletId,
        categoryId: categoryRequired ? categoryId : null,
        amount: _parseAmount(_amountController.text),
        merchant: _merchantController.text.trim().isEmpty
            ? null
            : _merchantController.text.trim(),
        transactionDate: _transactionDate,
        transactionType: _transactionType,
        transferToWalletId: _transferWalletId,
      );
    } on ApiException {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(listener.error ?? 'Transaksi ditolak.')),
        );
      }
      return;
    } on StateError {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(listener.error ?? 'Sesi tidak tersedia.')),
        );
      }
      return;
    }
    if (!context.mounted) {
      return;
    }
    if (result.status == OfflineSubmissionStatus.synced ||
        result.status == OfflineSubmissionStatus.queued) {
      Navigator.pop(context);
    }
  }

  double? _parseAmount(String? value) {
    if (value == null) {
      return null;
    }
    return double.tryParse(value.replaceAll('.', '').replaceAll(',', '.'));
  }
}

class _CandidateSummary extends StatelessWidget {
  const _CandidateSummary({required this.candidate});

  final BankNotificationCandidate candidate;

  @override
  Widget build(BuildContext context) {
    final icon = candidate.isTransfer
        ? Icons.swap_horiz_rounded
        : candidate.transactionType == 'pendapatan'
        ? Icons.south_west_rounded
        : Icons.north_east_rounded;
    final amount = candidate.transferAmount ?? candidate.amount;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.lavenderSoft,
        borderRadius: BorderRadius.circular(AppRadius.medium),
      ),
      child: Row(
        children: [
          FinanceIconBadge(
            icon: icon,
            size: 52,
            iconSize: 27,
            backgroundColor: candidate.transactionType == 'pendapatan'
                ? AppPalette.mint
                : AppPalette.lavender,
            foregroundColor: candidate.transactionType == 'pendapatan'
                ? AppPalette.mintInk
                : AppPalette.primaryDark,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  candidate.isTransfer
                      ? 'Transfer terdeteksi'
                      : candidate.transactionType == 'pendapatan'
                      ? 'Pemasukan terdeteksi'
                      : 'Pengeluaran terdeteksi',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 3),
                Text(
                  candidate.isTransfer && candidate.transferToWalletName != null
                      ? '${candidate.sourceName} ke '
                            '${candidate.transferToWalletName}'
                      : 'Dari ${candidate.sourceName}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  formatRupiah(amount),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (candidate.adminFeeAmount > 0)
                  Text(
                    'Biaya admin ${formatRupiah(candidate.adminFeeAmount)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../budget/data/budget_controller.dart';
import '../../../core/network/api_client.dart';
import '../../transactions/data/offline_sync_service.dart';
import '../../wallet/data/wallet_controller.dart';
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

  @override
  void initState() {
    super.initState();
    _amountController.text = widget.candidate.amount.toStringAsFixed(0);
    _merchantController.text = widget.candidate.merchant ?? '';
    _walletId = widget.initialWalletId;
    _categoryId = widget.initialCategoryId;
    _transactionDate = widget.candidate.transactionDate;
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
        final categories = widget.candidate.transactionType == 'pendapatan'
            ? budgets.incomeCategories
            : budgets.categories;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              widget.candidate.transactionType == 'pendapatan'
                  ? 'Konfirmasi pemasukan'
                  : 'Konfirmasi pengeluaran',
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Dari ${widget.candidate.sourceName}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    decoration: const InputDecoration(labelText: 'Nominal'),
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
                    decoration: const InputDecoration(labelText: 'Dompet'),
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
                    onChanged: (value) => setState(() => _walletId = value),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: _categoryId,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items: categories
                        .where(
                          (category) =>
                              category.type == widget.candidate.transactionType,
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
                    onChanged: (value) => setState(() => _categoryId = value),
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
    if (walletId == null || categoryId == null) {
      return;
    }
    OfflineSubmissionResult result;
    try {
      result = await listener.confirm(
        widget.candidate,
        walletId: walletId,
        categoryId: categoryId,
        amount: _parseAmount(_amountController.text),
        merchant: _merchantController.text.trim().isEmpty
            ? null
            : _merchantController.text.trim(),
        transactionDate: _transactionDate,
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

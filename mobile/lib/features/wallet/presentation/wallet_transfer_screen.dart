import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/finance_widgets.dart';
import '../../security/data/balance_visibility_controller.dart';
import '../data/wallet_controller.dart';
import '../data/wallet_format.dart';
import '../data/wallet_validators.dart';

class WalletTransferScreen extends StatefulWidget {
  const WalletTransferScreen({super.key});

  @override
  State<WalletTransferScreen> createState() => _WalletTransferScreenState();
}

class _WalletTransferScreenState extends State<WalletTransferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  int? _fromWalletId;
  int? _toWalletId;
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final balanceHidden = context.watch<BalanceVisibilityController>().hidden;
    return Scaffold(
      appBar: AppBar(title: const Text('Transfer')),
      body: Consumer<WalletController>(
        builder: (context, controller, _) {
          final wallets = controller.wallets
              .where((wallet) => !wallet.isArchived)
              .toList();

          if (wallets.length < 2) {
            return const Center(
              child: FinanceEmptyState(
                icon: Icons.swap_horiz_rounded,
                title: 'Belum dapat melakukan transfer.',
                description:
                    'Minimal dua dompet aktif diperlukan untuk transfer.',
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(
                        child: FinanceIconBadge(
                          icon: Icons.swap_horiz_rounded,
                          size: 62,
                          iconSize: 32,
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        initialValue: _fromWalletId,
                        decoration: const InputDecoration(
                          labelText: 'Dompet asal',
                        ),
                        items: wallets
                            .map(
                              (wallet) => DropdownMenuItem(
                                value: wallet.id,
                                child: Text(
                                  '${wallet.name} · ${balanceHidden ? hiddenBalance : formatRupiah(wallet.balance)}',
                                ),
                              ),
                            )
                            .toList(),
                        validator: (_) => WalletValidators.walletPair(
                          _fromWalletId,
                          _toWalletId,
                        ),
                        onChanged: (value) =>
                            setState(() => _fromWalletId = value),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        initialValue: _toWalletId,
                        decoration: const InputDecoration(
                          labelText: 'Dompet tujuan',
                        ),
                        items: wallets
                            .map(
                              (wallet) => DropdownMenuItem(
                                value: wallet.id,
                                child: Text(
                                  '${wallet.name} · ${balanceHidden ? hiddenBalance : formatRupiah(wallet.balance)}',
                                ),
                              ),
                            )
                            .toList(),
                        validator: (_) => WalletValidators.walletPair(
                          _fromWalletId,
                          _toWalletId,
                        ),
                        onChanged: (value) =>
                            setState(() => _toWalletId = value),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(labelText: 'Nominal'),
                        validator: WalletValidators.positiveAmount,
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final date = await showDatePicker(
                            context: context,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                            initialDate: _date,
                          );
                          if (date != null) {
                            setState(() => _date = date);
                          }
                        },
                        icon: const Icon(Icons.calendar_today),
                        label: Text(
                          '${_date.day.toString().padLeft(2, '0')}-'
                          '${_date.month.toString().padLeft(2, '0')}-'
                          '${_date.year}',
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _noteController,
                        maxLines: 3,
                        decoration: const InputDecoration(labelText: 'Catatan'),
                      ),
                      const SizedBox(height: 24),
                      if (controller.error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Text(
                            controller.error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      FilledButton(
                        onPressed: controller.mutating
                            ? null
                            : () => _submit(context),
                        child: controller.mutating
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Transfer'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _submit(BuildContext context) async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final controller = context.read<WalletController>();
    final result = await controller.transfer({
      'from_wallet_id': _fromWalletId,
      'to_wallet_id': _toWalletId,
      'amount': double.parse(_amountController.text.replaceAll(',', '.')),
      'transaction_date': _date.toIso8601String(),
      'note': _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
    });

    if (result != null && context.mounted) {
      final balanceHidden = context.read<BalanceVisibilityController>().hidden;
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Transfer berhasil'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Dompet asal: ${balanceHidden ? hiddenBalance : formatRupiah(result.fromWallet.balance)}',
              ),
              const SizedBox(height: 8),
              Text(
                'Dompet tujuan: ${balanceHidden ? hiddenBalance : formatRupiah(result.toWallet.balance)}',
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
      if (context.mounted) {
        Navigator.pop(context);
      }
    }
  }
}

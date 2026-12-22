import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/finance_widgets.dart';
import '../../security/data/balance_visibility_controller.dart';
import '../data/wallet_controller.dart';
import '../data/wallet_format.dart';
import '../data/wallet_models.dart';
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
      appBar: const FinanceAppBar(
        title: 'Transfer Antar Dompet',
        showBackButton: true,
      ),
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
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _walletSelector(
                    context,
                    wallets,
                    hidden: balanceHidden,
                    source: true,
                  ),
                  const SizedBox(height: 28),
                  Center(
                    child: Transform.translate(
                      offset: const Offset(0, -42),
                      child: const FinanceIconBadge(
                        icon: Icons.arrow_downward_rounded,
                        size: 42,
                        iconSize: 22,
                        backgroundColor: AppPalette.darkInk,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                  Transform.translate(
                    offset: const Offset(0, -42),
                    child: _walletSelector(
                      context,
                      wallets,
                      hidden: balanceHidden,
                      source: false,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppPalette.pinkBlock,
                      borderRadius: BorderRadius.circular(AppRadius.extraLarge),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nominal Transfer',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        TextFormField(
                          controller: _amountController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(
                                fontSize: 32,
                                height: 36 / 32,
                                letterSpacing: -0.5,
                                color: AppPalette.ink,
                              ),
                          decoration: const InputDecoration(
                            prefixText: 'Rp ',
                            filled: false,
                            contentPadding: EdgeInsets.zero,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            errorBorder: InputBorder.none,
                            focusedErrorBorder: InputBorder.none,
                          ),
                          validator: WalletValidators.positiveAmount,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Catatan',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      TextButton.icon(
                        onPressed: () => _pickDate(context),
                        icon: const Icon(
                          Icons.calendar_today_rounded,
                          size: 16,
                        ),
                        label: Text(
                          '${_date.day.toString().padLeft(2, '0')}-'
                          '${_date.month.toString().padLeft(2, '0')}-'
                          '${_date.year}',
                        ),
                      ),
                    ],
                  ),
                  TextFormField(
                    controller: _noteController,
                    maxLines: 1,
                    decoration: const InputDecoration(
                      hintText: 'Tambahkan catatan transfer',
                    ),
                  ),
                  if (controller.error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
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
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Consumer<WalletController>(
          builder: (context, controller, _) {
            final activeWalletCount = controller.wallets
                .where((wallet) => !wallet.isArchived)
                .length;
            if (activeWalletCount < 2) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: controller.mutating
                      ? null
                      : () => _submit(context),
                  icon: controller.mutating
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.swap_horiz_rounded),
                  label: const Text('Transfer'),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _walletSelector(
    BuildContext context,
    List<WalletModel> wallets, {
    required bool hidden,
    required bool source,
  }) {
    final walletId = source ? _fromWalletId : _toWalletId;
    WalletModel? selectedWallet;
    for (final wallet in wallets) {
      if (wallet.id == walletId) {
        selectedWallet = wallet;
        break;
      }
    }
    final background = source ? AppPalette.tealBlock : AppPalette.lavender;
    final foreground = source ? Colors.white : AppPalette.ink;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.extraLarge),
      ),
      child: Row(
        children: [
          FinanceIconBadge(
            icon: selectedWallet == null
                ? Icons.account_balance_wallet_outlined
                : financeWalletIcon(selectedWallet.name, selectedWallet.type),
            backgroundColor: Colors.white,
            foregroundColor: AppPalette.ink,
            size: 44,
            iconSize: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  source ? 'Dari Dompet' : 'Ke Dompet',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: foreground.withValues(alpha: 0.85)),
                ),
                DropdownButtonFormField<int>(
                  initialValue: walletId,
                  decoration: const InputDecoration(
                    isDense: true,
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                  hint: Text(
                    'Pilih dompet',
                    style: TextStyle(color: foreground),
                  ),
                  iconEnabledColor: foreground,
                  dropdownColor: background,
                  style: TextStyle(
                    color: foreground,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                  items: wallets
                      .map(
                        (wallet) => DropdownMenuItem(
                          value: wallet.id,
                          child: Text(wallet.name),
                        ),
                      )
                      .toList(),
                  validator: (_) =>
                      WalletValidators.walletPair(_fromWalletId, _toWalletId),
                  onChanged: (value) => setState(
                    () => source ? _fromWalletId = value : _toWalletId = value,
                  ),
                ),
              ],
            ),
          ),
          if (selectedWallet != null) ...[
            const SizedBox(width: 6),
            Text(
              hidden ? hiddenBalance : formatRupiah(selectedWallet.balance),
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: foreground, fontWeight: FontWeight.w700),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDate: _date,
    );
    if (date != null) {
      setState(() => _date = date);
    }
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

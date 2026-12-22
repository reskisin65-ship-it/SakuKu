import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/finance_widgets.dart';
import '../data/wallet_controller.dart';
import '../data/wallet_models.dart';
import '../data/wallet_validators.dart';

class WalletFormScreen extends StatefulWidget {
  const WalletFormScreen({super.key, this.wallet});

  final WalletModel? wallet;

  @override
  State<WalletFormScreen> createState() => _WalletFormScreenState();
}

class _WalletFormScreenState extends State<WalletFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _initialBalanceController = TextEditingController();
  final _iconController = TextEditingController();
  final _colorController = TextEditingController();
  String _type = 'tunai';

  @override
  void initState() {
    super.initState();
    final wallet = widget.wallet;
    if (wallet != null) {
      _nameController.text = wallet.name;
      _initialBalanceController.text = wallet.initialBalance.toStringAsFixed(0);
      _iconController.text = wallet.icon ?? '';
      _colorController.text = wallet.color ?? '';
      _type = wallet.type;
    } else {
      _initialBalanceController.text = '0';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _initialBalanceController.dispose();
    _iconController.dispose();
    _colorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.wallet != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Ubah Dompet' : 'Tambah Dompet')),
      body: Consumer<WalletController>(
        builder: (context, controller, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                FinanceIconBadge(
                  icon: isEdit
                      ? Icons.account_balance_wallet_rounded
                      : Icons.add_card_rounded,
                  size: 64,
                  iconSize: 30,
                ),
                const SizedBox(height: 10),
                Text(
                  isEdit ? 'Perbarui detail dompet' : 'Buat dompet baru',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _nameController,
                            decoration: InputDecoration(
                              labelText: 'Nama dompet',
                              errorText: _fieldError(controller, 'name'),
                            ),
                            validator: WalletValidators.name,
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            initialValue: _type,
                            decoration: InputDecoration(
                              labelText: 'Jenis',
                              errorText: _fieldError(controller, 'type'),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'tunai',
                                child: Text('Tunai'),
                              ),
                              DropdownMenuItem(
                                value: 'bank',
                                child: Text('Bank'),
                              ),
                              DropdownMenuItem(
                                value: 'e_wallet',
                                child: Text('E-Wallet'),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _type = value);
                              }
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _initialBalanceController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Saldo awal',
                              helperText: isEdit
                                  ? 'Saldo awal terkunci setelah dompet memiliki transaksi.'
                                  : null,
                              errorText: _fieldError(
                                controller,
                                'initial_balance',
                              ),
                            ),
                            validator: WalletValidators.nonNegativeAmount,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _iconController,
                            decoration: InputDecoration(
                              labelText: 'Ikon (opsional)',
                              errorText: _fieldError(controller, 'icon'),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _colorController,
                            decoration: InputDecoration(
                              labelText: 'Warna (opsional)',
                              errorText: _fieldError(controller, 'color'),
                            ),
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
                                : () => _save(context),
                            child: controller.mutating
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    isEdit
                                        ? 'Simpan Perubahan'
                                        : 'Tambah Dompet',
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _save(BuildContext context) async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final body = <String, dynamic>{
      'name': _nameController.text.trim(),
      'type': _type,
      'initial_balance': double.parse(
        _initialBalanceController.text.replaceAll(',', '.'),
      ),
      'icon': _iconController.text.trim().isEmpty
          ? null
          : _iconController.text.trim(),
      'color': _colorController.text.trim().isEmpty
          ? null
          : _colorController.text.trim(),
    };

    final controller = context.read<WalletController>();
    final success = widget.wallet == null
        ? await controller.create(body)
        : await controller.update(widget.wallet!.id, body);

    if (success && context.mounted) {
      Navigator.pop(context);
    }
  }

  String? _fieldError(WalletController controller, String field) {
    final messages = controller.fieldErrors[field];
    return messages == null || messages.isEmpty ? null : messages.first;
  }
}

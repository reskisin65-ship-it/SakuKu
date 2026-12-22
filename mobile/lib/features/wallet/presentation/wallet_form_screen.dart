import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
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
      appBar: FinanceAppBar(
        title: isEdit ? 'Edit Dompet' : 'Tambah Dompet',
        showBackButton: true,
      ),
      body: Consumer<WalletController>(
        builder: (context, controller, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: _selectedCardColor,
                      borderRadius: BorderRadius.circular(AppRadius.extraLarge),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isEdit ? 'Saldo Saat Ini' : 'Saldo Awal',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: _selectedCardForeground),
                        ),
                        TextFormField(
                          controller: _initialBalanceController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(
                                fontSize: 32,
                                height: 36 / 32,
                                letterSpacing: -0.5,
                                color: _selectedCardForeground,
                              ),
                          cursorColor: _selectedCardForeground,
                          decoration: InputDecoration(
                            prefixText: 'Rp ',
                            prefixStyle: Theme.of(context)
                                .textTheme
                                .displaySmall
                                ?.copyWith(
                                  fontSize: 24,
                                  color: _selectedCardForeground,
                                ),
                            filled: false,
                            contentPadding: EdgeInsets.zero,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            errorBorder: InputBorder.none,
                            focusedErrorBorder: InputBorder.none,
                            errorStyle: TextStyle(
                              color: _selectedCardForeground,
                            ),
                            helperText: isEdit
                                ? 'Saldo awal terkunci setelah dompet memiliki transaksi.'
                                : null,
                            helperStyle: TextStyle(
                              color: _selectedCardForeground.withValues(
                                alpha: 0.85,
                              ),
                            ),
                          ),
                          validator: WalletValidators.nonNegativeAmount,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: 'Nama Dompet',
                      errorText: _fieldError(controller, 'name'),
                    ),
                    validator: WalletValidators.name,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Jenis Dompet',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final option in const [
                        ('tunai', 'Tunai', Icons.payments_outlined),
                        ('bank', 'Bank', Icons.account_balance_outlined),
                        (
                          'e_wallet',
                          'E-Wallet',
                          Icons.account_balance_wallet_outlined,
                        ),
                      ])
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _WalletTypeButton(
                              label: option.$2,
                              icon: option.$3,
                              selected: _type == option.$1,
                              onPressed: () =>
                                  setState(() => _type = option.$1),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (_fieldError(controller, 'type') case final error?)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        error,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  Text(
                    'Warna Kartu',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppRadius.xLarge),
                      border: Border.all(color: AppPalette.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final color in const [
                          ('#237463', AppPalette.tealBlock),
                          ('#F25C84', AppPalette.pinkBlock),
                          ('#F5A623', AppPalette.orangeBlock),
                          ('#9085E8', AppPalette.lavender),
                          ('#1C1E24', AppPalette.darkInk),
                        ])
                          _WalletColorButton(
                            color: color.$2,
                            selected:
                                _colorController.text == color.$1 ||
                                (_colorController.text.isEmpty &&
                                    color.$1 == '#237463'),
                            onPressed: () => setState(
                              () => _colorController.text = color.$1,
                            ),
                          ),
                      ],
                    ),
                  ),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: const Text('Pengaturan tampilan lanjutan'),
                    children: [
                      TextFormField(
                        controller: _iconController,
                        decoration: InputDecoration(
                          labelText: 'Ikon (opsional)',
                          errorText: _fieldError(controller, 'icon'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _colorController,
                        decoration: InputDecoration(
                          labelText: 'Kode warna kustom',
                          errorText: _fieldError(controller, 'color'),
                        ),
                      ),
                    ],
                  ),
                  if (controller.error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16, top: 8),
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
      bottomNavigationBar: Consumer<WalletController>(
        builder: (context, controller, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: controller.mutating ? null : () => _save(context),
                icon: controller.mutating
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_rounded),
                label: Text(isEdit ? 'Simpan Perubahan' : 'Simpan Dompet'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color get _selectedCardColor {
    final hex = _colorController.text.replaceFirst('#', '');
    final parsed = hex.length == 6 ? int.tryParse(hex, radix: 16) : null;
    return parsed == null ? AppPalette.tealBlock : Color(0xFF000000 | parsed);
  }

  Color get _selectedCardForeground =>
      _selectedCardColor.computeLuminance() > 0.55
      ? AppPalette.ink
      : Colors.white;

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

class _WalletTypeButton extends StatelessWidget {
  const _WalletTypeButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16),
        const SizedBox(width: 4),
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
    final style = selected
        ? FilledButton.styleFrom(
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          )
        : OutlinedButton.styleFrom(
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            foregroundColor: AppPalette.ink,
            backgroundColor: Colors.white,
          );
    return selected
        ? FilledButton(onPressed: onPressed, style: style, child: content)
        : OutlinedButton(onPressed: onPressed, style: style, child: content);
  }
}

class _WalletColorButton extends StatelessWidget {
  const _WalletColorButton({
    required this.color,
    required this.selected,
    required this.onPressed,
  });

  final Color color;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return InkResponse(
      onTap: onPressed,
      customBorder: const CircleBorder(),
      child: Container(
        width: 48,
        height: 48,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: selected
              ? Border.all(color: AppPalette.darkInk, width: 2)
              : null,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: selected
                ? Border.all(color: Colors.white, width: 1.5)
                : null,
          ),
          child: selected
              ? Icon(
                  Icons.check_rounded,
                  size: 21,
                  color: color.computeLuminance() > 0.55
                      ? AppPalette.ink
                      : Colors.white,
                )
              : null,
        ),
      ),
    );
  }
}

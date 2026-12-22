import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/finance_widgets.dart';

Future<String?> showPinDialog(
  BuildContext context, {
  required String title,
  required String subtitle,
}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _PinDialog(title: title, subtitle: subtitle),
  );
}

Future<String?> showPinSetupDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _PinSetupDialog(),
  );
}

class _PinDialog extends StatefulWidget {
  const _PinDialog({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  String _pin = '';
  String? _error;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            Text(widget.subtitle, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FinancePinDots(filledCount: _pin.length),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 18),
            FinancePinKeypad(onDigit: _appendDigit, onBackspace: _removeDigit),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: _submit,
                    child: const Text('Lanjut'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _appendDigit(String digit) {
    if (_pin.length == 6) {
      return;
    }
    setState(() {
      _pin += digit;
      _error = null;
    });
  }

  void _removeDigit() {
    if (_pin.isEmpty) {
      return;
    }
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = null;
    });
  }

  void _submit() {
    if (!_isValidPin(_pin)) {
      setState(() => _error = 'Masukkan 6 digit.');
      return;
    }
    Navigator.pop(context, _pin);
  }
}

class _PinSetupDialog extends StatefulWidget {
  const _PinSetupDialog();

  @override
  State<_PinSetupDialog> createState() => _PinSetupDialogState();
}

class _PinSetupDialogState extends State<_PinSetupDialog> {
  String _pin = '';
  String? _firstPin;
  String? _error;

  bool get _confirming => _firstPin != null;

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      child: Scaffold(
        backgroundColor: AppPalette.canvas,
        appBar: const FinanceAppBar(title: 'Buat PIN', showBackButton: true),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              ClipPath(
                clipper: FinanceWaveClipper(),
                child: Container(
                  width: double.infinity,
                  color: AppPalette.tealBlock,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.extraLarge,
                                ),
                              ),
                              child: Text(
                                _confirming
                                    ? 'Langkah 2 dari 2'
                                    : 'Langkah 1 dari 2',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _confirming
                                  ? 'Konfirmasi PIN 6 digit'
                                  : 'Buat PIN 6 digit',
                              style: Theme.of(context).textTheme.headlineMedium
                                  ?.copyWith(color: Colors.white),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _confirming
                                  ? 'Masukkan ulang PIN baru yang sama.'
                                  : 'Pilih PIN untuk melindungi akunmu.',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      const FinanceIconBadge(
                        icon: Icons.pin_outlined,
                        backgroundColor: AppPalette.orangeBlock,
                        foregroundColor: AppPalette.ink,
                        size: 52,
                        iconSize: 25,
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _PinStepPill(
                              label: '1. Buat PIN 6 digit',
                              active: !_confirming,
                              complete: _confirming,
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Icon(Icons.arrow_forward_rounded, size: 18),
                          ),
                          Expanded(
                            child: _PinStepPill(
                              label: '2. Konfirmasi PIN',
                              active: _confirming,
                              complete: false,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      FinancePinDots(filledCount: _pin.length),
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      FinancePinKeypad(
                        onDigit: _appendDigit,
                        onBackspace: _removeDigit,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Batal'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton(
                              onPressed: _submit,
                              child: Text(_confirming ? 'Simpan' : 'Lanjut'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _appendDigit(String digit) {
    if (_pin.length == 6) {
      return;
    }
    setState(() {
      _pin += digit;
      _error = null;
    });
  }

  void _removeDigit() {
    if (_pin.isEmpty) {
      return;
    }
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = null;
    });
  }

  void _submit() {
    if (!_isValidPin(_pin)) {
      setState(() => _error = 'Masukkan 6 digit.');
      return;
    }
    if (!_confirming) {
      setState(() {
        _firstPin = _pin;
        _pin = '';
        _error = null;
      });
      return;
    }
    if (_pin != _firstPin) {
      setState(() {
        _pin = '';
        _error = 'PIN tidak sama. Coba ulangi.';
      });
      return;
    }
    Navigator.pop(context, _pin);
  }
}

class _PinStepPill extends StatelessWidget {
  const _PinStepPill({
    required this.label,
    required this.active,
    required this.complete,
  });

  final String label;
  final bool active;
  final bool complete;

  @override
  Widget build(BuildContext context) {
    final background = active
        ? AppPalette.darkInk
        : complete
        ? AppPalette.lavender
        : AppPalette.surfaceHigh;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.extraLarge),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: active ? Colors.white : AppPalette.ink),
      ),
    );
  }
}

bool _isValidPin(String value) => RegExp(r'^\d{6}$').hasMatch(value);

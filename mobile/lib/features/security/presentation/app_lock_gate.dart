import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/finance_widgets.dart';
import '../../auth/data/auth_controller.dart';
import '../../auth/presentation/auth_gate.dart';
import '../data/app_lock_controller.dart';

class AppLockGate extends StatelessWidget {
  const AppLockGate({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<AuthController, AppLockController>(
      builder: (context, auth, appLock, _) {
        if (!appLock.initialized) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (auth.user == null) {
          return const AuthGate();
        }
        if (appLock.enabled && !appLock.unlocked) {
          return _AppLockScreen(appLock: appLock, auth: auth);
        }
        return const AuthGate();
      },
    );
  }
}

class _AppLockScreen extends StatefulWidget {
  const _AppLockScreen({required this.appLock, required this.auth});

  final AppLockController appLock;
  final AuthController auth;

  @override
  State<_AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<_AppLockScreen> {
  String _pin = '';
  String? _message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: Column(
          children: [
            ClipPath(
              clipper: FinanceWaveClipper(),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
                color: AppPalette.lavender,
                child: Column(
                  children: [
                    const FinanceIconBadge(
                      icon: Icons.shield_outlined,
                      backgroundColor: AppPalette.darkInk,
                      foregroundColor: Colors.white,
                      size: 64,
                      iconSize: 30,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Masukkan PIN',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Buka kunci SakuKu untuk melanjutkan',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        FinancePinDots(filledCount: _pin.length),
                        if (_message != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _message!,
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
                          leadingAction:
                              widget.appLock.biometricEnabled &&
                                  widget.appLock.biometricAvailable
                              ? IconButton(
                                  tooltip: 'Gunakan biometrik',
                                  onPressed: _authenticateBiometric,
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppPalette.tealBlock,
                                    foregroundColor: Colors.white,
                                    shape: const StadiumBorder(),
                                  ),
                                  icon: const Icon(Icons.fingerprint_rounded),
                                )
                              : const SizedBox.shrink(),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: _forgotPin,
                          child: const Text('Lupa PIN? Keluar dan masuk lagi'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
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
    final value = '$_pin$digit';
    setState(() {
      _pin = value;
      _message = null;
    });
    if (value.length == 6) {
      _verifyPin(value);
    }
  }

  void _removeDigit() {
    if (_pin.isEmpty) {
      return;
    }
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _message = null;
    });
  }

  Future<void> _verifyPin(String pin) async {
    final result = await widget.appLock.verifyPin(pin);
    if (!mounted) {
      return;
    }
    setState(() {
      _pin = '';
      _message = switch (result) {
        PinVerificationResult.success => null,
        PinVerificationResult.invalid => 'PIN salah.',
        PinVerificationResult.cooldown =>
          'Terlalu banyak percobaan. Tunggu sebelum mencoba lagi.',
      };
    });
  }

  Future<void> _authenticateBiometric() async {
    final success = await widget.appLock.authenticateBiometric();
    if (!mounted) {
      return;
    }
    if (!success) {
      setState(() {
        _message =
            widget.appLock.biometricError ?? 'Biometrik gagal atau dibatalkan.';
      });
    }
  }

  Future<void> _forgotPin() async {
    await widget.appLock.resetForForgotPin();
    await widget.auth.logout();
  }
}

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
  final _controller = TextEditingController();
  String? _message;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: AppTheme.backgroundGradient),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const FinanceIconBadge(
                          icon: Icons.shield_outlined,
                          size: 76,
                          iconSize: 40,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'SakuKu terkunci',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Masukkan PIN untuk melindungi keuanganmu.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: AppPalette.muted),
                        ),
                        const SizedBox(height: 22),
                        TextField(
                          controller: _controller,
                          obscureText: true,
                          maxLength: 6,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'PIN 6 digit',
                            prefixIcon: Icon(Icons.pin_outlined),
                          ),
                          onSubmitted: (_) => _verifyPin(),
                        ),
                        if (_message != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              _message!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _verifyPin,
                          child: const Text('Buka kunci'),
                        ),
                        if (widget.appLock.biometricEnabled &&
                            widget.appLock.biometricAvailable)
                          TextButton.icon(
                            onPressed: _authenticateBiometric,
                            icon: const Icon(Icons.fingerprint),
                            label: const Text('Gunakan biometrik'),
                          ),
                        TextButton(
                          onPressed: _forgotPin,
                          child: const Text('Lupa PIN? Logout dan login ulang'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _verifyPin() async {
    final result = await widget.appLock.verifyPin(_controller.text);
    if (!mounted) {
      return;
    }
    setState(() {
      _message = switch (result) {
        PinVerificationResult.success => null,
        PinVerificationResult.invalid => 'PIN salah.',
        PinVerificationResult.cooldown =>
          'Terlalu banyak percobaan. Tunggu sebelum mencoba lagi.',
      };
    });
    if (result != PinVerificationResult.success) {
      _controller.clear();
    }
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

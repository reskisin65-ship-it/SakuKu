import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/data/auth_controller.dart';
import '../data/app_lock_controller.dart';
import 'pin_dialog.dart';

class SecuritySettings extends StatelessWidget {
  const SecuritySettings({super.key, required this.auth});

  final AuthController auth;

  @override
  Widget build(BuildContext context) {
    return Consumer<AppLockController>(
      builder: (context, appLock, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              secondary: const Icon(Icons.lock_outline),
              title: const Text('Kunci aplikasi'),
              subtitle: const Text('Minta PIN saat aplikasi dibuka'),
              value: appLock.enabled,
              onChanged: (value) => _setLockEnabled(context, appLock, value),
            ),
            if (appLock.enabled)
              ListTile(
                leading: const Icon(Icons.pin_outlined),
                title: const Text('Ubah PIN'),
                onTap: () => _changePin(context, appLock),
              ),
            if (appLock.enabled)
              SwitchListTile(
                secondary: const Icon(Icons.fingerprint),
                title: const Text('Biometrik'),
                subtitle: Text(
                  appLock.biometricAvailable
                      ? 'Gunakan biometrik untuk membuka aplikasi'
                      : 'Biometrik tidak tersedia pada perangkat ini',
                ),
                value: appLock.biometricEnabled,
                onChanged: appLock.biometricAvailable
                    ? (value) => appLock.setBiometricEnabled(value)
                    : null,
              ),
            if (appLock.enabled)
              ListTile(
                leading: const Icon(Icons.help_outline),
                title: const Text('Lupa PIN'),
                subtitle: const Text('Logout dan login ulang untuk mereset'),
                onTap: () => _forgotPin(context, appLock),
              ),
          ],
        );
      },
    );
  }

  Future<void> _setLockEnabled(
    BuildContext context,
    AppLockController appLock,
    bool enable,
  ) async {
    if (enable) {
      if (!appLock.pinConfigured) {
        final pin = await showPinSetupDialog(context);
        if (pin == null || !context.mounted) {
          return;
        }
        await appLock.setPin(pin);
      } else {
        final current = await showPinDialog(
          context,
          title: 'Aktifkan kunci aplikasi',
          subtitle: 'Masukkan PIN saat ini.',
        );
        if (current == null || !context.mounted) {
          return;
        }
        final result = await appLock.verifyPin(current);
        if (!context.mounted) {
          return;
        }
        if (result != PinVerificationResult.success) {
          _showResult(context, 'PIN salah atau jeda tunggu aktif.');
          return;
        }
      }
      await appLock.enableLock();
      return;
    }

    final current = await showPinDialog(
      context,
      title: 'Nonaktifkan kunci aplikasi',
      subtitle: 'Masukkan PIN saat ini.',
    );
    if (current == null || !context.mounted) {
      return;
    }
    final result = await appLock.verifyPin(current);
    if (!context.mounted) {
      return;
    }
    if (result != PinVerificationResult.success) {
      _showResult(context, 'PIN salah atau jeda tunggu aktif.');
      return;
    }
    await appLock.disableLock();
  }

  Future<void> _changePin(
    BuildContext context,
    AppLockController appLock,
  ) async {
    final current = await showPinDialog(
      context,
      title: 'Ubah PIN',
      subtitle: 'Masukkan PIN saat ini.',
    );
    if (current == null || !context.mounted) {
      return;
    }
    final result = await appLock.verifyPin(current);
    if (!context.mounted) {
      return;
    }
    if (result != PinVerificationResult.success) {
      _showResult(context, 'PIN salah atau jeda tunggu aktif.');
      return;
    }
    final newPin = await showPinSetupDialog(context);
    if (newPin == null || !context.mounted) {
      return;
    }
    final changed = await appLock.changePin(current, newPin);
    if (!context.mounted) {
      return;
    }
    if (!changed) {
      _showResult(context, 'PIN lama tidak valid.');
    }
  }

  Future<void> _forgotPin(
    BuildContext context,
    AppLockController appLock,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Lupa PIN?'),
        content: const Text(
          'Anda akan logout dan kunci lama dinonaktifkan. '
          'Login ulang untuk membuat PIN baru.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    await appLock.resetForForgotPin();
    await auth.logout();
  }

  void _showResult(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

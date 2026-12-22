import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:local_auth/local_auth.dart';

import 'app_security_storage.dart';
import 'pin_hasher.dart';

enum PinVerificationResult { success, invalid, cooldown }

class AppLockController extends ChangeNotifier with WidgetsBindingObserver {
  AppLockController({
    required this._storage,
    LocalAuthentication? localAuthentication,
  }) : _localAuthentication = localAuthentication ?? LocalAuthentication();

  static const String _enabledKey = 'sakuku_app_lock_enabled';
  static const String _pinHashKey = 'sakuku_app_lock_pin_hash';
  static const String _pinSaltKey = 'sakuku_app_lock_pin_salt';
  static const String _biometricKey = 'sakuku_app_lock_biometric';
  static const Duration _backgroundGracePeriod = Duration(seconds: 30);
  static const Duration _cooldownPeriod = Duration(seconds: 30);
  static const int _maxFailedAttempts = 5;

  final AppSecurityStorage _storage;
  final LocalAuthentication _localAuthentication;

  bool _initialized = false;
  bool _enabled = false;
  bool _unlocked = true;
  bool _biometricEnabled = false;
  bool _biometricAvailable = false;
  bool _pinConfigured = false;
  String? _pinHash;
  String? _pinSalt;
  int _failedAttempts = 0;
  DateTime? _cooldownUntil;
  DateTime? _backgroundAt;
  String? _biometricError;

  bool get initialized => _initialized;
  bool get enabled => _enabled;
  bool get unlocked => _unlocked;
  bool get biometricEnabled => _biometricEnabled;
  bool get biometricAvailable => _biometricAvailable;
  bool get pinConfigured => _pinConfigured;
  String? get biometricError => _biometricError;

  Future<void> initialize() async {
    final values = await Future.wait([
      _storage.read(_enabledKey),
      _storage.read(_pinHashKey),
      _storage.read(_pinSaltKey),
      _storage.read(_biometricKey),
    ]);
    _pinHash = values[1];
    _pinSalt = values[2];
    _pinConfigured = _pinHash != null && _pinSalt != null;
    _enabled = values[0] == 'true' && _pinConfigured;
    _biometricEnabled = values[3] == 'true';
    _unlocked = !_enabled;
    _biometricAvailable =
        await _localAuthentication.canCheckBiometrics ||
        await _localAuthentication.isDeviceSupported();
    _initialized = true;
    WidgetsBinding.instance.addObserver(this);
    notifyListeners();
  }

  Future<void> setPin(String pin) async {
    _validatePin(pin);
    final salt = PinHasher.createSalt();
    final hash = PinHasher.hash(pin, salt);
    await _storage.write(_pinHashKey, hash);
    await _storage.write(_pinSaltKey, salt);
    _pinHash = hash;
    _pinSalt = salt;
    _pinConfigured = true;
    notifyListeners();
  }

  Future<bool> changePin(String currentPin, String newPin) async {
    if (verifyStoredPin(currentPin) != true) {
      return false;
    }
    await setPin(newPin);
    return true;
  }

  Future<void> enableLock() async {
    if (!_pinConfigured) {
      throw StateError('PIN belum dibuat.');
    }
    await _storage.write(_enabledKey, 'true');
    _enabled = true;
    _unlocked = true;
    notifyListeners();
  }

  Future<void> disableLock() async {
    await _storage.write(_enabledKey, 'false');
    _enabled = false;
    _unlocked = true;
    notifyListeners();
  }

  Future<void> setBiometricEnabled(bool value) async {
    await _storage.write(_biometricKey, value.toString());
    _biometricEnabled = value;
    notifyListeners();
  }

  Future<void> resetForForgotPin() async {
    await Future.wait([
      _storage.delete(_enabledKey),
      _storage.delete(_pinHashKey),
      _storage.delete(_pinSaltKey),
      _storage.delete(_biometricKey),
    ]);
    _enabled = false;
    _unlocked = true;
    _biometricEnabled = false;
    _pinConfigured = false;
    _pinHash = null;
    _pinSalt = null;
    _failedAttempts = 0;
    _cooldownUntil = null;
    notifyListeners();
  }

  Future<PinVerificationResult> verifyPin(String pin) async {
    if (!_validPinFormat(pin)) {
      return PinVerificationResult.invalid;
    }
    final now = DateTime.now();
    if (_cooldownUntil != null && now.isBefore(_cooldownUntil!)) {
      return PinVerificationResult.cooldown;
    }
    _cooldownUntil = null;
    if (verifyStoredPin(pin)) {
      _failedAttempts = 0;
      _unlocked = true;
      notifyListeners();
      return PinVerificationResult.success;
    }
    _failedAttempts += 1;
    if (_failedAttempts >= _maxFailedAttempts) {
      _cooldownUntil = now.add(_cooldownPeriod);
      return PinVerificationResult.cooldown;
    }
    notifyListeners();
    return PinVerificationResult.invalid;
  }

  Future<bool> authenticateBiometric() async {
    if (!_enabled || !_biometricEnabled || !_biometricAvailable) {
      return false;
    }
    try {
      final authenticated = await _localAuthentication.authenticate(
        localizedReason: 'Buka kunci SakuKu',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      if (authenticated) {
        _unlocked = true;
        notifyListeners();
      }
      return authenticated;
    } on PlatformException catch (error) {
      _biometricError = error.message ?? 'Biometrik tidak tersedia.';
      notifyListeners();
      return false;
    }
  }

  bool verifyStoredPin(String pin) {
    final hash = _pinHash;
    final salt = _pinSalt;
    return hash != null && salt != null && PinHasher.verify(pin, salt, hash);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _backgroundAt = DateTime.now();
      return;
    }
    if (state == AppLifecycleState.resumed &&
        _enabled &&
        _backgroundAt != null &&
        DateTime.now().difference(_backgroundAt!) >= _backgroundGracePeriod) {
      _unlocked = false;
      _backgroundAt = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _validatePin(String pin) {
    if (!_validPinFormat(pin)) {
      throw ArgumentError.value(pin, 'pin', 'PIN harus 6 digit.');
    }
  }

  bool _validPinFormat(String pin) =>
      pin.length == 6 && RegExp(r'^\d{6}$').hasMatch(pin);
}

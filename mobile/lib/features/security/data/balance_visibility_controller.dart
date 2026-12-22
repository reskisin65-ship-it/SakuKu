import 'package:flutter/foundation.dart';

import 'app_security_storage.dart';

class BalanceVisibilityController extends ChangeNotifier {
  BalanceVisibilityController({required this._storage});

  static const String _hiddenKey = 'sakuku_balance_hidden';

  final AppSecurityStorage _storage;
  bool _initialized = false;
  bool _hidden = false;

  bool get initialized => _initialized;
  bool get hidden => _hidden;

  Future<void> initialize() async {
    _hidden = await _storage.read(_hiddenKey) == 'true';
    _initialized = true;
    notifyListeners();
  }

  Future<void> toggle() => setHidden(!_hidden);

  Future<void> setHidden(bool value) async {
    _hidden = value;
    await _storage.write(_hiddenKey, value.toString());
    notifyListeners();
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/features/security/data/app_security_storage.dart';
import 'package:sakuku/features/security/data/balance_visibility_controller.dart';
import 'package:sakuku/features/security/data/pin_hasher.dart';

void main() {
  test('PIN hash verifies only the matching PIN', () {
    final salt = PinHasher.createSalt();
    final hash = PinHasher.hash('123456', salt);

    expect(hash, isNot('123456'));
    expect(PinHasher.verify('123456', salt, hash), isTrue);
    expect(PinHasher.verify('654321', salt, hash), isFalse);
  });

  test('hidden balance state persists across controller sessions', () async {
    final storage = _FakeAppSecurityStorage();
    final first = BalanceVisibilityController(storage: storage);
    await first.initialize();
    expect(first.hidden, isFalse);

    await first.setHidden(true);

    final second = BalanceVisibilityController(storage: storage);
    await second.initialize();
    expect(second.hidden, isTrue);
  });
}

class _FakeAppSecurityStorage implements AppSecurityStorage {
  final Map<String, String> values = {};

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

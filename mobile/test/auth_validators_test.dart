import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/features/auth/data/auth_validators.dart';

void main() {
  group('AuthValidators', () {
    test('accepts valid email and password', () {
      expect(AuthValidators.email('pengguna@example.com'), isNull);
      expect(AuthValidators.password('secret123'), isNull);
    });

    test('rejects invalid email', () {
      expect(AuthValidators.email('bukan-email'), isNotNull);
    });

    test('rejects short password', () {
      expect(AuthValidators.password('123'), isNotNull);
    });

    test('requires matching confirmation', () {
      expect(AuthValidators.confirmPassword('secret123', 'secret123'), isNull);
      expect(AuthValidators.confirmPassword('lain', 'secret123'), isNotNull);
    });
  });
}

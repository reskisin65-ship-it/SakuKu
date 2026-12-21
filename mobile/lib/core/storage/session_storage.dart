import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SessionStorage {
  SessionStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const String _sessionTokenKey = 'sakuku_session_token';

  Future<String?> readToken() {
    return _storage.read(key: _sessionTokenKey);
  }

  Future<void> writeToken(String token) {
    return _storage.write(key: _sessionTokenKey, value: token);
  }

  Future<void> deleteToken() {
    return _storage.delete(key: _sessionTokenKey);
  }
}

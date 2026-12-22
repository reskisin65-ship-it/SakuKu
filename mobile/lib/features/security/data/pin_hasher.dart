import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart'; // ignore: depend_on_referenced_packages

class PinHasher {
  const PinHasher._();

  static String createSalt() {
    final bytes = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    return base64Url.encode(bytes);
  }

  static String hash(String pin, String salt) {
    return sha256.convert(utf8.encode('$salt:$pin')).toString();
  }

  static bool verify(String pin, String salt, String expectedHash) {
    return hash(pin, salt) == expectedHash;
  }
}

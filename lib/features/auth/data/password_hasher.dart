import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

class HashedPassword {
  const HashedPassword({required this.salt, required this.hash});

  final String salt;
  final String hash;
}

/// PBKDF2-HMAC-SHA256, run in a background isolate so the interface stays
/// responsive.
abstract final class PasswordHasher {
  static const _iterations = 20000;

  static Future<HashedPassword> hash(String password) async {
    final random = Random.secure();
    final salt = base64Encode([
      for (var i = 0; i < 16; i++) random.nextInt(256),
    ]);
    return HashedPassword(salt: salt, hash: await _derive(password, salt));
  }

  static Future<bool> verify(String password, HashedPassword stored) async {
    final actual = await _derive(password, stored.salt);
    if (actual.length != stored.hash.length) return false;
    // Compare every character so timing does not reveal a partial match.
    var difference = 0;
    for (var i = 0; i < actual.length; i++) {
      difference |= actual.codeUnitAt(i) ^ stored.hash.codeUnitAt(i);
    }
    return difference == 0;
  }

  static Future<String> _derive(String password, String salt) => Isolate.run(
    () => base64Encode(pbkdf2(password, base64Decode(salt), _iterations)),
  );

  /// Derives one 32-byte block, which is all SHA-256 needs here.
  static Uint8List pbkdf2(String password, List<int> salt, int iterations) {
    final hmac = Hmac(sha256, utf8.encode(password));
    var block = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final result = Uint8List.fromList(block);
    for (var i = 1; i < iterations; i++) {
      block = hmac.convert(block).bytes;
      for (var j = 0; j < result.length; j++) {
        result[j] ^= block[j];
      }
    }
    return result;
  }
}

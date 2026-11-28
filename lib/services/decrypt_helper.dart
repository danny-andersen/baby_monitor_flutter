import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../services/ble_uuids.dart';

class BleCrypto {
  static Future<Map<String, dynamic>> decryptPayload(
    String encoded,
    String aesKeyHex,
  ) async {
    final keyBytes = _hexToBytes(aesKeyHex);

    if (keyBytes.length != 32) {
      throw Exception('AES key must be 32 bytes');
    }

    final payload = base64Decode(encoded);

    if (payload.length < 28) {
      throw Exception('Encrypted payload too short');
    }

    final nonce = payload.sublist(0, nonceSize);

    final encrypted = payload.sublist(nonceSize);

    final ciphertext = encrypted.sublist(0, encrypted.length - 16);

    final tag = encrypted.sublist(encrypted.length - 16);

    final algorithm = AesGcm.with256bits();

    final secretKey = SecretKey(keyBytes);

    final secretBox = SecretBox(ciphertext, nonce: nonce, mac: Mac(tag));

    final cleartext = await algorithm.decrypt(secretBox, secretKey: secretKey);

    final decoded = jsonDecode(utf8.decode(cleartext));

    if (!decoded.containsKey('ssid') ||
        !decoded.containsKey('password') ||
        !decoded.containsKey('ip')) {
      throw Exception('Missing JSON fields');
    }

    return decoded;
  }

  static Uint8List _hexToBytes(String hex) {
    return Uint8List.fromList(
      List.generate(
        hex.length ~/ 2,
        (i) => int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16),
      ),
    );
  }
}

import 'dart:convert';
import 'dart:typed_data';
import 'package:encrypt/encrypt.dart' as encrypt_lib;
import 'package:pointycastle/export.dart';

class EncryptionService {
  static const int _ivLength = 12; // 96 bits recomendado para GCM

  /// Derivación de Llave usando Argon2id.
  /// Implementación de nivel de producción según OWASP.
  Uint8List deriveKey(String password, Uint8List salt) {
    final parameters = Argon2Parameters(
      Argon2Parameters.ARGON2_id,
      salt,
      iterations: 3,
      memoryPowerOf2: 16, // 64MB
      lanes: 4,
      desiredKeyLength: 32,
    );

    final argon2 = Argon2BytesGenerator();
    argon2.init(parameters);

    final result = argon2.process(Uint8List.fromList(password.codeUnits));

    return result;
  }

  /// Cifrado AES-256-GCM.
  /// Retorna un string en formato: IV (12 bytes) + Ciphertext + Tag
  String encryptValue(String plainText, Uint8List key) {
    final iv = encrypt_lib.IV.fromSecureRandom(_ivLength);
    final encrypter = encrypt_lib.Encrypter(
      encrypt_lib.AES(encrypt_lib.Key(key), mode: encrypt_lib.AESMode.gcm),
    );

    final encrypted = encrypter.encrypt(plainText, iv: iv);

    // Combinamos IV + Datos Cifrados (el tag se incluye automáticamente en la lib 'encrypt' para GCM)
    final combined = Uint8List.fromList(iv.bytes + encrypted.bytes);
    return base64.encode(combined);
  }

  /// Descifrado AES-256-GCM.
  String decryptValue(String base64Ciphertext, Uint8List key) {
    try {
      final decoded = base64.decode(base64Ciphertext);

      final iv = encrypt_lib.IV(decoded.sublist(0, _ivLength));
      final ciphertext = decoded.sublist(_ivLength);

      final encrypter = encrypt_lib.Encrypter(
        encrypt_lib.AES(encrypt_lib.Key(key), mode: encrypt_lib.AESMode.gcm),
      );

      return encrypter.decrypt(encrypt_lib.Encrypted(ciphertext), iv: iv);
    } catch (e) {
      throw SecurityException(
        "Error de descifrado: Integridad comprometida o llave incorrecta.",
      );
    }
  }
}

class SecurityException implements Exception {
  final String message;
  SecurityException(this.message);
}

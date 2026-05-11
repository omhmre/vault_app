import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  final _storage = const FlutterSecureStorage(
    // Configuración para iOS: La llave nunca sale del dispositivo y solo es accesible tras el primer desbloqueo
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  static const _keyVaultKey = 'vault_master_key';
  static const _keyVaultSalt = 'vault_salt';
  static const _keyVerifyToken = 'vault_verify_token';

  /// Guarda la sal (Salt) del usuario. No es secreta, pero debe ser persistente.
  Future<void> saveSalt(Uint8List salt) async {
    await _storage.write(key: _keyVaultSalt, value: base64.encode(salt));
  }

  Future<Uint8List?> getSalt() async {
    final raw = await _storage.read(key: _keyVaultSalt);
    return raw != null ? base64.decode(raw) : null;
  }

  /// Guarda la Master Key (CUIDADO: Solo llamar tras éxito biométrico)
  Future<void> saveMasterKey(Uint8List key) async {
    await _storage.write(key: _keyVaultKey, value: base64.encode(key));
  }

  Future<Uint8List?> getMasterKey() async {
    final raw = await _storage.read(key: _keyVaultKey);
    return raw != null ? base64.decode(raw) : null;
  }

  /// Token de verificación: valor cifrado con la masterKey para validar la contraseña
  Future<void> saveVerifyToken(String encryptedToken) async {
    await _storage.write(key: _keyVerifyToken, value: encryptedToken);
  }

  Future<String?> getVerifyToken() async {
    return await _storage.read(key: _keyVerifyToken);
  }

  /// Verifica si ya existe una contraseña maestra configurada
  Future<bool> hasSetup() async {
    return await _storage.read(key: _keyVerifyToken) != null;
  }

  Future<void> deleteMasterKey() async {
    await _storage.delete(key: _keyVaultKey);
  }

  Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}

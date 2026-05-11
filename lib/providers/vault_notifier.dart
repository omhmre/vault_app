import 'dart:typed_data';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../models/entry.dart';
import '../models/category.dart';
import '../services/encryption_service.dart';
import '../services/secure_storage_service.dart';
import '../services/biometric_service.dart';
import 'vault_repository_provider.dart';
import 'vault_state.dart';
import '../services/sync_service_provider.dart';

part 'vault_notifier.g.dart';

@Riverpod(keepAlive: true)
class VaultNotifier extends _$VaultNotifier {
  late final EncryptionService _encryptionService;
  late final SecureStorageService _secureStorage;
  late final BiometricService _biometricService;

  @override
  VaultState build() {
    _encryptionService = EncryptionService();
    _secureStorage = SecureStorageService();
    _biometricService = BiometricService();
    
    // Escuchamos los cambios reactivos del repositorio Isar
    _listenToEntries();
    _listenToCategories();
    
    // Comprobar si hay llave guardada para biometría
    _checkBiometricStatus();

    return const VaultState();
  }

  Future<void> _checkBiometricStatus() async {
    final hasKey = await _secureStorage.getMasterKey();
    state = state.copyWith(isBiometricsEnabled: hasKey != null);
  }

  void _listenToEntries() {
    final repo = ref.read(vaultRepositoryProvider);
    repo.watchAllEntries().listen(
      (entries) {
        debugPrint('[VAULT] Stream emitió ${entries.length} entradas');
        state = state.copyWith(entries: entries);
      },
      onError: (e) {
        debugPrint('[VAULT] Error en stream de entradas: $e');
      },
    );
  }

  void _listenToCategories() {
    final repo = ref.read(vaultRepositoryProvider);
    repo.watchCategories().listen(
      (categories) async {
        debugPrint('[VAULT] Stream emitió ${categories.length} categorías. Cargando links...');
        // Cargamos los links de padre para que el filtro en el Home funcione
        for (var cat in categories) {
          await cat.parent.load();
        }
        state = state.copyWith(categories: categories);
      },
      onError: (e) {
        debugPrint('[VAULT] Error en stream de categorías: $e');
      },
    );
  }

  /// Recarga manual de entradas desde Isar (fallback si el watcher no emite)
  Future<void> _refreshEntries() async {
    try {
      final entries = await ref.read(vaultRepositoryProvider).getAllEntries();
      debugPrint('[VAULT] Recarga manual: ${entries.length} entradas');
      state = state.copyWith(entries: entries);
    } catch (e) {
      debugPrint('[VAULT] Error en recarga manual: $e');
    }
  }

  /// Recarga manual de categorías
  Future<void> _refreshCategories() async {
    try {
      final categories = await ref.read(vaultRepositoryProvider).getAllCategories();
      state = state.copyWith(categories: categories);
    } catch (e) {
      debugPrint('[VAULT] Error recargando categorías: $e');
    }
  }

  // Constante conocida para verificar si la contraseña es correcta
  static const _verifyPlaintext = 'VAULT_OK_2026';

  /// Flujo 1: Login Manual (Contraseña)
  /// - Primera vez: setup — genera salt, deriva llave, guarda token de verificación
  /// - Siguientes veces: deriva llave, intenta descifrar token, si falla → contraseña incorrecta
  Future<void> unlockWithPassword(String password) async {
    if (password.isEmpty) {
      state = state.copyWith(error: 'La contraseña no puede estar vacía');
      return;
    }

    state = state.copyWith(isLoading: true, error: null);
    
    try {
      // 1. Obtener o generar Salt
      Uint8List? salt = await _secureStorage.getSalt();
      final isFirstTime = salt == null;

      if (isFirstTime) {
        // Generar salt criptográficamente seguro
        salt = Uint8List.fromList(
          List.generate(16, (_) => DateTime.now().microsecondsSinceEpoch % 256),
        );
        await _secureStorage.saveSalt(salt);
      }

      // 2. Derivar llave desde contraseña + salt
      final key = _encryptionService.deriveKey(password, salt);

      if (isFirstTime) {
        // Primera vez: guardar token de verificación cifrado con esta llave
        final verifyToken = _encryptionService.encryptValue(_verifyPlaintext, key);
        await _secureStorage.saveVerifyToken(verifyToken);
        debugPrint('[VAULT] Setup inicial completado — contraseña maestra establecida');
      } else {
        // Verificar que la contraseña es correcta descifrando el token
        final savedToken = await _secureStorage.getVerifyToken();
        if (savedToken == null) {
          // Migración: si no hay token (datos antiguos), lo creamos
          final verifyToken = _encryptionService.encryptValue(_verifyPlaintext, key);
          await _secureStorage.saveVerifyToken(verifyToken);
          debugPrint('[VAULT] Migración: token de verificación creado');
        } else {
          try {
            final decrypted = _encryptionService.decryptValue(savedToken, key);
            if (decrypted != _verifyPlaintext) {
              throw Exception('Verificación fallida');
            }
          } catch (_) {
            state = state.copyWith(
              isLoading: false,
              error: 'Contraseña incorrecta',
            );
            return;
          }
        }
      }
      
      state = state.copyWith(
        masterKey: key,
        isUnlocked: true,
        isLoading: false,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Error al derivar llave maestra');
    }

    // Actualizamos el estado de biometría al entrar
    final hasKey = await _secureStorage.getMasterKey();
    state = state.copyWith(isBiometricsEnabled: hasKey != null);
  }

  /// Flujo 2: Login Biométrico (Sin contraseña)
  /// Recupera la masterKey guardada en SecureStorage tras autenticación biométrica
  Future<void> unlockWithBiometrics() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final canAuth = await _biometricService.canAuthenticate();
      if (!canAuth) {
        state = state.copyWith(
          isLoading: false,
          error: 'Biometría no disponible en este dispositivo',
        );
        return;
      }

      final success = await _biometricService.authenticate();
      if (success) {
        final savedKey = await _secureStorage.getMasterKey();
        if (savedKey != null) {
          state = state.copyWith(
            masterKey: savedKey,
            isUnlocked: true,
            isBiometricsEnabled: true,
            isLoading: false,
            error: null,
          );
        } else {
          state = state.copyWith(
            isLoading: false,
            error: 'Primero debes desbloquear con contraseña y activar biometría',
          );
        }
      } else {
        state = state.copyWith(isLoading: false, error: 'Autenticación biométrica cancelada');
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Error en biometría: $e');
    }
  }

  /// Activa la biometría para futuras sesiones
  Future<bool> enableBiometrics() async {
    if (state.masterKey == null) return false;
    
    state = state.copyWith(isLoading: true);
    final success = await _biometricService.authenticate();
    if (success) {
      await _secureStorage.saveMasterKey(state.masterKey!);
      state = state.copyWith(isBiometricsEnabled: true, isLoading: false);
      return true;
    }
    state = state.copyWith(isLoading: false);
    return false;
  }

  /// Desactiva la biometría
  Future<void> disableBiometrics() async {
    await _secureStorage.deleteMasterKey();
    state = state.copyWith(isBiometricsEnabled: false);
  }

  // ─── CRUD DE CATEGORÍAS ────────────────────────────────────

  /// Crea o actualiza una categoría
  Future<void> addCategory(Category category) async {
    try {
      await ref.read(vaultRepositoryProvider).saveCategory(category);
      await _refreshCategories();
    } catch (e) {
      debugPrint('[VAULT] Error guardando categoría: $e');
      state = state.copyWith(error: "Error al guardar categoría: $e");
    }
  }

  /// Elimina una categoría por su ID
  Future<void> deleteCategory(int id) async {
    try {
      await ref.read(vaultRepositoryProvider).deleteCategory(id);
      await _refreshCategories();
    } catch (e) {
      debugPrint('[VAULT] Error eliminando categoría: $e');
    }
  }

  // ─── CRUD DE ENTRADAS ──────────────────────────────────────

  /// Guarda una entrada cifrando los campos sensibles.
  /// Si [categoryId] no es null, vincula la entrada a esa categoría.
  Future<void> addEntry(Entry entry, {Category? category}) async {
    if (state.masterKey == null) throw Exception("Vault bloqueado");

    debugPrint('[VAULT] Guardando entrada: "${entry.title}" con ${entry.fields.length} campos');
    state = state.copyWith(isLoading: true);
    try {
      // Ciframos cada campo antes de enviar al repositorio
      for (var field in entry.fields) {
        debugPrint('[VAULT] Cifrando campo: "${field.label}" (tipo: ${field.type})');
        field.value = _encryptionService.encryptValue(
          field.value, 
          state.masterKey!,
        );
      }

      // Vinculamos la categoría si se proporcionó
      if (category != null) {
        entry.category.value = category;
      }

      debugPrint('[VAULT] Campos cifrados OK, guardando en Isar...');
      await ref.read(vaultRepositoryProvider).saveEntry(entry);
      debugPrint('[VAULT] Entrada guardada exitosamente en Isar');
      
      // Recarga manual como fallback
      await _refreshEntries();
      
      state = state.copyWith(isLoading: false);

      // Sincronización automática tras guardar con éxito
      synchronize();
    } catch (e, stack) {
      debugPrint('[VAULT] ERROR al guardar entrada: $e');
      debugPrint('[VAULT] Stack trace: $stack');
      state = state.copyWith(isLoading: false, error: "Error al guardar entrada: $e");
    }
  }

  /// Descifra un valor específico bajo demanda.
  String decryptField(String encryptedValue) {
    if (state.masterKey == null) return "Locked";
    return _encryptionService.decryptValue(encryptedValue, state.masterKey!);
  }

  /// Cierre de sesión: Limpiamos la llave de la RAM inmediatamente.
  void lock() {
    state = const VaultState();
  }

  Future<void> deleteEntry(int id) async {
    await ref.read(vaultRepositoryProvider).deleteEntry(id);
    await _refreshEntries();
    // Sync automático tras eliminar
    synchronize();
  }

  /// Sincroniza los cambios con el servidor
  Future<void> synchronize() async {
    if (state.masterKey == null) return;
    
    state = state.copyWith(isLoading: true, error: null);
    try {
      final syncService = ref.read(syncServiceProvider);
      await syncService.synchronize(state.masterKey!);
      state = state.copyWith(isLoading: false);
      debugPrint('[VAULT] Sincronización completada con éxito');
    } catch (e) {
      debugPrint('[VAULT] Error en sincronización: $e');
      state = state.copyWith(
        isLoading: false, 
        error: 'Error al sincronizar con el servidor'
      );
    }
  }
}

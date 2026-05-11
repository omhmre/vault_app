import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/entry.dart';
import '../repository/vault_repository.dart';
import 'encryption_service.dart';

class SyncService {
  final Dio _dio;
  final VaultRepository _repository;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  
  final EncryptionService _encryptionService = EncryptionService();
  
  static const String _syncVersionKey = 'last_sync_version';

  SyncService(this._dio, this._repository);

  Future<void> synchronize(Uint8List masterKey) async {
    // 1. Obtener la última versión sincronizada (guardada en Secure Storage)
    final int lastVersion = await _getLastSyncedVersion();

    // 2. Obtener cambios locales pendientes (Delta Push)
    final pendingEntries = await _repository.getPendingSync(lastVersion);

    try {
      final response = await _dio.post('/sync', data: {
        'last_sync_version': lastVersion,
        'changes': pendingEntries.map((e) => e.toSyncJson(masterKey, _encryptionService)).toList(),
      });

      if (response.statusCode == 200) {
        final data = response.data;
        final List<dynamic> remoteChanges = data['changes'];
        final int newServerVersion = data['new_version'];

        // 3. Aplicar cambios remotos a Isar (Delta Pull)
        for (var change in remoteChanges) {
          final remoteEntry = Entry.fromSyncJson(change, masterKey, _encryptionService);
          await _repository.saveEntry(remoteEntry); // El repo maneja el conflicto por ID
        }

        // 4. Actualizar versión local
        await _saveLastSyncedVersion(newServerVersion);
      }
    } catch (e) {
      // Manejar error de red o auth
      rethrow;
    }
  }

  // Métodos auxiliares para persistir el cursor de sincronización
  Future<int> _getLastSyncedVersion() async {
    final val = await _storage.read(key: _syncVersionKey);
    return val != null ? int.parse(val) : 0;
  }

  Future<void> _saveLastSyncedVersion(int v) async {
    await _storage.write(key: _syncVersionKey, value: v.toString());
  }
}

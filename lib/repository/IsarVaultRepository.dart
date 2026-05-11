import 'package:flutter/foundation.dart' show debugPrint;
import 'package:isar/isar.dart';
import '../models/entry.dart';
import '../models/category.dart';
import 'vault_repository.dart';

class IsarVaultRepository implements VaultRepository {
  final Isar isar;

  IsarVaultRepository(this.isar);

  @override
  Stream<List<Entry>> watchAllEntries() {
    // Isar genera flujos reactivos automáticamente
    return isar.entrys
        .where()
        .filter()
        .isDeletedEqualTo(
          false,
        ) // No mostrar elementos eliminados (soft delete)
        .sortByUpdatedAtDesc()
        .watch(fireImmediately: true);
  }

  @override
  Future<List<Entry>> getAllEntries() async {
    return await isar.entrys
        .where()
        .filter()
        .isDeletedEqualTo(false)
        .sortByUpdatedAtDesc()
        .findAll();
  }

  @override
  Future<List<Entry>> getEntriesWithCategories() async {
    final entries = await getAllEntries();
    // Cargamos el IsarLink de categoría para cada entrada
    for (final entry in entries) {
      await entry.category.load();
    }
    return entries;
  }

  @override
  Stream<List<Category>> watchCategories() {
    return isar.categorys.where().watch(fireImmediately: true);
  }

  @override
  Future<Entry?> getEntryById(int id) async {
    return await isar.entrys.get(id);
  }

  @override
  Future<void> saveEntry(Entry entry) async {
    // Verificamos la categoría FUERA de la transacción para evitar
    // que IsarLink.value haga un loadSync() y cause transacción anidada
    final hasCategory = entry.category.value != null;

    await isar.writeTxn(() async {
      // Actualizamos metadatos de sincronización antes de persistir
      entry.updatedAt = DateTime.now().toUtc();

      debugPrint('[ISAR] Guardando entry id=${entry.id}, uuid=${entry.uuid}, title="${entry.title}", fields=${entry.fields.length}');

      // El ID de Isar se auto-incrementa si es null o 0
      final id = await isar.entrys.put(entry);
      debugPrint('[ISAR] Entry guardada con id=$id');

      // Si tiene una categoría vinculada, guardamos la relación
      if (hasCategory) {
        await entry.category.save();
      }
    });
  }

  @override
  Future<void> deleteEntry(int id) async {
    await isar.writeTxn(() async {
      final entry = await isar.entrys.get(id);
      if (entry != null) {
        // Implementamos Soft Delete para que el Backend sepa qué borrar
        entry.isDeleted = true;
        entry.updatedAt = DateTime.now().toUtc();
        entry.version++; // Incrementamos versión para disparar sync
        await isar.entrys.put(entry);
      }
    });
  }

  @override
  Future<List<Category>> getAllCategories() async {
    final categories = await isar.categorys.where().findAll();
    for (var cat in categories) {
      await cat.parent.load();
    }
    return categories;
  }

  @override
  Future<void> saveCategory(Category category) async {
    final hasParent = category.parent.value != null;
    await isar.writeTxn(() async {
      await isar.categorys.put(category);
      if (hasParent) {
        await category.parent.save();
      }
    });
  }

  @override
  Future<void> deleteCategory(int id) async {
    await isar.writeTxn(() async {
      // Nota: En producción deberías manejar qué pasa con los Entries
      // huérfanos o moverlos a "Sin categoría"
      await isar.categorys.delete(id);
    });
  }

  @override
  Future<List<Entry>> getPendingSync(int lastVersion) async {
    return await isar.entrys.where().versionGreaterThan(lastVersion).findAll();
  }

  @override
  Future<void> updateLocalVersion(int entryId, int newVersion) async {
    await isar.writeTxn(() async {
      final entry = await isar.entrys.get(entryId);
      if (entry != null) {
        entry.version = newVersion;
        // Importante: No disparamos un nuevo updatedAt aquí para evitar bucles de sync
        await isar.entrys.put(entry);
      }
    });
  }

  @override
  void clearCache() {
    // En Isar, el "cache" es la DB misma. Para un logout seguro,
    // podrías querer cerrar la instancia o limpiar tablas temporales.
  }
}

import '../models/entry.dart';
import '../models/category.dart';

abstract class VaultRepository {
  // Streams para Reactividad (Riverpod observará estos)
  Stream<List<Entry>> watchAllEntries();
  Stream<List<Category>> watchCategories();

  // Operaciones CRUD de Entradas
  Future<List<Entry>> getAllEntries();
  Future<List<Entry>> getEntriesWithCategories();
  Future<Entry?> getEntryById(int id);
  Future<void> saveEntry(Entry entry);
  Future<void> deleteEntry(int id);

  // Operaciones de Categorías
  Future<List<Category>> getAllCategories();
  Future<void> saveCategory(Category category);
  Future<void> deleteCategory(int id);

  // Métodos de Sincronización (Delta Sync)
  Future<List<Entry>> getPendingSync(int lastVersion);
  Future<void> updateLocalVersion(int entryId, int newVersion);

  // Seguridad de la sesión
  void clearCache();
}

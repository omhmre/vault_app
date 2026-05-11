import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../models/entry.dart';
import '../../models/category.dart';

part 'isa_provider.g.dart';

@Riverpod(keepAlive: true)
Future<Isar> isarInstance(IsarInstanceRef ref) async {
  final dir = await getApplicationDocumentsDirectory();

  // Si ya existe una instancia abierta, la reutilizamos
  if (Isar.instanceNames.isEmpty) {
    return await Isar.open(
      [EntrySchema, CategorySchema],
      directory: dir.path,
      inspector: true, // Habilitar para debug en desarrollo
    );
  }

  return Isar.getInstance()!;
}

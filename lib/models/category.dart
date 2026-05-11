import 'package:isar/isar.dart';
import 'field.dart';

part 'category.g.dart';

@collection
class Category {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late String name;

  String? icon;

  /// Plantilla de campos predeterminados para esta categoría.
  /// Cuando se crea una entrada nueva en esta categoría,
  /// estos campos se pre-cargan automáticamente.
  List<Field> templateFields = [];

  // Relación jerárquica
  final parent = IsarLink<Category>();
}

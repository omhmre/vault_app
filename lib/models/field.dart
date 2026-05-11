import 'package:isar/isar.dart';

part 'field.g.dart';

@embedded
class Field {
  late String label;

  // Usamos un String para el tipo (ej: 'text', 'password', 'url')
  // para facilitar la extensibilidad del FieldFactory.
  late String type;

  /// El valor estará cifrado en Base64/Hex cuando se persista si es sensible.
  late String value;

  bool isMasked = false;

  int order = 0;

  // Metadata adicional por campo (ej: historial de cambios del campo)
  String? metadata;

  Map<String, dynamic> toJson() => {
        'label': label,
        'type': type,
        'value': value,
        'isMasked': isMasked,
        'order': order,
        'metadata': metadata,
      };

  static Field fromJson(Map<String, dynamic> json) {
    return Field()
      ..label = json['label']
      ..type = json['type']
      ..value = json['value']
      ..isMasked = json['isMasked'] ?? false
      ..order = json['order'] ?? 0
      ..metadata = json['metadata'];
  }
}

import 'dart:convert';
import 'dart:typed_data';
import 'package:isar/isar.dart';
import 'field.dart';
import 'category.dart';

part 'entry.g.dart';

@collection
class Entry {
  Id id = Isar.autoIncrement; // Local ID

  @Index(unique: true)
  late String uuid; // Global ID para sync

  @Index(type: IndexType.value)
  late String title;

  late List<Field> fields;

  final category = IsarLink<Category>();

  @Index()
  late DateTime updatedAt;

  // Control de concurrencia y Delta Sync
  @Index()
  late int version;

  bool isDeleted = false; // Soft delete para sincronización

  Map<String, dynamic> toSyncJson(Uint8List key, dynamic encryptionService) {
    // Ciframos el título específicamente para el servidor
    final String encryptedTitle = encryptionService.encryptValue(title, key);

    return {
      'id': uuid,
      'encrypted_data': jsonEncode({
        'title': encryptedTitle,
        'fields': fields.map((f) => f.toJson()).toList(),
      }),
      'version': version,
      'updated_at': updatedAt.toIso8601String(),
      'is_deleted': isDeleted,
    };
  }

  static Entry fromSyncJson(
    Map<String, dynamic> json,
    Uint8List key,
    dynamic encryptionService,
  ) {
    final entry = Entry()
      ..uuid = json['id']
      ..version = json['version']
      ..updatedAt = DateTime.parse(json['updated_at'])
      ..isDeleted = json['is_deleted'];

    final Map<String, dynamic> data = jsonDecode(json['encrypted_data']);

    // Desciframos el título recibido del servidor
    entry.title = encryptionService.decryptValue(data['title'], key);

    final List<dynamic> fieldList = data['fields'];
    entry.fields = fieldList.map((e) => Field.fromJson(e)).toList();

    return entry;
  }
}

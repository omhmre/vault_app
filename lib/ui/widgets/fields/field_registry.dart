import 'package:flutter/material.dart';
import '../../../models/field.dart';
import 'text_field_widget.dart';
import 'password_field_widget.dart';
import 'url_field_widget.dart';

typedef FieldBuilder = Widget Function(Field field, bool isReadOnly);

class FieldRegistry {
  // Singleton para acceso global
  static final FieldRegistry _instance = FieldRegistry._internal();
  factory FieldRegistry() => _instance;
  FieldRegistry._internal();

  final Map<String, FieldBuilder> _registry = {};

  void register(String type, FieldBuilder builder) {
    _registry[type] = builder;
  }

  Widget build(Field field, {bool isReadOnly = true}) {
    final builder = _registry[field.type];
    if (builder == null) {
      return ListTile(
        title: Text(field.label),
        subtitle: Text("Tipo de campo no soportado: ${field.type}"),
        leading: const Icon(Icons.warning, color: Colors.orange),
      );
    }
    return builder(field, isReadOnly);
  }
}

// En el main.dart o un InitService
void setupFieldRegistry() {
  final registry = FieldRegistry();
  
  registry.register('text', (field, isReadOnly) => 
    TextFieldWidget(field: field, isReadOnly: isReadOnly));
    
  registry.register('password', (field, isReadOnly) => 
    PasswordFieldWidget(field: field));
    
  registry.register('url', (field, isReadOnly) => 
    UrlFieldWidget(field: field, isReadOnly: isReadOnly)); 
}

/// El componente que la UI de "EntryDetails" usará
class FieldRenderer extends StatelessWidget {
  final List<Field> fields;

  const FieldRenderer({super.key, required this.fields});

  @override
  Widget build(BuildContext context) {
    // Ordenamos por el campo 'order' definido en el modelo
    final sortedFields = [...fields]..sort((a, b) => a.order.compareTo(b.order));

    return Column(
      children: sortedFields.map((f) => FieldRegistry().build(f)).toList(),
    );
  }
}

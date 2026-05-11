import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/vault_notifier.dart';
import 'base_field_widget.dart';

class UrlFieldWidget extends BaseFieldWidget {
  const UrlFieldWidget({super.key, required super.field, super.isReadOnly});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Desciframos el valor almacenado (todos los campos se cifran al guardar)
    final notifier = ref.read(vaultNotifierProvider.notifier);
    final decryptedValue = notifier.decryptField(field.value);

    return ListTile(
      title: Text(field.label),
      subtitle: Text(
        decryptedValue,
        style: const TextStyle(
          color: Colors.blue,
          decoration: TextDecoration.underline,
        ),
      ),
      trailing: IconButton(
        icon: const Icon(Icons.copy),
        onPressed: () {
          Clipboard.setData(ClipboardData(text: decryptedValue));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('URL copiada al portapapeles')),
          );
        },
      ),
      onTap: () {
        // En una implementación real usaríamos url_launcher
        // launchUrl(Uri.parse(decryptedValue));
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/field.dart';
import '../../../providers/vault_notifier.dart';

class PasswordFieldWidget extends StatefulWidget {
  final Field field;
  const PasswordFieldWidget({super.key, required this.field});

  @override
  State<PasswordFieldWidget> createState() => _PasswordFieldWidgetState();
}

class _PasswordFieldWidgetState extends State<PasswordFieldWidget> {
  bool _obscureText = true;
  String? _decryptedValue;

  void _toggleVisibility(WidgetRef ref) {
    if (_obscureText && _decryptedValue == null) {
      // Descifrado Just-In-Time (JIT)
      final notifier = ref.read(vaultNotifierProvider.notifier);
      setState(() {
        _decryptedValue = notifier.decryptField(widget.field.value);
      });
    }
    setState(() => _obscureText = !_obscureText);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) => ListTile(
        title: Text(widget.field.label),
        subtitle: Text(
          _obscureText ? "••••••••••••" : (_decryptedValue ?? ""),
          style: const TextStyle(fontFamily: 'monospace'),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(_obscureText ? Icons.visibility : Icons.visibility_off),
              onPressed: () => _toggleVisibility(ref),
            ),
            IconButton(
              icon: const Icon(Icons.copy),
              onPressed: () {
                if (_decryptedValue != null) {
                  Clipboard.setData(ClipboardData(text: _decryptedValue!));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Contraseña copiada al portapapeles')),
                  );
                } else {
                   // Si el usuario no la ha revelado, la desciframos temporalmente para copiarla
                   final notifier = ref.read(vaultNotifierProvider.notifier);
                   final tempDecrypted = notifier.decryptField(widget.field.value);
                   Clipboard.setData(ClipboardData(text: tempDecrypted));
                   ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Contraseña copiada al portapapeles')),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

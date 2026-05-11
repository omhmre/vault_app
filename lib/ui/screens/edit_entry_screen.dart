import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/entry.dart';
import '../../models/field.dart';
import '../../models/category.dart';
import '../../providers/vault_notifier.dart';
import '../../core/theme.dart';

class FieldController {
  final TextEditingController labelController = TextEditingController();
  final TextEditingController valueController = TextEditingController();
  String type = 'text';
  bool isMasked = false;

  void dispose() {
    labelController.dispose();
    valueController.dispose();
  }
}

/// Pantalla para editar una entrada existente.
/// Descifra los campos al cargar y los re-cifra al guardar.
class EditEntryScreen extends ConsumerStatefulWidget {
  final Entry entry;

  const EditEntryScreen({super.key, required this.entry});

  @override
  ConsumerState<EditEntryScreen> createState() => _EditEntryScreenState();
}

class _EditEntryScreenState extends ConsumerState<EditEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  final List<FieldController> _fieldControllers = [];
  Category? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.entry.title);

    // Cargamos la categoría actual del link (si existe)
    _selectedCategory = widget.entry.category.value;

    // Desciframos cada campo y lo cargamos en los controladores
    final notifier = ref.read(vaultNotifierProvider.notifier);
    for (final field in widget.entry.fields) {
      final decryptedValue = notifier.decryptField(field.value);
      final ctrl = FieldController()
        ..labelController.text = field.label
        ..valueController.text = decryptedValue
        ..type = field.type
        ..isMasked = field.isMasked;
      _fieldControllers.add(ctrl);
    }
  }

  void _addField({String label = '', String type = 'text', bool isMasked = false}) {
    setState(() {
      final f = FieldController()
        ..labelController.text = label
        ..type = type
        ..isMasked = isMasked;
      _fieldControllers.add(f);
    });
  }

  void _removeField(int index) {
    setState(() {
      _fieldControllers[index].dispose();
      _fieldControllers.removeAt(index);
    });
  }

  Future<void> _saveEntry() async {
    if (!_formKey.currentState!.validate()) return;

    // Reutilizamos el mismo objeto Entry para conservar id e uuid
    final entry = widget.entry
      ..title = _titleController.text
      ..updatedAt = DateTime.now().toUtc()
      ..fields = _fieldControllers.asMap().entries.map((item) {
        final index = item.key;
        final ctrl = item.value;
        return Field()
          ..label = ctrl.labelController.text
          ..value = ctrl.valueController.text // Texto plano — se cifra en addEntry
          ..type = ctrl.type
          ..isMasked = ctrl.isMasked
          ..order = index;
      }).toList();

    // addEntry cifra los campos y guarda
    await ref.read(vaultNotifierProvider.notifier).addEntry(
      entry,
      category: _selectedCategory,
    );

    if (mounted) {
      // Regresamos al home (pop detalle + pop edición)
      Navigator.of(context).pop(); // Sale de edición
      Navigator.of(context).pop(); // Sale de detalle
    }
  }

  void _showCreateCategoryDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: VaultTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.folder_outlined, color: VaultTheme.primary, size: 24),
            SizedBox(width: 12),
            Text('NUEVA CATEGORÍA',
              style: TextStyle(color: VaultTheme.primary, fontSize: 16, letterSpacing: 1.2)),
          ],
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: VaultTheme.textPrimary),
          decoration: const InputDecoration(
            hintText: 'Nombre (ej. Bancos, Redes)',
            prefixIcon: Icon(Icons.label_outline, color: VaultTheme.secondary),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CANCELAR', style: TextStyle(color: VaultTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.trim().isEmpty) return;
              final newCat = Category()..name = controller.text.trim();
              await ref.read(vaultNotifierProvider.notifier).addCategory(newCat);
              if (ctx.mounted) Navigator.pop(ctx);
              _selectLatestCategory(controller.text.trim());
            },
            child: const Text('CREAR'),
          ),
        ],
      ),
    );
  }

  void _selectLatestCategory(String name) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final categories = ref.read(vaultNotifierProvider).categories;
      final found = categories.where((c) => c.name == name).toList();
      if (found.isNotEmpty) {
        setState(() => _selectedCategory = found.last);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(vaultNotifierProvider).categories;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: AppBar(
              title: const Text('EDITAR ENTRADA'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.check_circle_outline, color: VaultTheme.primary, size: 28),
                  onPressed: _saveEntry,
                ),
              ],
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.bottomLeft,
                  radius: 1.5,
                  colors: [Color(0xFF1F2833), VaultTheme.background],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  // ─── Categoría ───
                  const Row(
                    children: [
                      Icon(Icons.folder_outlined, color: VaultTheme.secondary, size: 20),
                      SizedBox(width: 8),
                      Text("CATEGORÍA",
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold,
                          color: VaultTheme.textSecondary, letterSpacing: 1.2)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: VaultTheme.surface.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _selectedCategory != null
                                ? VaultTheme.primary.withOpacity(0.5)
                                : VaultTheme.surface,
                            ),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<int?>(
                              value: _selectedCategory?.id,
                              isExpanded: true,
                              dropdownColor: VaultTheme.surface,
                              hint: const Text('Sin categoría',
                                style: TextStyle(color: VaultTheme.textSecondary)),
                              icon: const Icon(Icons.keyboard_arrow_down, color: VaultTheme.primary),
                              items: [
                                const DropdownMenuItem<int?>(
                                  value: null,
                                  child: Text('Sin categoría',
                                    style: TextStyle(color: VaultTheme.textSecondary)),
                                ),
                                ...categories.map((cat) => DropdownMenuItem<int?>(
                                  value: cat.id,
                                  child: Row(
                                    children: [
                                      const Icon(Icons.folder, color: VaultTheme.primary, size: 18),
                                      const SizedBox(width: 8),
                                      Text(cat.name,
                                        style: const TextStyle(color: VaultTheme.textPrimary,
                                          fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                )),
                              ],
                              onChanged: (val) {
                                setState(() {
                                  if (val == null) {
                                    _selectedCategory = null;
                                  } else {
                                    _selectedCategory = categories.firstWhere((c) => c.id == val);
                                  }
                                });
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: VaultTheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: VaultTheme.primary.withOpacity(0.3)),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.create_new_folder_outlined, color: VaultTheme.primary),
                          tooltip: 'Crear categoría',
                          onPressed: _showCreateCategoryDialog,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // ─── Título ───
                  TextFormField(
                    controller: _titleController,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    decoration: const InputDecoration(
                      labelText: 'Título',
                      prefixIcon: Icon(Icons.title, color: VaultTheme.secondary),
                    ),
                    validator: (v) => v!.isEmpty ? 'Requerido' : null,
                  ),
                  const SizedBox(height: 32),

                  // ─── Campos ───
                  const Row(
                    children: [
                      Icon(Icons.format_list_bulleted, color: VaultTheme.secondary, size: 20),
                      SizedBox(width: 8),
                      Text("CAMPOS DE DATOS",
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold,
                          color: VaultTheme.textSecondary, letterSpacing: 1.2)),
                    ],
                  ),
                  const Divider(),
                  ..._fieldControllers.asMap().entries.map(
                    (item) => _buildFieldEditor(item.key, item.value),
                  ),
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed: () => _addField(),
                    icon: const Icon(Icons.add),
                    label: const Text('AÑADIR CAMPO'),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldEditor(int index, FieldController ctrl) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: VaultTheme.background.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: VaultTheme.surface),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: ctrl.type,
                        isExpanded: true,
                        dropdownColor: VaultTheme.surface,
                        icon: const Icon(Icons.keyboard_arrow_down, color: VaultTheme.primary),
                        items: ['text', 'password', 'url'].map((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value.toUpperCase(),
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold,
                                color: VaultTheme.primary)),
                          );
                        }).toList(),
                        onChanged: (val) => setState(() => ctrl.type = val!),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: ctrl.labelController,
                    decoration: const InputDecoration(
                      hintText: 'Etiqueta',
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    validator: (v) => v!.isEmpty ? 'Requerido' : null,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                    onPressed: () => _removeField(index),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: ctrl.valueController,
              obscureText: ctrl.type == 'password',
              style: TextStyle(letterSpacing: ctrl.type == 'password' ? 2 : 1),
              decoration: InputDecoration(
                hintText: 'Valor del Campo',
                prefixIcon: Icon(
                  ctrl.type == 'password' ? Icons.lock_outline : Icons.text_fields,
                  color: VaultTheme.secondary,
                ),
              ),
              validator: (v) => v!.isEmpty ? 'No puede estar vacío' : null,
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    for (var ctrl in _fieldControllers) {
      ctrl.dispose();
    }
    super.dispose();
  }
}

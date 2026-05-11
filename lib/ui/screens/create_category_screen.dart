import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/category.dart';
import '../../models/field.dart';
import '../../providers/vault_notifier.dart';
import '../../core/theme.dart';

/// Pantalla para crear una categoría con campos plantilla.
/// Al crear "Bancos" con campos [Usuario, Contraseña, PIN, Pregunta de Seguridad],
/// toda nueva entrada en "Bancos" heredará esos campos automáticamente.
class CreateCategoryScreen extends ConsumerStatefulWidget {
  final Category? categoryToEdit;
  const CreateCategoryScreen({super.key, this.categoryToEdit});

  @override
  ConsumerState<CreateCategoryScreen> createState() => _CreateCategoryScreenState();
}

class _CreateCategoryScreenState extends ConsumerState<CreateCategoryScreen> {
  final _nameController = TextEditingController();
  final List<_TemplateFieldEntry> _templateFields = [];
  Category? _selectedParent;

  @override
  void initState() {
    super.initState();
    if (widget.categoryToEdit != null) {
      _nameController.text = widget.categoryToEdit!.name;
      _selectedParent = widget.categoryToEdit!.parent.value;
      
      if (widget.categoryToEdit!.templateFields.isNotEmpty) {
        _templateFields.clear();
        for (final field in widget.categoryToEdit!.templateFields) {
          _templateFields.add(_TemplateFieldEntry(
            label: field.label,
            type: field.type,
          ));
        }
      }
    } else {
      // Campos por defecto solo para nuevas categorías raíz
      _templateFields.add(_TemplateFieldEntry(label: 'Usuario', type: 'text'));
      _templateFields.add(_TemplateFieldEntry(label: 'Contraseña', type: 'password'));
    }
  }

  void _addTemplateField() {
    setState(() {
      _templateFields.add(_TemplateFieldEntry());
    });
  }

  void _removeTemplateField(int index) {
    setState(() {
      _templateFields[index].dispose();
      _templateFields.removeAt(index);
    });
  }

  Future<void> _save() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El nombre es requerido')),
      );
      return;
    }

    final category = widget.categoryToEdit ?? Category();
    category.name = _nameController.text.trim();
    
    category.templateFields = _selectedParent == null
        ? _templateFields
            .where((t) => t.labelController.text.isNotEmpty)
            .map((t) => Field()
              ..label = t.labelController.text
              ..type = t.type
              ..value = '' // Plantilla — sin valor
              ..isMasked = t.type == 'password'
              ..order = _templateFields.indexOf(t))
            .toList()
        : []; // Las subcategorías heredan del padre

    if (_selectedParent != null) {
      category.parent.value = _selectedParent;
    } else {
      category.parent.value = null;
    }

    await ref.read(vaultNotifierProvider.notifier).addCategory(category);
    if (mounted) Navigator.pop(context, category.name);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: AppBar(
              title: Text(widget.categoryToEdit == null ? 'NUEVA CATEGORÍA' : 'EDITAR CATEGORÍA'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.check_circle_outline, color: VaultTheme.primary, size: 28),
                  onPressed: _save,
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
                  center: Alignment.bottomRight,
                  radius: 1.5,
                  colors: [Color(0xFF1F2833), VaultTheme.background],
                ),
              ),
            ),
          ),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                // ─── Nombre ───
                TextFormField(
                  controller: _nameController,
                  autofocus: true,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la categoría',
                    hintText: 'Ej: Bancos, Redes Sociales, Email',
                    prefixIcon: Icon(Icons.folder_outlined, color: VaultTheme.secondary),
                  ),
                ),
                const SizedBox(height: 24),

                // ─── Selector de Categoría Padre ───
                const Text("PERTENECE A (OPCIONAL)",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold,
                    color: VaultTheme.textSecondary, letterSpacing: 1.2)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: VaultTheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: VaultTheme.surface),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<Category?>(
                      value: _selectedParent,
                      isExpanded: true,
                      dropdownColor: VaultTheme.surface,
                      hint: const Text("Categoría Raíz", style: TextStyle(color: VaultTheme.textSecondary)),
                      items: [
                        const DropdownMenuItem<Category?>(
                          value: null,
                          child: Text("Sin padre (Categoría Raíz)", style: TextStyle(color: VaultTheme.primary)),
                        ),
                        ...ref.watch(vaultNotifierProvider).categories.map((c) => DropdownMenuItem(
                          value: c,
                          child: Text(c.name, style: const TextStyle(color: VaultTheme.textPrimary)),
                        )),
                      ],
                      onChanged: (val) => setState(() => _selectedParent = val),
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // ─── Plantilla de campos (Solo para categorías raíz) ───
                if (_selectedParent == null) ...[
                  Row(
                    children: [
                      const Icon(Icons.dashboard_customize_outlined, color: VaultTheme.secondary, size: 20),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text("CAMPOS PLANTILLA",
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold,
                            color: VaultTheme.textSecondary, letterSpacing: 1.2)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: VaultTheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text('${_templateFields.length}',
                          style: const TextStyle(color: VaultTheme.primary, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Define la estructura (solo nombres de campos) para esta categoría raíz.',
                    style: TextStyle(color: VaultTheme.textSecondary, fontSize: 12),
                  ),
                  const Divider(height: 24),

                  ..._templateFields.asMap().entries.map(
                    (item) => _buildTemplateFieldTile(item.key, item.value),
                  ),

                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _addTemplateField,
                    icon: const Icon(Icons.add),
                    label: const Text('AÑADIR CAMPO'),
                  ),
                ] else ...[
                  const Divider(height: 40),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: VaultTheme.primary.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: VaultTheme.primary.withOpacity(0.2)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.auto_awesome_outlined, color: VaultTheme.primary, size: 20),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Esta subcategoría heredará automáticamente la estructura de campos de su categoría raíz.',
                            style: TextStyle(color: VaultTheme.primary, fontSize: 13, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTemplateFieldTile(int index, _TemplateFieldEntry entry) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // Tipo del campo
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: VaultTheme.background.withOpacity(0.5),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: VaultTheme.surface),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: entry.type,
                  dropdownColor: VaultTheme.surface,
                  icon: const Icon(Icons.keyboard_arrow_down, color: VaultTheme.primary, size: 18),
                  items: ['text', 'password', 'url'].map((v) => DropdownMenuItem(
                    value: v,
                    child: Text(v.toUpperCase(),
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: VaultTheme.primary)),
                  )).toList(),
                  onChanged: (val) => setState(() => entry.type = val!),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Nombre del campo
            Expanded(
              child: TextField(
                controller: entry.labelController,
                style: const TextStyle(color: VaultTheme.textPrimary),
                decoration: const InputDecoration(
                  hintText: 'Nombre del campo',
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Botón eliminar
            GestureDetector(
              onTap: () => _removeTemplateField(index),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, color: Colors.redAccent, size: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    for (var t in _templateFields) {
      t.dispose();
    }
    super.dispose();
  }
}

/// Modelo temporal para manejar los campos plantilla en el formulario
class _TemplateFieldEntry {
  final TextEditingController labelController;
  String type;

  _TemplateFieldEntry({String label = '', this.type = 'text'})
      : labelController = TextEditingController(text: label);

  void dispose() => labelController.dispose();
}

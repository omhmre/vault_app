import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../models/entry.dart';
import '../../models/field.dart';
import '../../models/category.dart';
import '../../providers/vault_notifier.dart';
import '../../core/theme.dart';
import 'create_category_screen.dart';
import '../widgets/vault_icon.dart';

class FieldController {
  final TextEditingController labelController = TextEditingController();
  final TextEditingController valueController = TextEditingController();
  String type = 'text';
  bool isMasked = false;
  bool isFromTemplate = false;

  void dispose() {
    labelController.dispose();
    valueController.dispose();
  }
}

class AddEntryScreen extends ConsumerStatefulWidget {
  final Category? initialCategory;
  const AddEntryScreen({super.key, this.initialCategory});

  @override
  ConsumerState<AddEntryScreen> createState() => _AddEntryScreenState();
}

class _AddEntryScreenState extends ConsumerState<AddEntryScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final List<FieldController> _fieldControllers = [];
  Category? _selectedCategory;

  late AnimationController _entranceController;
  late AnimationController _pulseController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    if (widget.initialCategory != null) {
      _selectedCategory = widget.initialCategory;
      _loadTemplateFields(_selectedCategory!);
    } else {
      _addField(label: 'Usuario', type: 'text', isFromTemplate: true);
      _addField(label: 'Contraseña', type: 'password', isMasked: true, isFromTemplate: true);
    }

    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) _entranceController.forward();
    });
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _pulseController.dispose();
    _titleController.dispose();
    for (var ctrl in _fieldControllers) {
      ctrl.dispose();
    }
    super.dispose();
  }

  void _addField({
    String label = '',
    String type = 'text',
    bool isMasked = false,
    bool isFromTemplate = false,
  }) {
    setState(() {
      final f = FieldController()
        ..labelController.text = label
        ..type = type
        ..isMasked = isMasked
        ..isFromTemplate = isFromTemplate;
      _fieldControllers.add(f);
    });
  }

  void _removeField(int index) {
    HapticFeedback.lightImpact();
    setState(() {
      _fieldControllers[index].dispose();
      _fieldControllers.removeAt(index);
    });
  }

  void _loadTemplateFields(Category category) {
    List<Field> fieldsToLoad = category.templateFields;
    Category? current = category;
    while (fieldsToLoad.isEmpty && current?.parent.value != null) {
      current = current?.parent.value;
      fieldsToLoad = current?.templateFields ?? [];
    }

    if (fieldsToLoad.isEmpty) return;

    for (var ctrl in _fieldControllers) {
      ctrl.dispose();
    }
    _fieldControllers.clear();

    for (final tmpl in fieldsToLoad) {
      _addField(
        label: tmpl.label,
        type: tmpl.type,
        isMasked: tmpl.isMasked,
        isFromTemplate: true,
      );
    }
  }

  Future<void> _saveEntry() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    HapticFeedback.mediumImpact();

    final entry = Entry()
      ..uuid = const Uuid().v4()
      ..title = _titleController.text
      ..version = 1
      ..updatedAt = DateTime.now().toUtc()
      ..fields = _fieldControllers.asMap().entries.map((item) {
        final index = item.key;
        final ctrl = item.value;
        return Field()
          ..label = ctrl.labelController.text
          ..value = ctrl.valueController.text
          ..type = ctrl.type
          ..isMasked = ctrl.isMasked
          ..order = index;
      }).toList();

    try {
      await ref
          .read(vaultNotifierProvider.notifier)
          .addEntry(entry, category: _selectedCategory);
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() => _isSaving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    }
  }

  void _showCreateCategoryDialog() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const CreateCategoryScreen()),
    );
    if (result != null) {
      _selectLatestCategory(result);
    }
  }

  void _selectLatestCategory(String name) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final categories = ref.read(vaultNotifierProvider).categories;
      final found = categories.where((c) => c.name == name).toList();
      if (found.isNotEmpty) {
        setState(() {
          _selectedCategory = found.last;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final vaultState = ref.watch(vaultNotifierProvider);
    final categories = vaultState.categories;
    final categoryColor = _selectedCategory != null
        ? _getCategoryColor(_selectedCategory!.id)
        : VaultTheme.primary;

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          _buildDynamicBackground(categoryColor),
          SafeArea(
            child: Form(
              key: _formKey,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  _buildGlassAppBar(categoryColor),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildHeroHeader(categoryColor),
                          const SizedBox(height: 32),
                          _buildCategorySelector(categories, categoryColor),
                          const SizedBox(height: 32),
                          _buildTitleField(categoryColor),
                          const SizedBox(height: 32),
                          _buildFieldsSection(categoryColor),
                          const SizedBox(height: 100),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (!_isSaving) _buildFloatingSaveButton(categoryColor),
          if (_isSaving) _buildLoadingOverlay(),
        ],
      ),
    );
  }

  // ─── BACKGROUND PREMIUM ───
  Widget _buildDynamicBackground(Color accentColor) {
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF0D1117),
              VaultTheme.background,
              const Color(0xFF111827),
            ],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -100,
              right: -100,
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Transform.scale(
                    scale: 1 + (_pulseController.value * 0.15),
                    child: Container(
                      width: 300,
                      height: 300,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            accentColor.withOpacity(0.12),
                            accentColor.withOpacity(0.04),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Positioned(
              bottom: -100,
              left: -100,
              child: _AnimatedOrb(
                color: VaultTheme.primary.withOpacity(0.06),
                size: 300,
                duration: const Duration(seconds: 10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── APPBAR GLASS ───
  Widget _buildGlassAppBar(Color color) {
    return SliverAppBar(
      floating: true,
      pinned: true,
      elevation: 0,
      backgroundColor: Colors.transparent,
      leading: Container(
        margin: const EdgeInsets.only(left: 8),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              Navigator.pop(context);
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withOpacity(0.1),
                  width: 1,
                ),
              ),
              child: const Icon(
                Icons.arrow_back_ios_rounded,
                color: Colors.white70,
                size: 18,
              ),
            ),
          ),
        ),
      ),
      flexibleSpace: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  VaultTheme.background.withOpacity(0.9),
                  VaultTheme.background.withOpacity(0.7),
                ],
              ),
              border: Border(
                bottom: BorderSide(color: color.withOpacity(0.2), width: 1),
              ),
            ),
          ),
        ),
      ),
      title: const Text(
        'NUEVO SECRETO',
        style: TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 16,
          letterSpacing: 2,
        ),
      ),
    );
  }

  // ─── HERO HEADER ───
  Widget _buildHeroHeader(Color color) {
    return AnimatedBuilder(
      animation: _entranceController,
      builder: (context, child) {
        final value = CurvedAnimation(
          parent: _entranceController,
          curve: const Interval(0.0, 0.3, curve: Curves.easeOutCubic),
        ).value;

        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [color.withOpacity(0.2), color.withOpacity(0.05)],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: color.withOpacity(0.3), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.15),
                    blurRadius: 30,
                    spreadRadius: 2,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Row(
                    children: [
                      const VaultIcon(
                        size: 64,
                        color: VaultTheme.primary,
                        animate: true,
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Nueva Entrada',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Guarda tus credenciales de forma segura',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.5),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ─── SELECTOR DE CATEGORÍA ───
  Widget _buildCategorySelector(List<Category> categories, Color color) {
    return AnimatedBuilder(
      animation: _entranceController,
      builder: (context, child) {
        final value = CurvedAnimation(
          parent: _entranceController,
          curve: const Interval(0.1, 0.4, curve: Curves.easeOutCubic),
        ).value;

        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionLabel('CATEGORÍA', Icons.folder_outlined),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              VaultTheme.surface.withOpacity(0.3),
                              VaultTheme.surface.withOpacity(0.1),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _selectedCategory != null
                                ? color.withOpacity(0.4)
                                : Colors.white.withOpacity(0.1),
                            width: 1.5,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<int?>(
                                value: _selectedCategory?.id,
                                isExpanded: true,
                                dropdownColor: VaultTheme.surface.withOpacity(
                                  0.95,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                icon: Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: color,
                                ),
                                hint: Text(
                                  'Sin categoría',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.5),
                                    fontSize: 15,
                                  ),
                                ),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                                items: [
                                  DropdownMenuItem<int?>(
                                    value: null,
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(
                                              0.1,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.inbox_outlined,
                                            color: Colors.white70,
                                            size: 18,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        const Text(
                                          'Sin categoría',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  ...categories.map((cat) {
                                    final catColor = _getCategoryColor(cat.id);
                                    return DropdownMenuItem<int?>(
                                      value: cat.id,
                                      child: Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              color: catColor.withOpacity(0.15),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Icon(
                                              _getCategoryIcon(cat.name),
                                              color: catColor,
                                              size: 18,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Text(
                                            cat.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                ],
                                onChanged: (val) {
                                  HapticFeedback.lightImpact();
                                  setState(() {
                                    if (val == null) {
                                      _selectedCategory = null;
                                    } else {
                                      _selectedCategory = categories.firstWhere(
                                        (c) => c.id == val,
                                      );
                                      _loadTemplateFields(_selectedCategory!);
                                    }
                                  });
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            color.withOpacity(0.2),
                            color.withOpacity(0.1),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: color.withOpacity(0.3),
                          width: 1.5,
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.mediumImpact();
                            _showCreateCategoryDialog();
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            child: Icon(
                              Icons.create_new_folder_outlined,
                              color: color,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ─── CAMPO DE TÍTULO ───
  Widget _buildTitleField(Color color) {
    return AnimatedBuilder(
      animation: _entranceController,
      builder: (context, child) {
        final value = CurvedAnimation(
          parent: _entranceController,
          curve: const Interval(0.2, 0.5, curve: Curves.easeOutCubic),
        ).value;

        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionLabel('TÍTULO', Icons.title_rounded),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        VaultTheme.surface.withOpacity(0.3),
                        VaultTheme.surface.withOpacity(0.1),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.1),
                      width: 1,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                      child: TextFormField(
                        controller: _titleController,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Ej. Gmail, Banesco, Netflix...',
                          hintStyle: TextStyle(
                            color: Colors.white.withOpacity(0.3),
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                          prefixIcon: Container(
                            margin: const EdgeInsets.all(12),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  color.withOpacity(0.2),
                                  color.withOpacity(0.1),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.shield_rounded,
                              color: color,
                              size: 20,
                            ),
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 20,
                          ),
                        ),
                        validator: (v) =>
                            v!.isEmpty ? 'El título es requerido' : null,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ─── SECCIÓN DE CAMPOS ───
  Widget _buildFieldsSection(Color color) {
    return AnimatedBuilder(
      animation: _entranceController,
      builder: (context, child) {
        final value = CurvedAnimation(
          parent: _entranceController,
          curve: const Interval(0.3, 0.6, curve: Curves.easeOutCubic),
        ).value;

        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildSectionLabel(
                      'CAMPOS',
                      Icons.format_list_bulleted_rounded,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: color.withOpacity(0.2)),
                      ),
                      child: Text(
                        '${_fieldControllers.length} campo${_fieldControllers.length == 1 ? '' : 's'}',
                        style: TextStyle(
                          color: color.withOpacity(0.8),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ..._fieldControllers.asMap().entries.map((item) {
                  final delay = item.key * 0.05;
                  return AnimatedBuilder(
                    animation: _entranceController,
                    builder: (context, child) {
                      final fieldValue = CurvedAnimation(
                        parent: _entranceController,
                        curve: Interval(
                          0.35 + delay,
                          0.65 + delay,
                          curve: Curves.easeOutCubic,
                        ),
                      ).value;

                      return Transform.translate(
                        offset: Offset(0, 15 * (1 - fieldValue)),
                        child: Opacity(
                          opacity: fieldValue,
                          child: _buildPremiumFieldCard(
                            item.key,
                            item.value,
                            color,
                          ),
                        ),
                      );
                    },
                  );
                }),
                const SizedBox(height: 20),
                _buildAddFieldButton(color),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPremiumFieldCard(int index, FieldController ctrl, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            VaultTheme.surface.withOpacity(0.3),
            VaultTheme.surface.withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.08), width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!ctrl.isFromTemplate) ...[
                  // MODO EDICIÓN: Fila superior con Tipo, Etiqueta y Eliminar
                  Row(
                    children: [
                      // Selector de tipo
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              _getTypeColor(ctrl.type).withOpacity(0.15),
                              _getTypeColor(ctrl.type).withOpacity(0.05),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _getTypeColor(ctrl.type).withOpacity(0.2),
                            width: 1,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: ctrl.type,
                            isDense: true,
                            dropdownColor: VaultTheme.surface.withOpacity(0.95),
                            icon: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: _getTypeColor(ctrl.type),
                              size: 18,
                            ),
                            style: TextStyle(
                              color: _getTypeColor(ctrl.type),
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                            items: ['text', 'password', 'url'].map((String value) {
                              return DropdownMenuItem<String>(
                                value: value,
                                child: Text(
                                  value.toUpperCase(),
                                  style: TextStyle(
                                    color: _getTypeColor(value),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              );
                            }).toList(),
                            onChanged: (val) => setState(() => ctrl.type = val!),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Campo de etiqueta editable
                      Expanded(
                        child: TextFormField(
                          controller: ctrl.labelController,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Etiqueta (ej. PIN, Usuario)',
                            hintStyle: TextStyle(
                              color: Colors.white.withOpacity(0.3),
                              fontSize: 14,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          validator: (v) => v!.isEmpty ? 'Requerido' : null,
                        ),
                      ),
                      // Botón eliminar
                      _buildRemoveButton(index),
                    ],
                  ),
                  const SizedBox(height: 12),
                ] else ...[
                  // MODO LECTURA: Solo la etiqueta como título
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ctrl.labelController.text.toUpperCase(),
                            style: TextStyle(
                              color: _getTypeColor(ctrl.type),
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            ctrl.type == 'password' ? 'CAMPO PROTEGIDO' : 'DATO DE ACCESO',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.3),
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      // Menú de opciones discreto para campos de plantilla
                      PopupMenuButton<String>(
                        icon: Icon(
                          Icons.more_vert_rounded,
                          color: Colors.white.withOpacity(0.3),
                          size: 18,
                        ),
                        color: VaultTheme.surface.withOpacity(0.95),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        onSelected: (val) {
                          if (val == 'delete') {
                            _removeField(index);
                          } else if (val == 'edit') {
                            setState(() => ctrl.isFromTemplate = false);
                          }
                        },
                        itemBuilder: (ctx) => [
                          const PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit_outlined, size: 18, color: Colors.white),
                                SizedBox(width: 12),
                                Text('Editar estructura', style: TextStyle(color: Colors.white)),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                                SizedBox(width: 12),
                                Text('Eliminar campo', style: TextStyle(color: Colors.redAccent)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],

                // Campo de valor (Siempre igual)
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.1),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        margin: const EdgeInsets.all(12),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              _getTypeColor(ctrl.type).withOpacity(0.2),
                              _getTypeColor(ctrl.type).withOpacity(0.1),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          _getTypeIcon(ctrl.type),
                          color: _getTypeColor(ctrl.type),
                          size: 20,
                        ),
                      ),
                      Expanded(
                        child: TextFormField(
                          controller: ctrl.valueController,
                          obscureText: ctrl.type == 'password' && ctrl.isMasked,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            letterSpacing: (ctrl.type == 'password' && ctrl.isMasked) ? 3 : 0.5,
                            fontWeight: ctrl.type == 'password' ? FontWeight.w600 : FontWeight.w500,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Ingresa ${ctrl.labelController.text.toLowerCase()}...',
                            hintStyle: TextStyle(
                              color: Colors.white.withOpacity(0.2),
                              fontSize: 14,
                              letterSpacing: 0.5,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 16),
                            suffixIcon: ctrl.type == 'password'
                                ? IconButton(
                                    icon: Icon(
                                      ctrl.isMasked ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                                      color: Colors.white.withOpacity(0.4),
                                      size: 20,
                                    ),
                                    onPressed: () => setState(() {
                                      ctrl.isMasked = !ctrl.isMasked;
                                    }),
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRemoveButton(int index) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _removeField(index),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.redAccent.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.delete_outline_rounded,
            color: Colors.redAccent,
            size: 20,
          ),
        ),
      ),
    );
  }

  Widget _buildAddFieldButton(Color color) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.mediumImpact();
        _addField();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color.withOpacity(0.15), color.withOpacity(0.05)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withOpacity(0.2),
            width: 1.5,
            style: BorderStyle.solid,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_rounded, color: color, size: 22),
            const SizedBox(width: 10),
            Text(
              'AÑADIR CAMPO',
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── BOTÓN GUARDAR FLOTANTE ───
  Widget _buildFloatingSaveButton(Color color) {
    return Positioned(
      bottom: 24,
      left: 20,
      right: 20,
      child: GestureDetector(
        onTap: _saveEntry,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [color, color.withOpacity(0.8)]),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.4),
                blurRadius: 20,
                spreadRadius: 4,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.black, size: 24),
              SizedBox(width: 12),
              Text(
                'GUARDAR ENTRADA',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── OVERLAY DE CARGA ───
  Widget _buildLoadingOverlay() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withOpacity(0.7),
        child: Center(
          child: Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: VaultTheme.surface.withOpacity(0.9),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: VaultTheme.primary.withOpacity(0.2)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 48,
                  height: 48,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      VaultTheme.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Guardando en tu bóveda...',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Cifrando datos localmente',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── HELPERS ───
  Widget _buildSectionLabel(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: VaultTheme.secondary, size: 18),
        const SizedBox(width: 10),
        Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: VaultTheme.textSecondary,
            letterSpacing: 2,
          ),
        ),
      ],
    );
  }

  Color _getCategoryColor(int id) {
    final colors = [
      const Color(0xFF6366F1),
      const Color(0xFFEC4899),
      const Color(0xFFF59E0B),
      const Color(0xFF10B981),
      const Color(0xFF3B82F6),
      const Color(0xFF8B5CF6),
    ];
    return colors[id % colors.length];
  }

  IconData _getCategoryIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('social')) return Icons.people_alt_rounded;
    if (lower.contains('trabajo') || lower.contains('work'))
      return Icons.work_rounded;
    if (lower.contains('banco') || lower.contains('finan'))
      return Icons.account_balance_rounded;
    if (lower.contains('web') || lower.contains('internet'))
      return Icons.language_rounded;
    if (lower.contains('email') || lower.contains('correo'))
      return Icons.email_rounded;
    if (lower.contains('shop') || lower.contains('compra'))
      return Icons.shopping_bag_rounded;
    return Icons.folder_rounded;
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'password':
        return const Color(0xFFEF4444);
      case 'url':
        return const Color(0xFF3B82F6);
      default:
        return const Color(0xFF10B981);
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type) {
      case 'password':
        return Icons.lock_rounded;
      case 'url':
        return Icons.link_rounded;
      default:
        return Icons.text_fields_rounded;
    }
  }
}

class _AnimatedOrb extends StatefulWidget {
  final Color color;
  final double size;
  final Duration duration;

  const _AnimatedOrb({
    required this.color,
    required this.size,
    required this.duration,
  });

  @override
  State<_AnimatedOrb> createState() => _AnimatedOrbState();
}

class _AnimatedOrbState extends State<_AnimatedOrb>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: widget.duration, vsync: this)
      ..repeat(reverse: true);

    _animation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Transform.scale(
          scale: _animation.value,
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  widget.color,
                  widget.color.withOpacity(0.3),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
        );
      },
    );
  }
}

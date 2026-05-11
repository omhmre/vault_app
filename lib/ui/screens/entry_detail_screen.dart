import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/entry.dart';
import '../../models/category.dart';
import '../../providers/vault_notifier.dart';
import '../widgets/fields/field_registry.dart';
import '../../core/theme.dart';
import 'edit_entry_screen.dart';
import '../widgets/vault_icon.dart';

class EntryDetailScreen extends ConsumerStatefulWidget {
  final Entry entry;

  const EntryDetailScreen({super.key, required this.entry});

  @override
  ConsumerState<EntryDetailScreen> createState() => _EntryDetailScreenState();
}

class _EntryDetailScreenState extends ConsumerState<EntryDetailScreen>
    with TickerProviderStateMixin {
  late AnimationController _entranceController;
  late AnimationController _pulseController;
  final Map<int, bool> _revealedFields = {};
  final Map<int, bool> _copiedFields = {};

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) _entranceController.forward();
    });
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vaultState = ref.watch(vaultNotifierProvider);
    final category = widget.entry.category.value;
    final categoryColor = category != null
        ? _getCategoryColor(category.id)
        : Colors.white70;

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          _buildDynamicBackground(categoryColor),
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildGlassAppBar(categoryColor),
              _buildHeroHeader(categoryColor, category),
              _buildFieldsSection(categoryColor),
              _buildSecurityInfo(categoryColor),
              _buildMetadataSection(),
              const SliverPadding(padding: EdgeInsets.only(bottom: 40)),
            ],
          ),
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
              top: -80,
              left: -80,
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Transform.scale(
                    scale: 1 + (_pulseController.value * 0.1),
                    child: Container(
                      width: 250,
                      height: 250,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            accentColor.withOpacity(0.15),
                            accentColor.withOpacity(0.05),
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
              right: -100,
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
      actions: [
        _buildActionButton(Icons.edit_outlined, VaultTheme.primary, () {
          HapticFeedback.lightImpact();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => EditEntryScreen(entry: widget.entry),
            ),
          );
        }),
        _buildActionButton(
          Icons.share_outlined,
          const Color(0xFF10B981),
          () => _shareEntry(),
        ),
        _buildActionButton(
          Icons.delete_outline_rounded,
          Colors.redAccent,
          () => _confirmDelete(),
        ),
      ],
    );
  }

  Widget _buildActionButton(IconData icon, Color color, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withOpacity(0.2), width: 1),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
        ),
      ),
    );
  }

  // ─── HERO HEADER ───
  Widget _buildHeroHeader(Color color, Category? category) {
    return SliverToBoxAdapter(
      child: AnimatedBuilder(
        animation: _entranceController,
        builder: (context, child) {
          final value = CurvedAnimation(
            parent: _entranceController,
            curve: const Interval(0.0, 0.3, curve: Curves.easeOutCubic),
          ).value;

          return Transform.translate(
            offset: Offset(0, 30 * (1 - value)),
            child: Opacity(
              opacity: value,
              child: Container(
                margin: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                padding: const EdgeInsets.all(28),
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
                    child: Column(
                      children: [
                        // Avatar grande con inicial
                        VaultIcon(
                          size: 80,
                          color: color,
                          animate: true,
                        ),
                        const SizedBox(height: 20),

                        // Título
                        Text(
                          widget.entry.title,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),

                        // Badge de categoría
                        if (category != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: color.withOpacity(0.3)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _getCategoryIcon(category.name),
                                  color: color,
                                  size: 14,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  category.name,
                                  style: TextStyle(
                                    color: color.withOpacity(0.9),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.2),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.inbox_outlined,
                                  color: Colors.white.withOpacity(0.6),
                                  size: 14,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Sin categoría',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.6),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),

                        const SizedBox(height: 20),

                        // Stats rápidas
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.1),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildQuickStat(
                                '${widget.entry.fields.length}',
                                'Campos',
                                Icons.format_list_bulleted_rounded,
                              ),
                              Container(
                                width: 1,
                                height: 35,
                                color: Colors.white.withOpacity(0.1),
                              ),
                              _buildQuickStat(
                                'v${widget.entry.version}',
                                'Versión',
                                Icons.history_rounded,
                              ),
                              Container(
                                width: 1,
                                height: 35,
                                color: Colors.white.withOpacity(0.1),
                              ),
                              _buildQuickStat(
                                _formatDate(widget.entry.updatedAt),
                                'Actualizado',
                                Icons.access_time_rounded,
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
      ),
    );
  }

  Widget _buildQuickStat(String value, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white.withOpacity(0.5), size: 18),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.4),
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // ─── SECCIÓN DE CAMPOS ───
  Widget _buildFieldsSection(Color color) {
    final fields = widget.entry.fields.toList()
      ..sort((a, b) => a.order.compareTo(b.order));

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader('CAMPOS DE DATOS', Icons.shield_rounded),
            const SizedBox(height: 16),
            ...fields.asMap().entries.map((item) {
              final index = item.key;
              final field = item.value;
              final delay = index * 0.05;

              return AnimatedBuilder(
                animation: _entranceController,
                builder: (context, child) {
                  final value = CurvedAnimation(
                    parent: _entranceController,
                    curve: Interval(
                      0.2 + delay,
                      0.5 + delay,
                      curve: Curves.easeOutCubic,
                    ),
                  ).value;

                  return Transform.translate(
                    offset: Offset(0, 20 * (1 - value)),
                    child: Opacity(
                      opacity: value,
                      child: _buildPremiumFieldCard(field, index, color),
                    ),
                  );
                },
              );
            }),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildPremiumFieldCard(dynamic field, int index, Color color) {
    final isPassword = field.type == 'password';
    final isRevealed = _revealedFields[index] ?? false;
    final isCopied = _copiedFields[index] ?? false;
    final typeColor = _getTypeColor(field.type);
    final notifier = ref.read(vaultNotifierProvider.notifier);
    final decryptedValue = notifier.decryptField(field.value);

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
                // Fila superior: etiqueta y tipo
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            typeColor.withOpacity(0.2),
                            typeColor.withOpacity(0.1),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        _getTypeIcon(field.type),
                        color: typeColor,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        field.label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: typeColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        field.type.toUpperCase(),
                        style: TextStyle(
                          color: typeColor.withOpacity(0.8),
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Valor del campo
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          isPassword && !isRevealed
                              ? '••••••••••••'
                              : decryptedValue,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: isPassword ? 18 : 16,
                            fontWeight: FontWeight.w600,
                            letterSpacing: isPassword && !isRevealed ? 3 : 0.5,
                            fontFamily: isPassword ? 'monospace' : null,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Acciones del campo
                Row(
                  children: [
                    if (isPassword) ...[
                      _buildFieldAction(
                        isRevealed
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                        isRevealed ? 'Ocultar' : 'Mostrar',
                        typeColor,
                        () => setState(
                          () => _revealedFields[index] = !isRevealed,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    _buildFieldAction(
                      isCopied ? Icons.check_rounded : Icons.copy_rounded,
                      isCopied ? 'Copiado' : 'Copiar',
                      isCopied ? const Color(0xFF10B981) : Colors.white70,
                      () => _copyToClipboard(decryptedValue, index),
                    ),
                    if (field.type == 'url') ...[
                      const SizedBox(width: 8),
                      _buildFieldAction(
                        Icons.open_in_new_rounded,
                        'Abrir',
                        const Color(0xFF3B82F6),
                        () => _openUrl(decryptedValue),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFieldAction(
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withOpacity(0.2), width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── INFO DE SEGURIDAD ───
  Widget _buildSecurityInfo(Color color) {
    final weakFields = widget.entry.fields.where((f) {
      if (f.type != 'password') return false;
      final val = ref
          .read(vaultNotifierProvider.notifier)
          .decryptField(f.value);
      return _isWeakPassword(val);
    }).length;

    if (weakFields == 0)
      return const SliverToBoxAdapter(child: SizedBox.shrink());

    return SliverToBoxAdapter(
      child: AnimatedBuilder(
        animation: _entranceController,
        builder: (context, child) {
          final value = CurvedAnimation(
            parent: _entranceController,
            curve: const Interval(0.4, 0.7, curve: Curves.easeOutCubic),
          ).value;

          return Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: Opacity(
              opacity: value,
              child: Container(
                margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.orange.withOpacity(0.15),
                      Colors.orange.withOpacity(0.05),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.orange.withOpacity(0.3),
                    width: 1.5,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.warning_amber_rounded,
                            color: Colors.orange,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Contraseñas débiles detectadas',
                                style: TextStyle(
                                  color: Colors.orange,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$weakFields campo${weakFields == 1 ? '' : 's'} debería${weakFields == 1 ? '' : 'n'} ser más fuerte',
                                style: TextStyle(
                                  color: Colors.orange.withOpacity(0.7),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: Colors.orange,
                            size: 18,
                          ),
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    EditEntryScreen(entry: widget.entry),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── METADATOS ───
  Widget _buildMetadataSection() {
    return SliverToBoxAdapter(
      child: AnimatedBuilder(
        animation: _entranceController,
        builder: (context, child) {
          final value = CurvedAnimation(
            parent: _entranceController,
            curve: const Interval(0.5, 0.8, curve: Curves.easeOutCubic),
          ).value;

          return Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: Opacity(
              opacity: value,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withOpacity(0.05),
                      Colors.white.withOpacity(0.02),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.08)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader(
                      'INFORMACIÓN',
                      Icons.info_outline_rounded,
                    ),
                    const SizedBox(height: 16),
                    _buildMetadataRow(
                      'ID Global',
                      widget.entry.uuid,
                      Icons.fingerprint_rounded,
                    ),
                    const SizedBox(height: 12),
                    _buildMetadataRow(
                      'Versión',
                      'v${widget.entry.version}',
                      Icons.history_rounded,
                    ),
                    const SizedBox(height: 12),
                    _buildMetadataRow(
                      'Última actualización',
                      widget.entry.updatedAt.toLocal().toString().split('.')[0],
                      Icons.calendar_today_rounded,
                    ),
                    const SizedBox(height: 12),
                    _buildMetadataRow(
                      'Cifrado',
                      'AES-256-GCM',
                      Icons.lock_rounded,
                      const Color(0xFF10B981),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMetadataRow(
    String label,
    String value,
    IconData icon, [
    Color? color,
  ]) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: (color ?? Colors.white).withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            color: (color ?? Colors.white).withOpacity(0.6),
            size: 16,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.4),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─── ACCIONES ───
  void _copyToClipboard(String text, int index) async {
    await Clipboard.setData(ClipboardData(text: text));
    setState(() => _copiedFields[index] = true);
    HapticFeedback.mediumImpact();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(
              Icons.check_circle_rounded,
              color: Color(0xFF10B981),
              size: 20,
            ),
            SizedBox(width: 12),
            Text(
              'Copiado al portapapeles',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        backgroundColor: VaultTheme.surface.withOpacity(0.95),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: const Color(0xFF10B981).withOpacity(0.3)),
        ),
        duration: const Duration(seconds: 2),
      ),
    );

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copiedFields[index] = false);
    });
  }

  void _openUrl(String url) {
    // Implementar con url_launcher
    HapticFeedback.mediumImpact();
  }

  void _shareEntry() {
    final notifier = ref.read(vaultNotifierProvider.notifier);
    final buffer = StringBuffer();
    buffer.writeln('🔐 *VaultApp - Exportación*');
    buffer.writeln('━━━━━━━━━━━━━━━━━━━━');
    buffer.writeln('📌 *Título:* ${widget.entry.title}');

    for (var field in widget.entry.fields) {
      final decryptedValue = notifier.decryptField(field.value);
      buffer.writeln('🔹 *${field.label}:* $decryptedValue');
    }

    buffer.writeln('━━━━━━━━━━━━━━━━━━━━');
    buffer.writeln('⚠️ _Información sensible enviada desde VaultApp._');

    Share.share(
      buffer.toString(),
      subject: 'Exportación: ${widget.entry.title}',
    );
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: VaultTheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        title: const Text(
          '¿Eliminar entrada?',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Se eliminará "${widget.entry.title}" permanentemente. Esta acción no se puede deshacer.',
          style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'CANCELAR',
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await ref
                  .read(vaultNotifierProvider.notifier)
                  .deleteEntry(widget.entry.id);
              if (mounted) Navigator.pop(context);
            },
            child: const Text('ELIMINAR'),
          ),
        ],
      ),
    );
  }

  // ─── HELPERS ───
  Widget _buildSectionHeader(String title, IconData icon) {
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

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 1) return 'Ahora';
    if (diff.inHours < 1) return '${diff.inMinutes}m';
    if (diff.inDays < 1) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    if (diff.inDays < 30) return '${(diff.inDays / 7).floor()}sem';
    return '${date.day}/${date.month}';
  }

  bool _isWeakPassword(String? password) {
    if (password == null || password.length < 8) return true;
    final hasUpper = password.contains(RegExp(r'[A-Z]'));
    final hasLower = password.contains(RegExp(r'[a-z]'));
    final hasNumber = password.contains(RegExp(r'[0-9]'));
    final hasSpecial = password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'));
    return !(hasUpper && hasLower && hasNumber && hasSpecial);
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

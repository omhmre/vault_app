import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/entry.dart';
import '../../models/category.dart';
import '../../providers/vault_notifier.dart';
import '../../providers/vault_repository_provider.dart';
import '../../providers/vault_state.dart';
import 'entry_detail_screen.dart';
import 'add_entry_screen.dart';
import 'category_entries_screen.dart';
import '../../core/theme.dart';
import 'create_category_screen.dart';
import '../widgets/vault_icon.dart';
import '../widgets/developer_brand.dart';
import 'about_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with TickerProviderStateMixin {
  Map<int?, int> _entryCounts = {};
  late AnimationController _entranceController;
  late AnimationController _pulseController;
  late AnimationController _scrollController;
  final ScrollController _mainScrollController = ScrollController();
  double _scrollOffset = 0;

  @override
  void initState() {
    super.initState();
    _loadCounts();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _scrollController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _mainScrollController.addListener(() {
      setState(() => _scrollOffset = _mainScrollController.offset);
    });

    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _entranceController.forward();
    });
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _pulseController.dispose();
    _scrollController.dispose();
    _mainScrollController.dispose();
    super.dispose();
  }

  Future<void> _loadCounts() async {
    try {
      final entries = await ref
          .read(vaultRepositoryProvider)
          .getEntriesWithCategories();
      final counts = <int?, int>{};
      for (final entry in entries) {
        final catId = entry.category.value?.id;
        counts[catId] = (counts[catId] ?? 0) + 1;
      }
      if (mounted) setState(() => _entryCounts = counts);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final vaultState = ref.watch(vaultNotifierProvider);
    final vaultNotifier = ref.read(vaultNotifierProvider.notifier);
    final entries = vaultState.entries;
    final allCategories = vaultState.categories;
    final rootCategories = allCategories
        .where((c) => c.parent.value == null)
        .toList();
    final uncategorizedCount = _entryCounts[null] ?? 0;

    ref.listen(vaultNotifierProvider, (_, __) => _loadCounts());

    // Métricas de seguridad
    final totalEntries = entries.length;
    final weakPasswords = entries.where((e) => _isWeakPassword(e.uuid)).length;
    final securityScore = totalEntries > 0
        ? ((totalEntries - weakPasswords) / totalEntries * 100).round()
        : 0;

    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      body: Stack(
        children: [
          // Fondo dinámico con orbes animados
          _buildDynamicBackground(),

          // Efecto de partículas sutiles
          _buildParticleEffect(),

          // Contenido principal
          CustomScrollView(
            controller: _mainScrollController,
            physics: const BouncingScrollPhysics(),
            slivers: [
              // AppBar flotante con glassmorphism
              _buildGlassAppBar(vaultState, vaultNotifier, securityScore, totalEntries, weakPasswords),

              // Sección de Categorías con carrusel horizontal
              if (rootCategories.isNotEmpty) ...[
                _buildSectionHeader('CATEGORÍAS', Icons.grid_view_rounded),
                _buildCategoryCarousel(rootCategories),
                _buildAddCategoryInline(),
              ],

              // Entradas Sin Categoría
              if (uncategorizedCount > 0)
                _buildUncategorizedBanner(uncategorizedCount),

              // Sección Recientes con lista premium
              _buildSectionHeader(
                'RECIENTES',
                Icons.access_time_filled_rounded,
              ),
              if (entries.isEmpty)
                _buildEmptyState()
              else
                _buildRecentEntriesList(entries),

              // Espaciado final
              const SliverToBoxAdapter(child: DeveloperBrand()),
              const SliverPadding(padding: EdgeInsets.only(bottom: 120)),
            ],
          ),
        ],
      ),

      // FAB flotante con efecto de onda
      floatingActionButton: _buildPremiumFAB(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  // ─── BACKGROUND PREMIUM ───
  Widget _buildDynamicBackground() {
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
            // Orbe superior izquierdo
            Positioned(
              top: -100,
              left: -100,
              child: _AnimatedOrb(
                color: VaultTheme.primary.withOpacity(0.12),
                size: 350,
                duration: const Duration(seconds: 8),
              ),
            ),
            // Orbe inferior derecho
            Positioned(
              bottom: -150,
              right: -100,
              child: _AnimatedOrb(
                color: const Color(0xFF8B5CF6).withOpacity(0.08),
                size: 400,
                duration: const Duration(seconds: 10),
              ),
            ),
            // Orbe central sutil
            Positioned(
              top: MediaQuery.of(context).size.height * 0.3,
              right: -50,
              child: _AnimatedOrb(
                color: VaultTheme.secondary.withOpacity(0.06),
                size: 250,
                duration: const Duration(seconds: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildParticleEffect() {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            return CustomPaint(
              painter: _ParticlePainter(
                progress: _pulseController.value,
                color: VaultTheme.primary.withOpacity(0.03),
              ),
            );
          },
        ),
      ),
    );
  }

  // ─── APPBAR GLASS ───
  Widget _buildGlassAppBar(VaultState vaultState, dynamic vaultNotifier, int score, int total, int weak) {
    final opacity = (_scrollOffset / 100).clamp(0.0, 1.0);
    final screenWidth = MediaQuery.of(context).size.width;
    final isNarrow = screenWidth < 400;
    final isVeryNarrow = screenWidth < 340;

    return SliverAppBar(
      expandedHeight: 80,
      floating: true,
      pinned: true,
      elevation: 0,
      centerTitle: false,
      backgroundColor: Colors.transparent,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const VaultIcon(
            size: 32,
            color: VaultTheme.primary,
            animate: true,
          ),
          if (!isVeryNarrow) ...[
            const SizedBox(width: 10),
            const Text(
              'VAULT',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 18,
                letterSpacing: 2,
              ),
            ),
          ],
        ],
      ),
      actions: [
        // Icono de nivel de seguridad (Siempre visible si hay entradas)
        if (total > 0) ...[
          _buildSecurityStatusIcon(score, total, weak, vaultState),
          const SizedBox(width: 4),
        ],

        if (!isNarrow) ...[
          // Acciones completas en pantallas anchas
          _buildAppBarAction(Icons.info_outline_rounded, () {
            HapticFeedback.mediumImpact();
            Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen()));
          }),
          _buildAppBarAction(Icons.settings_outlined, () {
            HapticFeedback.mediumImpact();
            Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
          }),
          if (vaultState.isLoading)
            const _AppBarLoadingIndicator()
          else
            _buildAppBarAction(Icons.sync_rounded, () {
              HapticFeedback.lightImpact();
              ref.read(vaultNotifierProvider.notifier).synchronize();
            }),
        ] else ...[
          // Menú de desbordamiento en pantallas estrechas
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, color: VaultTheme.primary.withOpacity(0.8)),
            color: VaultTheme.surface.withOpacity(0.95),
            offset: const Offset(0, 50),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            onSelected: (val) {
              HapticFeedback.mediumImpact();
              switch (val) {
                case 'about':
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen()));
                  break;
                case 'settings':
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
                  break;
                case 'sync':
                  ref.read(vaultNotifierProvider.notifier).synchronize();
                  break;
              }
            },
            itemBuilder: (ctx) => [
              _buildPopupItem('sync', Icons.sync_rounded, 'Sincronizar', isLoading: vaultState.isLoading),
              _buildPopupItem('settings', Icons.settings_outlined, 'Ajustes'),
              _buildPopupItem('about', Icons.info_outline_rounded, 'Acerca de'),
            ],
          ),
        ],
        
        // Botón de Bloqueo (Siempre visible)
        _buildAppBarAction(Icons.lock_outline_rounded, () {
          HapticFeedback.mediumImpact();
          vaultNotifier.lock();
        }),
        const SizedBox(width: 12),
      ],
      flexibleSpace: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  VaultTheme.background.withOpacity(0.8 * opacity),
                  VaultTheme.background.withOpacity(0.6 * opacity),
                ],
              ),
              border: Border(
                bottom: BorderSide(
                  color: VaultTheme.primary.withOpacity(0.1 * opacity),
                  width: 1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppBarAction(IconData icon, VoidCallback onTap) {
    return IconButton(
      icon: Icon(icon, color: VaultTheme.primary.withOpacity(0.8), size: 22),
      onPressed: onTap,
      splashRadius: 24,
    );
  }

  PopupMenuItem<String> _buildPopupItem(String value, IconData icon, String label, {bool isLoading = false}) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          if (isLoading)
            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: VaultTheme.primary))
          else
            Icon(icon, size: 18, color: Colors.white70),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildSecurityStatusIcon(int score, int total, int weak, VaultState vaultState) {
    final color = _getScoreColor(score);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.mediumImpact();
          _showSecurityStatusSheet(score, total, weak, vaultState);
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withOpacity(0.3), width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _getScoreIcon(score),
                color: color,
                size: 18,
              ),
              const SizedBox(width: 6),
              Text(
                '$score%',
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSecurityStatusSheet(int score, int total, int weak, VaultState vaultState) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          decoration: BoxDecoration(
            color: VaultTheme.background.withOpacity(0.8),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(
              color: Colors.white.withOpacity(0.1),
              width: 1,
            ),
          ),
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              _buildSecurityDashboardContent(vaultState, score, total, weak),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIconButton(IconData icon, VoidCallback onPressed) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.1), width: 1),
          ),
          child: Icon(icon, color: VaultTheme.textSecondary, size: 20),
        ),
      ),
    );
  }

  // ─── DASHBOARD DE SEGURIDAD ───
  Widget _buildSecurityDashboardContent(VaultState vaultState, int score, int total, int weak) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            VaultTheme.surface.withOpacity(0.4),
            VaultTheme.surface.withOpacity(0.2),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _getScoreColor(score).withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'SEGURIDAD DEL VAULT',
                          style: TextStyle(
                            color: VaultTheme.textSecondary.withOpacity(0.8),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2,
                          ),
                        ),
                        const Spacer(),
                        _buildBiometricToggle(vaultState),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '$score%',
                          style: TextStyle(
                            color: _getScoreColor(score),
                            fontSize: 48,
                            fontWeight: FontWeight.w800,
                            height: 1,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          _getScoreLabel(score),
                          style: TextStyle(
                            color: _getScoreColor(score).withOpacity(0.8),
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              _buildCircularScore(score),
            ],
          ),
          if (weak > 0) ...[
            const SizedBox(height: 24),
            _buildWeakPasswordsWarning(weak),
          ],
          const SizedBox(height: 24),
          _buildVaultStats(total, weak),
        ],
      ),
    );
  }

  Widget _buildBiometricToggle(VaultState vaultState) {
    return GestureDetector(
      onTap: () async {
        HapticFeedback.lightImpact();
        if (vaultState.isBiometricsEnabled) {
          await ref.read(vaultNotifierProvider.notifier).disableBiometrics();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Biometría desactivada')),
            );
          }
        } else {
          final success = await ref.read(vaultNotifierProvider.notifier).enableBiometrics();
          if (success && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Biometría activada')),
            );
          }
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: vaultState.isBiometricsEnabled 
              ? VaultTheme.primary.withOpacity(0.15) 
              : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: vaultState.isBiometricsEnabled 
                ? VaultTheme.primary.withOpacity(0.4) 
                : Colors.white.withOpacity(0.1),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.fingerprint_rounded,
              size: 16,
              color: vaultState.isBiometricsEnabled 
                  ? VaultTheme.primary 
                  : VaultTheme.textSecondary.withOpacity(0.5),
            ),
            const SizedBox(width: 6),
            Text(
              vaultState.isBiometricsEnabled ? 'ACTIVA' : 'DESACTIVA',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w900,
                color: vaultState.isBiometricsEnabled 
                    ? VaultTheme.primary 
                    : VaultTheme.textSecondary.withOpacity(0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCircularScore(int score) {
    return SizedBox(
      width: 60,
      height: 60,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: score / 100),
        duration: const Duration(milliseconds: 1500),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) {
          return CustomPaint(
            painter: _CircularProgressPainter(
              progress: value,
              color: _getScoreColor(score),
              backgroundColor: Colors.white.withOpacity(0.1),
              strokeWidth: 6,
            ),
            child: Center(
              child: Icon(
                _getScoreIcon(score),
                color: _getScoreColor(score),
                size: 24,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildWeakPasswordsWarning(int weak) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ATENCIÓN',
                  style: TextStyle(
                    color: Colors.orange.withOpacity(0.8),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                Text(
                  '$weak contraseñas débiles detectadas',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios, color: Colors.orange, size: 14),
        ],
      ),
    );
  }

  Widget _buildVaultStats(int total, int weak) {
    return Row(
      children: [
        _buildStatItem('TOTAL', '$total', VaultTheme.primary),
        const SizedBox(width: 12),
        _buildStatItem('PROTEGIDAS', '${total - weak}', Colors.greenAccent),
        const SizedBox(width: 12),
        _buildStatItem('DÉBILES', '$weak', Colors.orangeAccent),
      ],
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.03),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                color: VaultTheme.textSecondary.withOpacity(0.6),
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }


  // ─── CARRUSEL DE CATEGORÍAS ───
  Widget _buildCategoryCarousel(List<Category> categories) {
    return SliverToBoxAdapter(
      child: SizedBox(
        height: 160,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          physics: const BouncingScrollPhysics(),
          itemCount: categories.length,
          itemBuilder: (context, index) {
            final cat = categories[index];
            final count = _entryCounts[cat.id] ?? 0;
            final delay = index * 0.1;

            return AnimatedBuilder(
              animation: _entranceController,
              builder: (context, child) {
                final value = CurvedAnimation(
                  parent: _entranceController,
                  curve: Interval(
                    0.2 + delay,
                    0.6 + delay,
                    curve: Curves.easeOutCubic,
                  ),
                ).value;

                return Transform.translate(
                  offset: Offset(40 * (1 - value), 0),
                  child: Opacity(
                    opacity: value,
                    child: _buildPremiumCategoryCard(cat, count, index),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }



  Widget _buildPremiumCategoryCard(Category cat, int count, int index) {
    final colors = [
      const Color(0xFF6366F1), // Indigo
      const Color(0xFFEC4899), // Pink
      const Color(0xFFF59E0B), // Amber
      const Color(0xFF10B981), // Emerald
      const Color(0xFF3B82F6), // Blue
      const Color(0xFF8B5CF6), // Violet
    ];
    final accentColor = colors[index % colors.length];

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => CategoryEntriesScreen(category: cat)),
      ),
      onLongPress: () => _showCategoryOptions(cat),
      child: Container(
        width: 140,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accentColor.withOpacity(0.15),
              accentColor.withOpacity(0.05),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: accentColor.withOpacity(0.2), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: accentColor.withOpacity(0.1),
              blurRadius: 12,
              spreadRadius: 2,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          accentColor.withOpacity(0.2),
                          accentColor.withOpacity(0.1),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _getCategoryIcon(cat.name),
                      color: accentColor,
                      size: 24,
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$count',
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          height: 1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        cat.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAddCategoryInline() {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
        child: GestureDetector(
          onTap: _showNewCategoryDialog,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.03),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: VaultTheme.primary.withOpacity(0.2),
                width: 1,
                style: BorderStyle.solid,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.add_rounded,
                  color: VaultTheme.primary.withOpacity(0.8),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'NUEVA CATEGORÍA',
                  style: TextStyle(
                    color: VaultTheme.primary.withOpacity(0.8),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── BANNER SIN CATEGORÍA ───
  Widget _buildUncategorizedBanner(int count) {
    return SliverToBoxAdapter(
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const CategoryEntriesScreen(category: null),
          ),
        ),
        child: Container(
          margin: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.white.withOpacity(0.08),
                Colors.white.withOpacity(0.02),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.inbox_rounded,
                  color: Colors.white70,
                  size: 22,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Sin Categoría',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$count entrada${count == 1 ? '' : 's'}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.5),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: VaultTheme.primary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.chevron_right,
                  color: VaultTheme.primary,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── LISTA DE ENTRADAS PREMIUM ───
  Widget _buildRecentEntriesList(List<Entry> entries) {
    final recentEntries = entries.take(10).toList();

    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        final entry = recentEntries[index];
        final delay = index * 0.05;

        return AnimatedBuilder(
          animation: _entranceController,
          builder: (context, child) {
            final value = CurvedAnimation(
              parent: _entranceController,
              curve: Interval(
                0.3 + delay,
                0.7 + delay,
                curve: Curves.easeOutCubic,
              ),
            ).value;

            return Transform.translate(
              offset: Offset(0, 20 * (1 - value)),
              child: Opacity(
                opacity: value,
                child: _buildPremiumEntryCard(entry),
              ),
            );
          },
        );
      }, childCount: recentEntries.length),
    );
  }

  Widget _buildPremiumEntryCard(Entry entry) {
    final categoryColor = entry.category.value != null
        ? _getCategoryColor(entry.category.value!.id)
        : Colors.white70;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => EntryDetailScreen(entry: entry)),
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              VaultTheme.surface.withOpacity(0.3),
              VaultTheme.surface.withOpacity(0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withOpacity(0.08), width: 1),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // Avatar/Icono del servicio
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          categoryColor.withOpacity(0.2),
                          categoryColor.withOpacity(0.1),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: categoryColor.withOpacity(0.2),
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        entry.title.isNotEmpty
                            ? entry.title[0].toUpperCase()
                            : '?',
                        style: TextStyle(
                          color: categoryColor,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),

                  // Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.access_time_rounded,
                              size: 12,
                              color: Colors.white.withOpacity(0.4),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _formatDate(entry.updatedAt),
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.4),
                                fontSize: 12,
                              ),
                            ),
                            if (entry.category.value != null) ...[
                              const SizedBox(width: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: categoryColor.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  entry.category.value!.name,
                                  style: TextStyle(
                                    color: categoryColor.withOpacity(0.8),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Flecha
                  Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white.withOpacity(0.3),
                    size: 24,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── EMPTY STATE ───
  Widget _buildEmptyState() {
    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.all(40),
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.03),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    VaultTheme.primary.withOpacity(0.2),
                    VaultTheme.primary.withOpacity(0.05),
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.shield_outlined,
                size: 48,
                color: VaultTheme.primary.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Tu bóveda está vacía',
              style: TextStyle(
                color: Colors.white.withOpacity(0.8),
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Crea tu primer secreto para comenzar',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.4),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddEntryScreen()),
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('CREAR ENTRADA'),
              style: ElevatedButton.styleFrom(
                backgroundColor: VaultTheme.primary,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── FAB PREMIUM ───
  Widget _buildPremiumFAB() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [VaultTheme.primary, VaultTheme.primary.withOpacity(0.8)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: VaultTheme.primary.withOpacity(0.4),
            blurRadius: 20,
            spreadRadius: 4,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.mediumImpact();
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddEntryScreen()),
            );
          },
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_rounded, color: Colors.black, size: 24),
                SizedBox(width: 12),
                Text(
                  'NUEVO SECRETO',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    letterSpacing: 1.5,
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
  Widget _buildSectionHeader(String title, IconData icon) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
      sliver: SliverToBoxAdapter(
        child: Row(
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
        ),
      ),
    );
  }

  bool _isWeakPassword(String? password) {
    if (password == null || password.length < 8) return true;
    final hasUpper = password.contains(RegExp(r'[A-Z]'));
    final hasLower = password.contains(RegExp(r'[a-z]'));
    final hasNumber = password.contains(RegExp(r'[0-9]'));
    final hasSpecial = password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'));
    return !(hasUpper && hasLower && hasNumber && hasSpecial);
  }

  Color _getScoreColor(int score) {
    if (score >= 80) return const Color(0xFF10B981);
    if (score >= 50) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  String _getScoreLabel(int score) {
    if (score >= 80) return 'EXCELENTE';
    if (score >= 50) return 'MEJORABLE';
    return 'CRÍTICO';
  }

  IconData _getScoreIcon(int score) {
    if (score >= 80) return Icons.verified_rounded;
    if (score >= 50) return Icons.shield_rounded;
    return Icons.warning_rounded;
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

  void _showCategoryOptions(Category cat) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                VaultTheme.surface.withOpacity(0.9),
                VaultTheme.background.withOpacity(0.95),
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(
                color: VaultTheme.primary.withOpacity(0.2),
                width: 1,
              ),
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    cat.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildBottomSheetAction(
                    icon: Icons.open_in_new_rounded,
                    label: 'Ver entradas',
                    color: VaultTheme.primary,
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CategoryEntriesScreen(category: cat),
                        ),
                      );
                    },
                  ),
                  _buildBottomSheetAction(
                    icon: Icons.edit_outlined,
                    label: 'Editar categoría',
                    color: Colors.white70,
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              CreateCategoryScreen(categoryToEdit: cat),
                        ),
                      );
                    },
                  ),
                  _buildBottomSheetAction(
                    icon: Icons.delete_outline_rounded,
                    label: 'Eliminar categoría',
                    color: Colors.redAccent,
                    onTap: () {
                      Navigator.pop(ctx);
                      _confirmDeleteCategory(cat);
                    },
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomSheetAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color, size: 22),
      ),
      title: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  void _confirmDeleteCategory(Category cat) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: VaultTheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        title: const Text(
          '¿Eliminar categoría?',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Se eliminará "${cat.name}". Las entradas no se borrarán, quedarán sin categoría.',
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
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(vaultNotifierProvider.notifier).deleteCategory(cat.id);
            },
            child: const Text('ELIMINAR'),
          ),
        ],
      ),
    );
  }

  void _showNewCategoryDialog() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreateCategoryScreen()),
    );
  }
}

// ─── PAINTERS Y WIDGETS AUXILIARES ───

class _CircularProgressPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color backgroundColor;
  final double strokeWidth;

  _CircularProgressPainter({
    required this.progress,
    required this.color,
    required this.backgroundColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Background circle
    final bgPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    // Progress arc
    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: [color, color.withOpacity(0.5)],
        startAngle: -math.pi / 2,
        endAngle: -math.pi / 2 + 2 * math.pi * progress,
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _ParticlePainter extends CustomPainter {
  final double progress;
  final Color color;

  _ParticlePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(42);
    final paint = Paint()..color = color;

    for (var i = 0; i < 30; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final radius = random.nextDouble() * 2 + 0.5;
      final opacity = math.sin(progress * 2 * math.pi + i) * 0.5 + 0.5;

      paint.color = color.withOpacity(opacity * 0.5);
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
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

class _AppBarLoadingIndicator extends StatelessWidget {
  const _AppBarLoadingIndicator();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(12),
      child: SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: VaultTheme.primary,
        ),
      ),
    );
  }
}

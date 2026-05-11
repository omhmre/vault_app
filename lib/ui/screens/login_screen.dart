import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vault_app/providers/vault_state.dart';
import '../../providers/vault_notifier.dart';
import '../../core/theme.dart';
import '../widgets/vault_icon.dart';
import '../widgets/developer_brand.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _passwordController = TextEditingController();
  final _focusNode = FocusNode();

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;

  bool _obscurePassword = true;
  bool _isHoveringBiometric = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.2, 1.0, curve: Curves.easeOut),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: const Interval(0.1, 0.8, curve: Curves.easeOutCubic),
          ),
        );

    _scaleAnimation = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack),
      ),
    );

    _animationController.forward();

    // Auto-focus para desktop/web
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (MediaQuery.of(context).size.width > 600) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _passwordController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _handleUnlock() {
    HapticFeedback.mediumImpact();
    final notifier = ref.read(vaultNotifierProvider.notifier);
    notifier.unlockWithPassword(_passwordController.text);
  }

  void _handleBiometric() {
    HapticFeedback.mediumImpact();
    final notifier = ref.read(vaultNotifierProvider.notifier);
    notifier.unlockWithBiometrics().catchError((e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error biométrico: $e'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            backgroundColor: Colors.redAccent.withOpacity(0.9),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final vaultState = ref.watch(vaultNotifierProvider);
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width > 900;
    final isTablet = size.width > 600 && size.width <= 900;

    return Scaffold(
      body: Stack(
        children: [
          // Fondo con orbes animados de gradiente (efecto moderno)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFF0D1117),
                    VaultTheme.background,
                    const Color(0xFF161B22),
                  ],
                ),
              ),
            ),
          ),

          // Orbes decorativos de fondo
          Positioned(
            top: -size.height * 0.2,
            left: -size.width * 0.2,
            child: _AnimatedOrb(
              color: VaultTheme.primary.withOpacity(0.15),
              size: size.width * 0.8,
            ),
          ),
          Positioned(
            bottom: -size.height * 0.15,
            right: -size.width * 0.15,
            child: _AnimatedOrb(
              color: VaultTheme.secondary.withOpacity(0.1),
              size: size.width * 0.6,
            ),
          ),

          // Contenido principal
          Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 48.0 : 24.0,
                vertical: 24.0,
              ),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: ScaleTransition(
                    scale: _scaleAnimation,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: isDesktop
                            ? 480
                            : (isTablet ? 420 : double.infinity),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                          child: Container(
                            padding: EdgeInsets.all(isDesktop ? 48 : 32),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  VaultTheme.surface.withOpacity(0.25),
                                  VaultTheme.surface.withOpacity(0.15),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(
                                color: VaultTheme.primary.withOpacity(0.15),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.3),
                                  blurRadius: 40,
                                  spreadRadius: 8,
                                  offset: const Offset(0, 16),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Logo/Icono con animación de pulso sutil
                                _buildAnimatedIcon(),

                                const SizedBox(height: 28),

                                // Título principal
                                Text(
                                  'VAULT',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(
                                        color: VaultTheme.primary,
                                        fontSize: isDesktop ? 32 : 26,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 4,
                                      ),
                                  textAlign: TextAlign.center,
                                ),

                                const SizedBox(height: 8),

                                // Subtítulo
                                Text(
                                  'Zero-Knowledge Encryption',
                                  style: TextStyle(
                                    color: VaultTheme.secondary.withOpacity(
                                      0.8,
                                    ),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 1.5,
                                  ),
                                  textAlign: TextAlign.center,
                                ),

                                const SizedBox(height: 40),

                                // Campo de contraseña modernizado
                                _buildPasswordField(vaultState),

                                const SizedBox(height: 24),

                                // Indicador de error
                                if (vaultState.error != null) ...[
                                  _buildErrorBanner(vaultState.error!),
                                  const SizedBox(height: 20),
                                ],

                                // Botón principal DESBLOQUEAR
                                _buildUnlockButton(vaultState),

                                const SizedBox(height: 20),

                                // Separador
                                _buildDivider(),

                                const SizedBox(height: 20),

                                // Botón biométrico con efecto hover
                                _buildBiometricButton(),

                                const SizedBox(height: 16),

                                // Hint de seguridad
                                Text(
                                  '🔒 Tus datos nunca salen de este dispositivo',
                                  style: TextStyle(
                                    color: VaultTheme.secondary.withOpacity(0.5),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w400,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const DeveloperBrand(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedIcon() {
    return const VaultIcon(
      size: 100,
      color: VaultTheme.primary,
      animate: true,
    );
  }

  Widget _buildPasswordField(VaultState vaultState) {
    return TextField(
      controller: _passwordController,
      focusNode: _focusNode,
      obscureText: _obscurePassword,
      style: const TextStyle(
        color: Colors.white,
        letterSpacing: 3,
        fontSize: 16,
        fontWeight: FontWeight.w500,
      ),
      onSubmitted: (_) => _handleUnlock(),
      decoration: InputDecoration(
        labelText: 'Contraseña Maestra',
        labelStyle: TextStyle(
          color: VaultTheme.secondary.withOpacity(0.7),
          fontSize: 14,
        ),
        hintText: '••••••••••••',
        hintStyle: TextStyle(
          color: Colors.white.withOpacity(0.2),
          letterSpacing: 3,
        ),
        prefixIcon: Icon(
          Icons.key_rounded,
          color: VaultTheme.secondary.withOpacity(0.7),
          size: 22,
        ),
        suffixIcon: IconButton(
          icon: Icon(
            _obscurePassword
                ? Icons.visibility_off_rounded
                : Icons.visibility_rounded,
            color: VaultTheme.secondary.withOpacity(0.6),
            size: 22,
          ),
          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
          splashRadius: 20,
        ),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: VaultTheme.primary.withOpacity(0.1),
            width: 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: VaultTheme.primary.withOpacity(0.4),
            width: 2,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),
      ),
    );
  }

  Widget _buildErrorBanner(String error) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.redAccent.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.redAccent.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: Colors.redAccent,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    error,
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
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

  Widget _buildUnlockButton(VaultState vaultState) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: vaultState.isLoading ? null : _handleUnlock,
        style: ElevatedButton.styleFrom(
          backgroundColor: VaultTheme.primary,
          foregroundColor: Colors.black,
          elevation: 8,
          shadowColor: VaultTheme.primary.withOpacity(0.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        child: vaultState.isLoading
            ? const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.lock_open_rounded, size: 20),
                  SizedBox(width: 12),
                  Text(
                    'DESBLOQUEAR BÓVEDA',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildDivider() {
    return Row(
      children: [
        Expanded(
          child: Divider(
            color: VaultTheme.secondary.withOpacity(0.2),
            thickness: 1,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'O',
            style: TextStyle(
              color: VaultTheme.secondary.withOpacity(0.5),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Divider(
            color: VaultTheme.secondary.withOpacity(0.2),
            thickness: 1,
          ),
        ),
      ],
    );
  }

  Widget _buildBiometricButton() {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHoveringBiometric = true),
      onExit: (_) => setState(() => _isHoveringBiometric = false),
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: OutlinedButton.icon(
          onPressed: _handleBiometric,
          icon: Icon(
            Icons.fingerprint_rounded,
            color: _isHoveringBiometric
                ? VaultTheme.primary
                : VaultTheme.secondary.withOpacity(0.8),
            size: 24,
          ),
          label: Text(
            'BIOMETRÍA',
            style: TextStyle(
              color: _isHoveringBiometric
                  ? VaultTheme.primary
                  : VaultTheme.secondary.withOpacity(0.8),
              fontSize: 15,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.5,
            ),
          ),
          style: OutlinedButton.styleFrom(
            side: BorderSide(
              color: _isHoveringBiometric
                  ? VaultTheme.primary.withOpacity(0.5)
                  : VaultTheme.secondary.withOpacity(0.2),
              width: 1.5,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      ),
    );
  }
}

// Widget de orbe decorativo animado
class _AnimatedOrb extends StatefulWidget {
  final Color color;
  final double size;

  const _AnimatedOrb({required this.color, required this.size});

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
    _controller = AnimationController(
      duration: const Duration(seconds: 10),
      vsync: this,
    )..repeat(reverse: true);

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
                  widget.color.withOpacity(0.1),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.4, 1.0],
              ),
            ),
          ),
        );
      },
    );
  }
}

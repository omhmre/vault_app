import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme.dart';
import '../widgets/vault_icon.dart';
import '../widgets/developer_brand.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> with TickerProviderStateMixin {
  late AnimationController _entranceController;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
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
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(),
      body: Stack(
        children: [
          _buildDynamicBackground(),
          _buildContent(),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: Padding(
        padding: const EdgeInsets.all(8.0),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
        ),
      ),
      title: Text(
        'ACERCA DE',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          letterSpacing: 2,
          color: Colors.white.withOpacity(0.9),
        ),
      ),
      centerTitle: true,
    );
  }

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
            Positioned(
              top: -100,
              right: -50,
              child: _buildBlurOrb(VaultTheme.primary.withOpacity(0.1), 300),
            ),
            Positioned(
              bottom: -50,
              left: -50,
              child: _buildBlurOrb(const Color(0xFF8B5CF6).withOpacity(0.08), 250),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBlurOrb(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, Colors.transparent],
        ),
      ),
    );
  }

  Widget _buildContent() {
    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            
            // Logo Animado
            Center(
              child: Hero(
                tag: 'vault_logo',
                child: VaultIcon(
                  size: 120,
                  color: VaultTheme.primary,
                  animate: true,
                ),
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Título y Versión
            AnimatedBuilder(
              animation: _entranceController,
              builder: (context, child) {
                final fade = CurvedAnimation(
                  parent: _entranceController,
                  curve: const Interval(0.2, 0.5, curve: Curves.easeOut),
                ).value;
                return Opacity(
                  opacity: fade,
                  child: Column(
                    children: [
                      const Text(
                        'VAULT APP',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 6,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'VERSIÓN 1.0.0+1',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2,
                          color: VaultTheme.primary.withOpacity(0.8),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 48),
            
            // Tarjetas de Información
            _buildInfoCard(
              'Seguridad Blindada',
              'Cifrado de extremo a extremo con algoritmos de grado militar (AES-256 + Argon2). Tus llaves nunca abandonan este dispositivo.',
              Icons.security_rounded,
              VaultTheme.primary,
              0.3,
            ),
            
            _buildInfoCard(
              'Zero-Knowledge',
              'Ni siquiera nosotros podemos ver tus datos. Todo se procesa localmente bajo el modelo de confianza cero.',
              Icons.visibility_off_rounded,
              const Color(0xFF8B5CF6),
              0.4,
            ),
            
            _buildInfoCard(
              'Tecnología Moderna',
              'Construido con Flutter, Riverpod para el estado y Isar como base de datos NoSQL de alto rendimiento.',
              Icons.bolt_rounded,
              const Color(0xFFF59E0B),
              0.5,
            ),

            const SizedBox(height: 32),
            
            // Branding de Desarrollador
            const DeveloperBrand(),
            
            const SizedBox(height: 12),
            
            // Botones de Enlace
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildSocialButton(
                  Icons.phone_iphone_rounded,
                  'WhatsApp',
                  () => _launchURL('https://wa.me/584123597402'),
                ),
                const SizedBox(width: 20),
                _buildSocialButton(
                  Icons.code_rounded,
                  'GitHub',
                  () => _launchURL('https://github.com'),
                ),
                const SizedBox(width: 20),
                _buildSocialButton(
                  Icons.mail_outline_rounded,
                  'Email',
                  () => _launchURL('mailto:soporte@vaultapp.com'),
                ),
              ],
            ),
            
            const SizedBox(height: 40),
            
            // Footer Legal sutil
            Text(
              '© 2026 VaultApp. Todos los derechos reservados.\nPrivacidad y Seguridad ante todo.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.3),
                fontSize: 11,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(String title, String desc, IconData icon, Color color, double intervalStart) {
    return AnimatedBuilder(
      animation: _entranceController,
      builder: (context, child) {
        final slide = CurvedAnimation(
          parent: _entranceController,
          curve: Interval(intervalStart, intervalStart + 0.3, curve: Curves.easeOutCubic),
        ).value;

        return Transform.translate(
          offset: Offset(0, 40 * (1 - slide)),
          child: Opacity(
            opacity: slide,
            child: Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    VaultTheme.surface.withOpacity(0.3),
                    VaultTheme.surface.withOpacity(0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: color.withOpacity(0.15),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(icon, color: color, size: 28),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          desc,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.white.withOpacity(0.5),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSocialButton(IconData icon, String label, VoidCallback onPressed) {
    return Column(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withOpacity(0.1)),
            color: Colors.white.withOpacity(0.05),
          ),
          child: IconButton(
            icon: Icon(icon, color: Colors.white70, size: 22),
            onPressed: onPressed,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.4),
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }

  Future<void> _launchURL(String urlString) async {
    final Uri url = Uri.parse(urlString);
    HapticFeedback.lightImpact();
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir el enlace')),
        );
      }
    }
  }
}

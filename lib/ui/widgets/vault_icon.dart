import 'package:flutter/material.dart';

/// Icono oficial de VaultApp: Usa el recurso icono.png de assets
/// Se puede usar como widget independiente o como icono en cualquier tamaño
class VaultIcon extends StatelessWidget {
  final double size;
  final Color? color; // Color opcional para tintar el icono si es necesario
  final bool animate;

  const VaultIcon({
    super.key,
    this.size = 40,
    this.color,
    this.animate = false,
  });

  @override
  Widget build(BuildContext context) {
    if (animate) {
      return _AnimatedVaultIcon(size: size, color: color);
    }

    return Image.asset(
      'assets/images/icono.png',
      width: size,
      height: size,
      color: color,
      fit: BoxFit.contain,
    );
  }
}

/// Versión animada con pulso sutil para el logo de marca
class _AnimatedVaultIcon extends StatefulWidget {
  final double size;
  final Color? color;

  const _AnimatedVaultIcon({required this.size, this.color});

  @override
  State<_AnimatedVaultIcon> createState() => _AnimatedVaultIconState();
}

class _AnimatedVaultIconState extends State<_AnimatedVaultIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);
    
    _animation = Tween<double>(begin: 0.92, end: 1.0).animate(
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
          child: Image.asset(
            'assets/images/icono.png',
            width: widget.size,
            height: widget.size,
            color: widget.color,
            fit: BoxFit.contain,
          ),
        );
      },
    );
  }
}

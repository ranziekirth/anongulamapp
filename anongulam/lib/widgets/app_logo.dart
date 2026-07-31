import 'package:flutter/material.dart';

/// The app logo, breathing with a slow, subtle pulse.
///
/// Shared by the splash and login screens so the animation stays identical.
class PulsingLogo extends StatefulWidget {
  final double size;

  /// How far the logo grows at the top of the pulse (1.04 = 4% bigger).
  final double maxScale;
  final Duration duration;

  /// Optional decoration drawn behind the logo (e.g. the splash's white disc).
  final Decoration? backdrop;
  final EdgeInsetsGeometry padding;

  const PulsingLogo({
    super.key,
    this.size = 120,
    this.maxScale = 1.05,
    this.duration = const Duration(milliseconds: 1600),
    this.backdrop,
    this.padding = EdgeInsets.zero,
  });

  @override
  State<PulsingLogo> createState() => _PulsingLogoState();
}

class _PulsingLogoState extends State<PulsingLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    duration: widget.duration,
    vsync: this,
  )..repeat(reverse: true);

  late final Animation<double> _scale = Tween<double>(
    begin: 1.0,
    end: widget.maxScale,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Container(
        width: widget.size,
        height: widget.size,
        padding: widget.padding,
        decoration: widget.backdrop,
        child: Image.asset(
          'assets/logo/logo.png',
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Center(
            child: Text('🍽️', style: TextStyle(fontSize: 56)),
          ),
        ),
      ),
    );
  }
}

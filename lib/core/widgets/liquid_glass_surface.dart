import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Zero-lag translucent Liquid Glass card rendered with a RepaintBoundary,
/// directional frosted gradient fill, and a single-pass specular rim stroke
/// (zero backdrop reads and zero triangle mesh generation during scroll).
class LiquidGlassCard extends StatelessWidget {
  const LiquidGlassCard({
    super.key,
    required this.child,
    this.borderRadius = 16,
    this.fallbackColor,
    this.padding,
  });

  final Widget child;
  final double borderRadius;
  final Color? fallbackColor;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final money = context.moneyColors;
    final content = padding != null
        ? Padding(padding: padding!, child: child)
        : child;

    if (!money.isGlass) {
      return Card(color: fallbackColor, child: content);
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return RepaintBoundary(
      child: LiquidGlassSurface(
        borderRadius: borderRadius,
        isDark: isDark,
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(borderRadius),
          clipBehavior: Clip.antiAlias,
          child: content,
        ),
      ),
    );
  }
}

/// Fast single-pass specular-lit translucent glass container.
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    required this.isDark,
    this.borderRadius = 16,
    this.elevationShadow = true,
  });

  final Widget child;
  final bool isDark;
  final double borderRadius;
  final bool elevationShadow;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final fillColors = isDark
        ? const [Color(0x88243248), Color(0x66162132)]
        : const [Color(0xB8FFFFFF), Color(0x88F2F7FD)];

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: fillColors,
        ),
        boxShadow: elevationShadow
            ? [
                BoxShadow(
                  color: isDark
                      ? const Color(0x36000000)
                      : const Color(0x160F172A),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: CustomPaint(
        foregroundPainter: _SpecularRimPainter(
          borderRadius: borderRadius,
          isDark: isDark,
        ),
        child: child,
      ),
    );
  }
}

class _SpecularRimPainter extends CustomPainter {
  const _SpecularRimPainter({
    required this.borderRadius,
    required this.isDark,
  });

  final double borderRadius;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.6),
      Radius.circular(borderRadius),
    );
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0.0, 0.35, 0.72, 1.0],
        colors: isDark
            ? const [
                Color(0x6EFFFFFF),
                Color(0x22FFFFFF),
                Color(0x186BE5D3),
                Color(0x456BE5D3),
              ]
            : const [
                Color(0xF5FFFFFF),
                Color(0x70FFFFFF),
                Color(0x40FFFFFF),
                Color(0xB5FFFFFF),
              ],
      ).createShader(rect);
    canvas.drawRRect(rrect, rimPaint);
  }

  @override
  bool shouldRepaint(covariant _SpecularRimPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius || oldDelegate.isDark != isDark;
}

/// Static luminous ambient backdrop with soft glowing orbs behind Liquid Glass
/// surfaces, wrapped in a RepaintBoundary so scrolling stays 60/120fps.
class LiquidGlassBackdrop extends StatelessWidget {
  const LiquidGlassBackdrop({
    super.key,
    required this.gradientColors,
    required this.isDark,
    required this.child,
  });

  final List<Color> gradientColors;
  final bool isDark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientColors,
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  top: -90,
                  right: -60,
                  child: _GlowOrb(
                    size: 280,
                    color: (isDark
                            ? const Color(0xFF5DB8A6)
                            : const Color(0xFF7EC8E3))
                        .withValues(alpha: isDark ? 0.24 : 0.45),
                  ),
                ),
                Positioned(
                  top: 220,
                  left: -100,
                  child: _GlowOrb(
                    size: 260,
                    color: (isDark
                            ? AppColors.primary
                            : const Color(0xFFF4B69C))
                        .withValues(alpha: isDark ? 0.22 : 0.42),
                  ),
                ),
                Positioned(
                  bottom: -80,
                  right: -40,
                  child: _GlowOrb(
                    size: 300,
                    color: (isDark
                            ? const Color(0xFF4C6EF5)
                            : const Color(0xFFA3DFD2))
                        .withValues(alpha: isDark ? 0.20 : 0.45),
                  ),
                ),
              ],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}

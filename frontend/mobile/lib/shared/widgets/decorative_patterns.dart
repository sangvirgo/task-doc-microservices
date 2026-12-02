// lib/shared/widgets/decorative_patterns.dart

import 'package:flutter/material.dart';
import '../app_theme.dart';

/// Renders the iconic Slack 4-color hashmark logo with vibrant rounded capsules and dots.
class SlackLogoIcon extends StatelessWidget {
  const SlackLogoIcon({
    super.key,
    this.size = 48,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SlackLogoPainter(),
      ),
    );
  }
}

class _SlackLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 100.0;

    // Slack 4 Colors
    final bluePaint = Paint()
      ..color = const Color(0xFF36C5F0)
      ..style = PaintingStyle.fill;
    final greenPaint = Paint()
      ..color = const Color(0xFF2EB67D)
      ..style = PaintingStyle.fill;
    final yellowPaint = Paint()
      ..color = const Color(0xFFECB22E)
      ..style = PaintingStyle.fill;
    final redPaint = Paint()
      ..color = const Color(0xFFE01E5A)
      ..style = PaintingStyle.fill;

    // Helper for rounded capsule
    void drawCapsule(Paint paint, double l, double t, double w, double h, double r) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(l * scale, t * scale, w * scale, h * scale),
          Radius.circular(r * scale),
        ),
        paint,
      );
    }

    // Helper for circle dot
    void drawCircle(Paint paint, double cx, double cy, double r) {
      canvas.drawCircle(Offset(cx * scale, cy * scale), r * scale, paint);
    }

    // Top Blue Pill & Red Dot
    drawCapsule(bluePaint, 37.5, 10, 15, 35, 7.5);
    drawCircle(bluePaint, 22.5, 20, 7.5);

    // Right Green Pill & Blue Dot
    drawCapsule(greenPaint, 55, 37.5, 35, 15, 7.5);
    drawCircle(greenPaint, 80, 22.5, 7.5);

    // Bottom Yellow Pill & Green Dot
    drawCapsule(yellowPaint, 47.5, 55, 15, 35, 7.5);
    drawCircle(yellowPaint, 77.5, 80, 7.5);

    // Left Red Pill & Yellow Dot
    drawCapsule(redPaint, 10, 47.5, 35, 15, 7.5);
    drawCircle(redPaint, 20, 77.5, 7.5);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Ambient glowing mesh orb positioned in background behind hero sections or cards.
class MeshAmbientGlow extends StatelessWidget {
  const MeshAmbientGlow({
    super.key,
    this.color1 = const Color(0xFF611F69),
    this.color2 = const Color(0xFF0284C7),
    this.opacity = 0.12,
    this.radius = 180,
  });

  final Color color1;
  final Color color2;
  final double opacity;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: radius * 2,
        height: radius * 2,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color1.withValues(alpha: opacity),
              color2.withValues(alpha: opacity * 0.6),
              Colors.transparent,
            ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
      ),
    );
  }
}

/// Subtle dot-matrix pattern background that gives a high-tech modern feel.
class DotGridBackground extends StatelessWidget {
  const DotGridBackground({
    super.key,
    required this.child,
    this.dotColor = const Color(0x150F172A),
    this.spacing = 24.0,
    this.dotRadius = 1.2,
  });

  final Widget child;
  final Color dotColor;
  final double spacing;
  final double dotRadius;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DotGridPainter(
        dotColor: dotColor,
        spacing: spacing,
        dotRadius: dotRadius,
      ),
      child: child,
    );
  }
}

class _DotGridPainter extends CustomPainter {
  _DotGridPainter({
    required this.dotColor,
    required this.spacing,
    required this.dotRadius,
  });

  final Color dotColor;
  final double spacing;
  final double dotRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = dotColor
      ..style = PaintingStyle.fill;

    for (double x = spacing / 2; x < size.width; x += spacing) {
      for (double y = spacing / 2; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), dotRadius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) =>
      oldDelegate.dotColor != dotColor ||
      oldDelegate.spacing != spacing ||
      oldDelegate.dotRadius != dotRadius;
}

/// A luxury Frosted Glass Card with subtle border and elevation.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = 16,
    this.borderColor,
    this.gradient,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? borderColor;
  final Gradient? gradient;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final border = Border.all(
      color: borderColor ?? AppColors.border,
      width: 1.2,
    );

    final card = Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceMedium,
        gradient: gradient ??
            const LinearGradient(
              colors: [Color(0xFFFFFFFF), Color(0xFFF5F3FF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
        borderRadius: BorderRadius.circular(borderRadius),
        border: border,
        boxShadow: AppShadows.cardElevation,
      ),
      padding: padding,
      child: child,
    );

    if (onTap != null) {
      return Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(borderRadius),
          splashColor: AppColors.primary.withValues(alpha: 0.08),
          highlightColor: AppColors.primaryLight.withValues(alpha: 0.04),
          child: card,
        ),
      );
    }

    return card;
  }
}

/// Premium Gradient Button with smooth tactile feedback, loading spinner, and ambient glow.
class GradientPillButton extends StatefulWidget {
  const GradientPillButton({
    super.key,
    required this.onPressed,
    required this.text,
    this.icon,
    this.isLoading = false,
    this.gradient,
    this.height = 50,
    this.borderRadius = 14,
    this.elevation = true,
  });

  final VoidCallback? onPressed;
  final String text;
  final IconData? icon;
  final bool isLoading;
  final Gradient? gradient;
  final double height;
  final double borderRadius;
  final bool elevation;

  @override
  State<GradientPillButton> createState() => _GradientPillButtonState();
}

class _GradientPillButtonState extends State<GradientPillButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.97).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool disabled = widget.onPressed == null || widget.isLoading;
    final effectiveGradient = widget.gradient ?? AppGradients.primaryButton;

    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) => Transform.scale(
        scale: _scaleAnimation.value,
        child: child,
      ),
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(
          gradient: disabled
              ? const LinearGradient(
                  colors: [
                    AppColors.surfaceLight,
                    AppColors.surfaceMedium,
                  ],
                )
              : effectiveGradient,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          boxShadow: (!disabled && widget.elevation)
              ? AppShadows.primaryGlow
              : null,
          border: Border.all(
            color: disabled
                ? AppColors.border
                : Colors.white.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: InkWell(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            onTapDown: disabled ? null : (_) => _animController.forward(),
            onTapUp: disabled ? null : (_) => _animController.reverse(),
            onTapCancel: disabled ? null : () => _animController.reverse(),
            onTap: widget.onPressed,
            splashColor: Colors.white.withValues(alpha: 0.15),
            highlightColor: Colors.transparent,
            child: Center(
              child: widget.isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.icon != null) ...[
                          Icon(
                            widget.icon,
                            color: Colors.white,
                            size: 19,
                          ),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          widget.text,
                          style: const TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A pulsing glowing live status dot (for IN_PROGRESS tasks or online state).
class PulsingStatusDot extends StatefulWidget {
  const PulsingStatusDot({
    super.key,
    this.color = AppColors.onlineGreen,
    this.size = 8.0,
  });

  final Color color;
  final double size;

  @override
  State<PulsingStatusDot> createState() => _PulsingStatusDotState();
}

class _PulsingStatusDotState extends State<PulsingStatusDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final glowScale = 1.0 + (_controller.value * 0.6);
        final glowAlpha = (1.0 - _controller.value) * 0.45;
        return Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: widget.size * 2.2 * glowScale,
              height: widget.size * 2.2 * glowScale,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withValues(alpha: glowAlpha),
              ),
            ),
            Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color,
                boxShadow: [
                  BoxShadow(
                    color: widget.color.withValues(alpha: 0.6),
                    blurRadius: 4,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Animated luxury orbital rings with rotating gradient arcs for hero sections.
class LuxuryOrbitalRings extends StatefulWidget {
  const LuxuryOrbitalRings({
    super.key,
    required this.child,
    this.size = 120,
  });

  final Widget child;
  final double size;

  @override
  State<LuxuryOrbitalRings> createState() => _LuxuryOrbitalRingsState();
}

class _LuxuryOrbitalRingsState extends State<LuxuryOrbitalRings>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer rotating ring
          AnimatedBuilder(
            animation: _animController,
            builder: (context, _) => Transform.rotate(
              angle: _animController.value * 2 * 3.14159,
              child: Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.18),
                    width: 1.2,
                  ),
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.slackCyan,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.slackCyan,
                          blurRadius: 6,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Middle counter-rotating ring
          AnimatedBuilder(
            animation: _animController,
            builder: (context, _) => Transform.rotate(
              angle: -_animController.value * 2 * 3.14159 * 1.5,
              child: Container(
                width: widget.size * 0.82,
                height: widget.size * 0.82,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.22),
                    width: 1,
                  ),
                ),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.accent,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accent,
                          blurRadius: 6,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Inner pulsing ambient glow
          Container(
            width: widget.size * 0.68,
            height: widget.size * 0.68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  blurRadius: 20,
                  spreadRadius: 4,
                ),
              ],
            ),
          ),

          // Center Child Widget
          widget.child,
        ],
      ),
    );
  }
}

/// Floating luxury feature ticker chip (e.g. 🔒 Enterprise Vault, ⚡ Real-Time Sync)
class LuxuryFeatureTicker extends StatelessWidget {
  const LuxuryFeatureTicker({super.key});

  @override
  Widget build(BuildContext context) {
    const badges = [
      (Icons.security_rounded, 'Mã hóa TLS 1.3', AppColors.slackGreen),
      (Icons.bolt_rounded, 'Đồng bộ thời gian thực', AppColors.accent),
      (Icons.shield_rounded, 'Phân quyền vai trò', AppColors.slackCyan),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: badges.map((b) {
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 5),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  b.$3.withValues(alpha: 0.14),
                  b.$3.withValues(alpha: 0.06),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: b.$3.withValues(alpha: 0.40),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: b.$3.withValues(alpha: 0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(b.$1, size: 15, color: b.$3),
                const SizedBox(width: 6),
                Text(
                  b.$2,
                  style: const TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    letterSpacing: 0.1,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

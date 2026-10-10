import 'package:flutter/material.dart';

/// Energetic modern button with gradient, neon glow & tactile micro-animations
class BrutalistButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isFullWidth;
  final bool isOutlined;
  final bool isDanger;
  final bool isSecondary;
  final Gradient? gradient;
  final IconData? icon;
  final Widget? prefixWidget;
  final double? height;
  final double borderRadius;

  const BrutalistButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.isFullWidth = false,
    this.isOutlined = false,
    this.isDanger = false,
    this.isSecondary = false,
    this.gradient,
    this.icon,
    this.prefixWidget,
    this.height,
    this.borderRadius = 16.0,
  });

  @override
  State<BrutalistButton> createState() => _BrutalistButtonState();
}

class _BrutalistButtonState extends State<BrutalistButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 0.97).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final Color fg;
    final Color? bg;
    final Gradient? activeGradient;
    final Border? border;
    final List<BoxShadow>? shadows;

    if (widget.isDanger) {
      bg = widget.isOutlined
          ? const Color(0xFFFF453A).withValues(alpha: 0.15)
          : const Color(0xFFFF453A);
      fg = widget.isOutlined ? const Color(0xFFFF453A) : Colors.white;
      activeGradient = null;
      border = null;
      shadows = null;
    } else if (widget.isOutlined) {
      bg = isDark
          ? Colors.white.withValues(alpha: 0.08)
          : Colors.black.withValues(alpha: 0.05);
      fg = isDark ? Colors.white : Colors.black;
      activeGradient = null;
      border = null;
      shadows = null;
    } else if (widget.isSecondary) {
      bg = isDark
          ? const Color(0xFF2C2C2E).withValues(alpha: 0.7)
          : const Color(0xFFE5E5EA).withValues(alpha: 0.7);
      fg = isDark ? Colors.white : Colors.black;
      activeGradient = null;
      border = null;
      shadows = null;
    } else {
      // Primary Minimalist Translucent / Solid Button
      activeGradient = widget.gradient;
      bg = activeGradient != null
          ? null
          : (isDark ? Colors.white : Colors.black);
      fg = isDark ? Colors.black : Colors.white;
      border = null;
      shadows = [
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.06),
          blurRadius: 14,
          offset: const Offset(0, 4),
        )
      ];
    }

    Widget content = widget.isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: fg,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.prefixWidget != null) ...[
                widget.prefixWidget!,
                const SizedBox(width: 10),
              ] else if (widget.icon != null) ...[
                Icon(widget.icon, size: 20, color: fg),
                const SizedBox(width: 8),
              ],
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: fg,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          );

    return GestureDetector(
      onTapDown: (_) {
        if (widget.onPressed != null && !widget.isLoading) _controller.forward();
      },
      onTapUp: (_) {
        _controller.reverse();
        if (widget.onPressed != null && !widget.isLoading) widget.onPressed!();
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(
        scale: _scaleAnim,
        child: Container(
          width: widget.isFullWidth ? double.infinity : null,
          height: widget.height ?? 54,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            color: bg,
            gradient: activeGradient,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: border,
            boxShadow: shadows,
          ),
          child: Center(child: content),
        ),
      ),
    );
  }
}

/// Energetic Icon Button
class BrutalistIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final bool isActive;
  final double size;
  final Color? color;

  const BrutalistIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.isActive = false,
    this.size = 44,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: isActive
                ? (isDark ? Colors.white.withValues(alpha: 0.2) : Colors.black.withValues(alpha: 0.1))
                : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05)),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            size: size * 0.48,
            color: color ?? (isDark ? Colors.white : Colors.black),
          ),
        ),
      ),
    );
  }
}


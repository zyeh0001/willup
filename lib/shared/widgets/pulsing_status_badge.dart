import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';

class PulsingStatusBadge extends StatefulWidget {
  const PulsingStatusBadge({
    super.key,
    required this.color,
    required this.label,
    this.labelStyle,
    this.dotColor = AppColorsNew.textOnPrimary,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppTokens.s2,
      vertical: AppTokens.s1 / 2,
    ),
    this.duration = const Duration(seconds: 2),
  });

  final Color color;
  final String label;
  final TextStyle? labelStyle;
  final Color dotColor;
  final EdgeInsetsGeometry padding;
  final Duration duration;

  @override
  State<PulsingStatusBadge> createState() => _PulsingStatusBadgeState();
}

class _PulsingStatusBadgeState extends State<PulsingStatusBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..repeat(reverse: true);
    _pulse = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: widget.padding,
      decoration: BoxDecoration(
        color: widget.color,
        borderRadius: BorderRadius.circular(AppTokens.rFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _pulse,
            builder: (context, child) {
              final scale = 0.8 + (_pulse.value * 0.4);
              final opacity = 0.6 + (_pulse.value * 0.4);
              return Opacity(
                opacity: opacity,
                child: Transform.scale(scale: scale, child: child),
              );
            },
            child: Container(
              width: AppTokens.sizePulse,
              height: AppTokens.sizePulse,
              decoration: BoxDecoration(
                color: widget.dotColor,
                borderRadius: BorderRadius.circular(AppTokens.rFull),
              ),
            ),
          ),
          SizedBox(width: AppTokens.s1),
          Text(
            widget.label,
            style:
                widget.labelStyle ??
                theme.textTheme.labelSmall?.copyWith(
                  color: AppColorsNew.textOnPrimary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                ),
          ),
        ],
      ),
    );
  }
}

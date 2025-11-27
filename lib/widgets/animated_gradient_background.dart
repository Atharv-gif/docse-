import 'package:flutter/material.dart';

class AnimatedGradientBackground extends StatefulWidget {
  final Widget child;
  final bool isDarkTheme;

  const AnimatedGradientBackground({
    super.key,
    required this.child,
    required this.isDarkTheme,
  });

  @override
  State<AnimatedGradientBackground> createState() =>
      _AnimatedGradientBackgroundState();
}

class _AnimatedGradientBackgroundState extends State<AnimatedGradientBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  // Light blue shades for light theme
  static const List<Color> _lightThemeColors = [
    Color(0xFFE3F2FD), // Very light blue
    Color(0xFFBBDEFB), // Light blue
    Color(0xFF90CAF9), // Medium light blue
    Color(0xFFE1F5FE), // Cyan-ish light blue
  ];

  // Dark purple shades for dark theme
  static const List<Color> _darkThemeColors = [
    Color(0xFF1A1A2E), // Deep dark blue-purple
    Color(0xFF16213E), // Dark navy purple
    Color(0xFF0F3460), // Medium dark blue
    Color(0xFF1F1B24), // Dark purple-grey
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 10),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _lerpColor(List<Color> colors, double t) {
    final colorCount = colors.length;
    final index = (t * (colorCount - 1)).floor();
    final nextIndex = (index + 1) % colorCount;
    final localT = (t * (colorCount - 1)) - index;

    return Color.lerp(colors[index], colors[nextIndex], localT)!;
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.isDarkTheme ? _darkThemeColors : _lightThemeColors;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // Create smooth color transitions
        final color1 = _lerpColor(colors, _controller.value);
        final color2 = _lerpColor(colors, (_controller.value + 0.33) % 1.0);
        final color3 = _lerpColor(colors, (_controller.value + 0.66) % 1.0);

        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color1, color2, color3],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

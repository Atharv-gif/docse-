import 'dart:math';
import 'package:flutter/material.dart';

class WaterGlassWidget extends StatefulWidget {
  final double percentage; // 0.0 to 1.0
  final Color color;

  const WaterGlassWidget({
    super.key,
    required this.percentage,
    required this.color,
  });

  @override
  State<WaterGlassWidget> createState() => _WaterGlassWidgetState();
}

class _WaterGlassWidgetState extends State<WaterGlassWidget>
    with TickerProviderStateMixin {
  late AnimationController _fillController;
  late Animation<double> _fillAnimation;
  late AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    // Fill Animation (One-time or on update)
    _fillController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _fillAnimation = Tween<double>(begin: 0, end: widget.percentage).animate(
      CurvedAnimation(parent: _fillController, curve: Curves.easeInOut),
    );
    _fillController.forward();

    // Wave Animation (Continuous)
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
  }

  @override
  void didUpdateWidget(WaterGlassWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.percentage != widget.percentage) {
      _fillAnimation =
          Tween<double>(
            begin: _fillAnimation.value,
            end: widget.percentage,
          ).animate(
            CurvedAnimation(parent: _fillController, curve: Curves.easeInOut),
          );
      _fillController
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _fillController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_fillAnimation, _waveController]),
      builder: (context, child) {
        return CustomPaint(
          painter: _WaterGlassPainter(
            percentage: _fillAnimation.value,
            wavePhase: _waveController.value * 2 * pi,
            color: widget.color,
          ),
          size: const Size(60, 80),
        );
      },
    );
  }
}

class _WaterGlassPainter extends CustomPainter {
  final double percentage;
  final double wavePhase;
  final Color color;

  _WaterGlassPainter({
    required this.percentage,
    required this.wavePhase,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;

    // --- Glass Shape Definition ---
    // Slightly tapered glass
    final topWidth = width;
    final bottomWidth = width * 0.75;
    final inset = (topWidth - bottomWidth) / 2;

    final glassPath = Path();
    glassPath.moveTo(0, 0);
    glassPath.lineTo(inset, height);
    glassPath.lineTo(width - inset, height);
    glassPath.lineTo(width, 0);
    glassPath.close();

    // --- 1. Draw Glass Background (Semi-transparent texture) ---
    final glassGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Colors.white.withOpacity(0.4),
        Colors.white.withOpacity(0.1),
        Colors.white.withOpacity(0.05),
      ],
      stops: const [0.0, 0.5, 1.0],
    );

    final glassPaint = Paint()
      ..shader = glassGradient.createShader(Rect.fromLTWH(0, 0, width, height))
      ..style = PaintingStyle.fill;

    canvas.drawPath(glassPath, glassPaint);

    // --- 2. Draw Water with Waves ---
    if (percentage > 0) {
      final waterHeight = height * percentage.clamp(0.0, 1.0);
      final baseWaterY = height - waterHeight;

      final waterPath = Path();
      // Start at bottom left of water
      // We need to calculate the x-inset at the water level for accurate clipping,
      // but simpler is to draw a large wave rect and clip it to the glass path.

      // Draw wave path
      waterPath.moveTo(0, baseWaterY);

      // Amplitude of wave
      final amplitude = 3.0;
      // Frequency
      final frequency = 2.0;

      for (double x = 0; x <= width; x++) {
        final y =
            baseWaterY +
            sin((x / width * frequency * 2 * pi) + wavePhase) * amplitude;
        waterPath.lineTo(x, y);
      }

      waterPath.lineTo(width, height);
      waterPath.lineTo(0, height);
      waterPath.close();

      // Intersect water with glass shape
      final finalWaterPath = Path.combine(
        PathOperation.intersect,
        waterPath,
        glassPath,
      );

      final waterPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withOpacity(0.8), color.withOpacity(0.5)],
        ).createShader(Rect.fromLTWH(0, 0, width, height))
        ..style = PaintingStyle.fill;

      canvas.drawPath(finalWaterPath, waterPaint);

      // Draw top surface foam/shine line
      final surfacePath = Path();
      for (double x = 0; x <= width; x++) {
        final y =
            baseWaterY +
            sin((x / width * frequency * 2 * pi) + wavePhase) * amplitude;
        if (x == 0)
          surfacePath.moveTo(x, y);
        else
          surfacePath.lineTo(x, y);
      }

      // Clip surface line to glass
      // This is a bit tricky with strokes, so we just draw it and let the clipRect handle it if we used one.
      // Instead, we can just draw the wave line, but masked by the glass width at that Y.
      // For simplicity in this small widget, drawing it over is fine, or we can skip it.
      // Let's add a subtle shine on top of the water.

      final shinePaint = Paint()
        ..color = Colors.white.withOpacity(0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;

      canvas.save();
      canvas.clipPath(glassPath);
      canvas.drawPath(surfacePath, shinePaint);
      canvas.restore();
    }

    // --- 3. Draw Glass Rim & Highlights ---
    final borderPaint = Paint()
      ..color = Colors.white.withOpacity(0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.drawPath(glassPath, borderPaint);

    // Add a vertical reflection highlight
    final reflectionPath = Path();
    reflectionPath.moveTo(width * 0.2, height * 0.1);
    reflectionPath.lineTo(width * 0.25, height * 0.9);

    final reflectionPaint = Paint()
      ..color = Colors.white.withOpacity(0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(reflectionPath, reflectionPaint);
  }

  @override
  bool shouldRepaint(covariant _WaterGlassPainter oldDelegate) {
    return oldDelegate.percentage != percentage ||
        oldDelegate.wavePhase != wavePhase ||
        oldDelegate.color != color;
  }
}

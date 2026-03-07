import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Animated wavy border shown during speech recording (matches Expo WavyBorder).
class WavyBorder extends StatefulWidget {
  const WavyBorder({
    super.key,
    required this.primaryColor,
    required this.accentColor,
    required this.width,
    required this.height,
  });

  final Color primaryColor;
  final Color accentColor;
  final double width;
  final double height;

  @override
  State<WavyBorder> createState() => _WavyBorderState();
}

class _WavyBorderState extends State<WavyBorder>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  static const double _waveAmplitude = 1;
  static const double _waveFreq = 0.02;
  static const double _strokeWidth = 2;
  static const double _minSafeInset = 4;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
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
        return CustomPaint(
          size: Size(widget.width, widget.height),
          painter: _WavyBorderPainter(
            phase: _controller.value * 2 * math.pi,
            primaryColor: widget.primaryColor,
            accentColor: widget.accentColor,
            waveAmplitude: _waveAmplitude,
            waveFreq: _waveFreq,
            strokeWidth: _strokeWidth,
            minSafeInset: _minSafeInset,
          ),
        );
      },
    );
  }
}

class _WavyBorderPainter extends CustomPainter {
  _WavyBorderPainter({
    required this.phase,
    required this.primaryColor,
    required this.accentColor,
    required this.waveAmplitude,
    required this.waveFreq,
    required this.strokeWidth,
    required this.minSafeInset,
  });

  final double phase;
  final Color primaryColor;
  final Color accentColor;
  final double waveAmplitude;
  final double waveFreq;
  final double strokeWidth;
  final double minSafeInset;

  double _wave(double t) => waveAmplitude * math.sin(waveFreq * t + phase);

  @override
  void paint(Canvas canvas, Size size) {
    final safeInset = math.max(minSafeInset, waveAmplitude + strokeWidth / 2);
    final left = safeInset;
    final right = size.width - safeInset;
    final top = safeInset;
    final bottom = size.height - safeInset;

    if (right <= left || bottom <= top) return;

    const steps = 32;
    final stepX = (right - left) / steps;
    final stepY = (bottom - top) / steps;

    final path = Path();
    final startX = left;
    final startY = top + _wave(startX);
    path.moveTo(startX, startY);

    for (var i = 1; i <= steps; i++) {
      final x = left + i * stepX;
      path.lineTo(x, top + _wave(x));
    }
    for (var i = 1; i <= steps; i++) {
      final y = top + i * stepY;
      path.lineTo(right + _wave(y), y);
    }
    for (var i = 1; i <= steps; i++) {
      final x = right - i * stepX;
      path.lineTo(x, bottom + _wave(x));
    }
    for (var i = 1; i <= steps; i++) {
      final y = bottom - i * stepY;
      path.lineTo(left + _wave(y), y);
    }
    path.close();

    final gradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        primaryColor.withValues(alpha: 0.95),
        accentColor.withValues(alpha: 0.95),
        primaryColor.withValues(alpha: 0.95),
      ],
      stops: const [0.0, 0.5, 1.0],
    );

    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final paint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WavyBorderPainter oldDelegate) {
    return phase != oldDelegate.phase ||
        primaryColor != oldDelegate.primaryColor ||
        accentColor != oldDelegate.accentColor;
  }
}

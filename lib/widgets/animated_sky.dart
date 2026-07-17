import 'dart:math';

import 'package:flutter/material.dart';

/// Canlı, sürekli hareket eden pastel gökyüzü arka planı.
///
/// Süzülen bulutlar, parlayan güneş ve yavaşça kayan yıldızlar içerir.
/// Ekranların arkasına `Stack` ile yerleştirilir; dokunuşları engellemez.
class AnimatedSky extends StatefulWidget {
  const AnimatedSky({
    super.key,
    this.topColor = const Color(0xFFBDE3FF),
    this.bottomColor = const Color(0xFFFDF6EC),
    this.showSun = true,
  });

  final Color topColor;
  final Color bottomColor;
  final bool showSun;

  @override
  State<AnimatedSky> createState() => _AnimatedSkyState();
}

class _AnimatedSkyState extends State<AnimatedSky>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 40),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            size: Size.infinite,
            painter: _SkyPainter(
              t: _controller.value,
              topColor: widget.topColor,
              bottomColor: widget.bottomColor,
              showSun: widget.showSun,
            ),
          );
        },
      ),
    );
  }
}

class _SkyPainter extends CustomPainter {
  _SkyPainter({
    required this.t,
    required this.topColor,
    required this.bottomColor,
    required this.showSun,
  });

  final double t;
  final Color topColor;
  final Color bottomColor;
  final bool showSun;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [topColor, bottomColor],
        ).createShader(rect),
    );

    if (showSun) _drawSun(canvas, size);
    _drawClouds(canvas, size);
    _drawSparkles(canvas, size);
  }

  void _drawSun(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.85, size.height * 0.12);
    final pulse = 1 + 0.06 * sin(t * 2 * pi * 4);
    final r = size.shortestSide * 0.09 * pulse;

    // Işınlar — yavaşça döner.
    final rayPaint = Paint()
      ..color = const Color(0xFFFFD54F).withOpacity(0.55)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 10; i++) {
      final a = t * 2 * pi + i * pi / 5;
      canvas.drawLine(
        center + Offset(cos(a), sin(a)) * (r + 6),
        center + Offset(cos(a), sin(a)) * (r + 18),
        rayPaint,
      );
    }

    canvas.drawCircle(
      center,
      r + 10,
      Paint()..color = const Color(0xFFFFE082).withOpacity(0.35),
    );
    canvas.drawCircle(center, r, Paint()..color = const Color(0xFFFFD54F));

    // Gülen yüz.
    final face = Paint()
      ..color = const Color(0xFFB37F00)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(
      center + Offset(-r * 0.32, -r * 0.15),
      2.4,
      Paint()..color = const Color(0xFFB37F00),
    );
    canvas.drawCircle(
      center + Offset(r * 0.32, -r * 0.15),
      2.4,
      Paint()..color = const Color(0xFFB37F00),
    );
    canvas.drawArc(
      Rect.fromCircle(center: center + Offset(0, r * 0.12), radius: r * 0.4),
      0.3,
      pi - 0.6,
      false,
      face,
    );
  }

  void _drawClouds(Canvas canvas, Size size) {
    const specs = [
      (speed: 1.0, y: 0.10, scale: 1.0, opacity: 0.95),
      (speed: 0.6, y: 0.22, scale: 0.7, opacity: 0.75),
      (speed: 1.4, y: 0.34, scale: 0.55, opacity: 0.6),
      (speed: 0.8, y: 0.05, scale: 0.8, opacity: 0.8),
    ];
    for (var i = 0; i < specs.length; i++) {
      final s = specs[i];
      // Ekranı soldan sağa döngüyle geçer; her bulut farklı fazda başlar.
      final progress = ((t * s.speed) + i * 0.27) % 1.0;
      final x = progress * (size.width + 200) - 100;
      _cloud(
        canvas,
        Offset(x, size.height * s.y),
        40 * s.scale,
        Colors.white.withOpacity(s.opacity),
      );
    }
  }

  void _cloud(Canvas canvas, Offset c, double r, Color color) {
    final p = Paint()..color = color;
    canvas.drawCircle(c, r, p);
    canvas.drawCircle(c + Offset(-r * 0.9, r * 0.25), r * 0.72, p);
    canvas.drawCircle(c + Offset(r * 0.9, r * 0.25), r * 0.72, p);
    canvas.drawCircle(c + Offset(0, r * 0.4), r * 0.85, p);
  }

  void _drawSparkles(Canvas canvas, Size size) {
    final rnd = Random(7);
    for (var i = 0; i < 14; i++) {
      final baseX = rnd.nextDouble();
      final baseY = rnd.nextDouble() * 0.5;
      final phase = rnd.nextDouble();
      final twinkle = 0.5 + 0.5 * sin((t * 6 + phase) * 2 * pi);
      final paint = Paint()
        ..color = Colors.white.withOpacity(0.25 + 0.45 * twinkle);
      final pos = Offset(size.width * baseX, size.height * baseY);
      final s = 2.0 + 2.5 * twinkle;
      // Dört köşeli yıldız pırıltısı.
      final path = Path()
        ..moveTo(pos.dx, pos.dy - s)
        ..quadraticBezierTo(pos.dx, pos.dy, pos.dx + s, pos.dy)
        ..quadraticBezierTo(pos.dx, pos.dy, pos.dx, pos.dy + s)
        ..quadraticBezierTo(pos.dx, pos.dy, pos.dx - s, pos.dy)
        ..quadraticBezierTo(pos.dx, pos.dy, pos.dx, pos.dy - s);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_SkyPainter oldDelegate) => oldDelegate.t != t;
}

import 'dart:math';

import 'package:flutter/material.dart';

/// Uygulamanın maskotu "Hüdhüd" — sevimli baykuş.
///
/// Yumuşakça zıplar, göz kırpar ve isteğe bağlı konuşma balonu gösterir.
class Mascot extends StatefulWidget {
  const Mascot({
    super.key,
    this.size = 96,
    this.message,
    this.excited = false,
  });

  final double size;
  final String? message;

  /// Kutlama modunda daha hızlı zıplar.
  final bool excited;

  @override
  State<Mascot> createState() => _MascotState();
}

class _MascotState extends State<Mascot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final owl = AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final speed = widget.excited ? 3.0 : 1.0;
        final bob = sin(t * 2 * pi * speed) * (widget.excited ? 8 : 4);
        // Yaklaşık 3 saniyede bir kısa göz kırpma.
        final blinkPhase = (t * 2) % 1.0;
        final blink = blinkPhase > 0.92;
        return Transform.translate(
          offset: Offset(0, bob),
          child: CustomPaint(
            size: Size.square(widget.size),
            painter: _OwlPainter(blink: blink, wingLift: widget.excited),
          ),
        );
      },
    );

    if (widget.message == null) return owl;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 220),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            widget.message!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: Color(0xFF4A4A68),
            ),
          ),
        ),
        // Balon kuyruğu.
        CustomPaint(
          size: const Size(16, 8),
          painter: _BubbleTailPainter(),
        ),
        const SizedBox(height: 2),
        owl,
      ],
    );
  }
}

class _BubbleTailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _OwlPainter extends CustomPainter {
  _OwlPainter({required this.blink, required this.wingLift});

  final bool blink;
  final bool wingLift;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h * 0.55);

    // Gövde.
    final body = Paint()..color = const Color(0xFF8E7CC3);
    canvas.drawOval(
      Rect.fromCenter(center: center, width: w * 0.78, height: h * 0.8),
      body,
    );

    // Karın.
    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(0, h * 0.1),
        width: w * 0.52,
        height: h * 0.5,
      ),
      Paint()..color = const Color(0xFFEFE6FF),
    );

    // Kanatlar.
    final wing = Paint()..color = const Color(0xFF7361A8);
    final lift = wingLift ? -h * 0.12 : 0.0;
    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(-w * 0.36, h * 0.02 + lift),
        width: w * 0.24,
        height: h * 0.44,
      ),
      wing,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(w * 0.36, h * 0.02 + lift),
        width: w * 0.24,
        height: h * 0.44,
      ),
      wing,
    );

    // Kulak tüyleri.
    final tuft = Paint()..color = const Color(0xFF7361A8);
    final leftTuft = Path()
      ..moveTo(w * 0.28, h * 0.24)
      ..lineTo(w * 0.20, h * 0.06)
      ..lineTo(w * 0.40, h * 0.18)
      ..close();
    final rightTuft = Path()
      ..moveTo(w * 0.72, h * 0.24)
      ..lineTo(w * 0.80, h * 0.06)
      ..lineTo(w * 0.60, h * 0.18)
      ..close();
    canvas.drawPath(leftTuft, tuft);
    canvas.drawPath(rightTuft, tuft);

    // Gözler.
    final eyeWhite = Paint()..color = Colors.white;
    final eyeL = center + Offset(-w * 0.16, -h * 0.12);
    final eyeR = center + Offset(w * 0.16, -h * 0.12);
    canvas.drawCircle(eyeL, w * 0.14, eyeWhite);
    canvas.drawCircle(eyeR, w * 0.14, eyeWhite);
    if (blink) {
      final lid = Paint()
        ..color = const Color(0xFF4A4A68)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
          eyeL - Offset(w * 0.08, 0), eyeL + Offset(w * 0.08, 0), lid);
      canvas.drawLine(
          eyeR - Offset(w * 0.08, 0), eyeR + Offset(w * 0.08, 0), lid);
    } else {
      final pupil = Paint()..color = const Color(0xFF35354F);
      canvas.drawCircle(eyeL, w * 0.06, pupil);
      canvas.drawCircle(eyeR, w * 0.06, pupil);
      final glint = Paint()..color = Colors.white;
      canvas.drawCircle(eyeL + Offset(w * 0.02, -w * 0.02), w * 0.02, glint);
      canvas.drawCircle(eyeR + Offset(w * 0.02, -w * 0.02), w * 0.02, glint);
    }

    // Gaga.
    final beak = Path()
      ..moveTo(w * 0.5 - w * 0.05, h * 0.47)
      ..lineTo(w * 0.5 + w * 0.05, h * 0.47)
      ..lineTo(w * 0.5, h * 0.56)
      ..close();
    canvas.drawPath(beak, Paint()..color = const Color(0xFFFFB74D));

    // Ayaklar.
    final feet = Paint()..color = const Color(0xFFFFB74D);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.40, h * 0.95),
        width: w * 0.14,
        height: h * 0.07,
      ),
      feet,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.60, h * 0.95),
        width: w * 0.14,
        height: h * 0.07,
      ),
      feet,
    );
  }

  @override
  bool shouldRepaint(_OwlPainter oldDelegate) =>
      oldDelegate.blink != blink || oldDelegate.wingLift != wingLift;
}

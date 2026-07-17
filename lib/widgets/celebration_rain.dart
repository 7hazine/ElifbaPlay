import 'dart:math';

import 'package:flutter/material.dart';

/// Doğru cevap / ödül anlarında ekrandan yıldız-emoji yağmuru.
///
/// `CelebrationRain.show(context)` ile overlay olarak tetiklenir,
/// animasyon bitince kendini kaldırır.
class CelebrationRain {
  static void show(BuildContext context, {int count = 24}) {
    final overlay = Overlay.of(context);
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _RainOverlay(
        count: count,
        onDone: () => entry.remove(),
      ),
    );
    overlay.insert(entry);
  }
}

class _RainOverlay extends StatefulWidget {
  const _RainOverlay({required this.count, required this.onDone});

  final int count;
  final VoidCallback onDone;

  @override
  State<_RainOverlay> createState() => _RainOverlayState();
}

class _RainOverlayState extends State<_RainOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Particle> _particles;

  static const _emojis = ['⭐', '🌟', '✨', '🎈', '🎉', '💜', '🍀', '🌈'];

  @override
  void initState() {
    super.initState();
    final rnd = Random();
    _particles = List.generate(widget.count, (_) {
      return _Particle(
        x: rnd.nextDouble(),
        delay: rnd.nextDouble() * 0.4,
        speed: 0.7 + rnd.nextDouble() * 0.6,
        size: 20 + rnd.nextDouble() * 22,
        drift: (rnd.nextDouble() - 0.5) * 0.25,
        spin: (rnd.nextDouble() - 0.5) * 4,
        emoji: _emojis[rnd.nextInt(_emojis.length)],
      );
    });
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) widget.onDone();
      })
      ..forward();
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
          final t = _controller.value;
          final size = MediaQuery.sizeOf(context);
          return Stack(
            children: [
              for (final p in _particles)
                if (t > p.delay)
                  Positioned(
                    left: (p.x + p.drift * (t - p.delay)) * size.width,
                    top: ((t - p.delay) * p.speed * 1.3 - 0.08) * size.height,
                    child: Transform.rotate(
                      angle: p.spin * (t - p.delay) * 2 * pi,
                      child: Opacity(
                        opacity: (1 - (t - p.delay) / (1 - p.delay))
                            .clamp(0.0, 1.0),
                        child: Text(
                          p.emoji,
                          style: TextStyle(fontSize: p.size),
                        ),
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _Particle {
  _Particle({
    required this.x,
    required this.delay,
    required this.speed,
    required this.size,
    required this.drift,
    required this.spin,
    required this.emoji,
  });

  final double x;
  final double delay;
  final double speed;
  final double size;
  final double drift;
  final double spin;
  final String emoji;
}

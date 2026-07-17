import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/arabic_text.dart';
import '../../../core/theme/game_palette.dart';
import '../../../data/letter_database.dart';
import '../../../data/syllable_targets.dart';
import '../../../models/vowel.dart';

enum _RoadKind { collect, obstacle }

class _RoadItem {
  _RoadItem({
    required this.lane,
    required this.depth,
    required this.kind,
    this.token,
  });

  int lane;
  double depth; // 1 = ufuk (uzak), 0 = oyuncu hizası
  final _RoadKind kind;
  final CollectToken? token;
  bool consumed = false;
}

/// Pseudo-3D 3 şeritli harf koşusu — vanishing point + depth scale.
class LetterRunnerGame extends FlameGame
    with TapCallbacks, KeyboardEvents, HorizontalDragDetector {
  LetterRunnerGame({
    required this.onHud,
    required this.onMiss,
    required this.onSyllableDone,
    required this.onNeedGameOver,
  });

  final void Function({
    required int score,
    required int combo,
    required int lives,
    required SyllableTarget target,
    required int stepIndex,
  }) onHud;

  final VoidCallback onMiss;
  final VoidCallback onSyllableDone;
  final VoidCallback onNeedGameOver;

  final _rng = Random();
  int lane = 1; // 0..2
  int score = 0;
  int combo = 0;
  int lives = 3;
  bool halted = false;
  bool _gameOverSent = false;

  late SyllableTarget target;
  int stepIndex = 0;

  final List<_RoadItem> _items = [];
  double _spawnTimer = 0;
  double _speed = 0.32; // depth units / sn
  double _scroll = 0;

  static const maxLives = 3;

  @override
  Color backgroundColor() => const Color(0xFF87CEEB);

  @override
  Future<void> onLoad() async {
    _pickTarget();
    _notifyHud();
  }

  void resetRun() {
    lane = 1;
    score = 0;
    combo = 0;
    lives = maxLives;
    halted = false;
    _gameOverSent = false;
    _items.clear();
    _spawnTimer = 0;
    _speed = 0.32;
    _scroll = 0;
    stepIndex = 0;
    _pickTarget();
    _notifyHud();
  }

  void _pickTarget() {
    final list = SyllableTargets.all;
    target = list[_rng.nextInt(list.length)];
    stepIndex = 0;
  }

  void _notifyHud() => onHud(
        score: score,
        combo: combo,
        lives: lives,
        target: target,
        stepIndex: stepIndex,
      );

  CollectToken get _needed => target.steps[stepIndex];

  void moveLeft() {
    if (halted) return;
    if (lane > 0) lane--;
  }

  void moveRight() {
    if (halted) return;
    if (lane < 2) lane++;
  }

  @override
  void onHorizontalDragEnd(DragEndInfo info) {
    final vx = info.velocity.x;
    if (vx < -80) {
      moveLeft();
    } else if (vx > 80) {
      moveRight();
    }
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (halted) return;
    final x = event.localPosition.x;
    if (x < size.x * 0.4) {
      moveLeft();
    } else if (x > size.x * 0.6) {
      moveRight();
    }
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.arrowLeft ||
          event.logicalKey == LogicalKeyboardKey.keyA) {
        moveLeft();
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.arrowRight ||
          event.logicalKey == LogicalKeyboardKey.keyD) {
        moveRight();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (halted) return;

    _scroll += dt * _speed * 2.2;
    _speed = (0.32 + score * 0.00035).clamp(0.32, 0.72);

    for (final it in _items) {
      it.depth -= _speed * dt;
    }

    // Çarpışma / toplama (oyuncu depth ≈ 0.08)
    for (final it in _items) {
      if (it.consumed) continue;
      if (it.depth > 0.14 || it.depth < -0.02) continue;
      if (it.lane != lane) continue;
      it.consumed = true;
      if (it.kind == _RoadKind.obstacle) {
        _hitMiss();
      } else if (it.token != null) {
        _collect(it.token!);
      }
    }

    _items.removeWhere((it) => it.consumed || it.depth < -0.08);

    _spawnTimer -= dt;
    if (_spawnTimer <= 0) {
      _spawn();
      _spawnTimer = (0.55 - score * 0.0008).clamp(0.28, 0.55);
    }
  }

  void _hitMiss() {
    lives--;
    combo = 0;
    onMiss();
    _notifyHud();
    if (lives <= 0) {
      halted = true;
      if (!_gameOverSent) {
        _gameOverSent = true;
        onNeedGameOver();
      }
    }
  }

  void _collect(CollectToken token) {
    if (token.matches(_needed)) {
      combo++;
      score += 20 + combo * 4;
      stepIndex++;
      if (stepIndex >= target.steps.length) {
        score += 80;
        onSyllableDone();
        _pickTarget();
      }
      _notifyHud();
    } else {
      _hitMiss();
    }
  }

  void _spawn() {
    final lanePick = _rng.nextInt(3);
    final roll = _rng.nextDouble();

    if (roll < 0.28) {
      // Engel (yumuşak çalı / taş — şiddet yok)
      _items.add(_RoadItem(
        lane: lanePick,
        depth: 1.05,
        kind: _RoadKind.obstacle,
      ));
      return;
    }

    // %55 doğru token, %45 yanlış decoy
    CollectToken token;
    if (_rng.nextDouble() < 0.55) {
      token = _needed;
    } else {
      token = _randomDecoy();
    }
    _items.add(_RoadItem(
      lane: lanePick,
      depth: 1.05,
      kind: _RoadKind.collect,
      token: token,
    ));
  }

  CollectToken _randomDecoy() {
    final kind = _rng.nextInt(3);
    if (kind == 0) {
      final letters = LetterDatabase.all;
      return CollectToken.letter(letters[_rng.nextInt(letters.length)]);
    }
    if (kind == 1) {
      final vowels = VowelCatalog.basketVowels;
      return CollectToken.vowel(vowels[_rng.nextInt(vowels.length)]);
    }
    return CollectToken.madd('ا');
  }

  // ── Perspektif projeksiyon ──

  Offset _project(int laneIdx, double depth) {
    final w = size.x;
    final h = size.y;
    final t = depth.clamp(0.0, 1.0);
    final vanishY = h * 0.18;
    final nearY = h * 0.88;
    final y = vanishY + (nearY - vanishY) * (1 - t);
    final roadHalfFar = w * 0.05;
    final roadHalfNear = w * 0.46;
    final roadHalf = roadHalfFar + (roadHalfNear - roadHalfFar) * (1 - t);
    final laneSpacing = (roadHalf * 2) / 3;
    final x = w / 2 + (laneIdx - 1) * laneSpacing;
    return Offset(x, y);
  }

  double _scaleAt(double depth) {
    final t = depth.clamp(0.0, 1.0);
    return 0.22 + 0.78 * (1 - t);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final w = size.x;
    final h = size.y;

    // Gökyüzü + zemin
    final sky = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(0, h * 0.55),
        const [Color(0xFF7EC8E3), Color(0xFFE8F6FF)],
      );
    canvas.drawRect(Offset.zero & Size(w, h), sky);

    final ground = Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, h * 0.45),
        Offset(0, h),
        const [Color(0xFFC8E6C9), Color(0xFF81C784)],
      );
    canvas.drawRect(Rect.fromLTWH(0, h * 0.45, w, h * 0.55), ground);

    _drawRoad(canvas);
    _drawItems(canvas);
    _drawPlayer(canvas);
  }

  void _drawRoad(Canvas canvas) {
    final w = size.x;
    final path = Path()
      ..moveTo(w / 2 - w * 0.05, size.y * 0.18)
      ..lineTo(w / 2 + w * 0.05, size.y * 0.18)
      ..lineTo(w / 2 + w * 0.46, size.y * 0.92)
      ..lineTo(w / 2 - w * 0.46, size.y * 0.92)
      ..close();

    canvas.drawPath(
      path,
      Paint()..color = const Color(0xFF8D6E63).withOpacity(0.92),
    );

    // Şerit çizgileri (parallax kaydırma)
    for (final laneEdge in [0.5, 1.5]) {
      final dashes = <Offset>[];
      for (var d = 0.0; d <= 1.0; d += 0.08) {
        final depth = (d + (_scroll % 0.08)) % 1.05;
        if (depth > 1) continue;
        dashes.add(_project(laneEdge.round().clamp(0, 2), depth));
      }
      // Basit şerit: sol/sağ ara çizgi
      final pFar = _projectLaneEdge(laneEdge, 1);
      final pNear = _projectLaneEdge(laneEdge, 0);
      canvas.drawLine(
        pFar,
        pNear,
        Paint()
          ..color = Colors.white.withOpacity(0.35)
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke,
      );
    }

    // Yanıp sönen şerit noktaları (hareket hissi)
    for (var i = 0; i < 12; i++) {
      final depth = ((i / 12) + (_scroll % 1)) % 1.0;
      final mid = _project(1, depth);
      final s = 2.0 + 4 * (1 - depth);
      canvas.drawCircle(
        mid,
        s,
        Paint()..color = Colors.white.withOpacity(0.25 * (1 - depth)),
      );
    }
  }

  Offset _projectLaneEdge(double laneF, double depth) {
    final w = size.x;
    final h = size.y;
    final t = depth.clamp(0.0, 1.0);
    final vanishY = h * 0.18;
    final nearY = h * 0.92;
    final y = vanishY + (nearY - vanishY) * (1 - t);
    final roadHalfFar = w * 0.05;
    final roadHalfNear = w * 0.46;
    final roadHalf = roadHalfFar + (roadHalfNear - roadHalfFar) * (1 - t);
    final x = w / 2 + (laneF - 1) * (roadHalf * 2 / 3);
    return Offset(x, y);
  }

  void _drawItems(Canvas canvas) {
    final sorted = List<_RoadItem>.from(_items)
      ..sort((a, b) => b.depth.compareTo(a.depth));

    for (final it in sorted) {
      if (it.consumed) continue;
      final pos = _project(it.lane, it.depth);
      final scale = _scaleAt(it.depth);
      if (it.kind == _RoadKind.obstacle) {
        final r = 18 * scale;
        canvas.drawOval(
          Rect.fromCenter(center: pos, width: r * 1.6, height: r),
          Paint()..color = const Color(0xFF558B2F),
        );
        canvas.drawCircle(
          pos.translate(0, -r * 0.3),
          r * 0.55,
          Paint()..color = const Color(0xFF7CB342),
        );
      } else {
        final r = 22 * scale;
        final isNeeded =
            it.token != null && it.token!.matches(_needed);
        canvas.drawCircle(
          pos,
          r,
          Paint()
            ..color = isNeeded
                ? GamePalette.accentGold
                : GamePalette.accentOrange.withOpacity(0.9),
        );
        canvas.drawCircle(
          pos,
          r,
          Paint()
            ..color = Colors.white.withOpacity(0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2 * scale,
        );
        final tp = TextPainter(
          text: TextSpan(
            text: it.token?.label ?? '?',
            style: arabicLetterStyle(
              fontSize: (26 * scale).clamp(10, 34),
              color: Colors.black87,
            ),
          ),
          textDirection: TextDirection.rtl,
        )..layout();
        tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
      }
    }
  }

  void _drawPlayer(Canvas canvas) {
    final pos = _project(lane, 0.06);
    final body = Paint()..color = GamePalette.accentCyan;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: pos, width: 46, height: 58),
        const Radius.circular(14),
      ),
      body,
    );
    canvas.drawCircle(
      pos.translate(0, -28),
      16,
      Paint()..color = const Color(0xFFFFE0B2),
    );
    // Yıldız rozeti
    final star = TextPainter(
      text: const TextSpan(
        text: '★',
        style: TextStyle(fontSize: 16, color: Colors.white),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    star.paint(canvas, pos - Offset(star.width / 2, 8));
  }
}

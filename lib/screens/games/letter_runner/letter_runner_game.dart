import 'dart:async';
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
  double depth;
  final _RoadKind kind;
  final CollectToken? token;
  bool consumed = false;
  double pop = 1;
}

class _FxParticle {
  _FxParticle(this.pos, this.vel, this.color, this.life);
  Offset pos;
  Offset vel;
  Color color;
  double life;
}

/// Pseudo-3D 3 şeritli harf koşusu — vanishing point + juice (gerçek WebGL değil).
class LetterRunnerGame extends FlameGame
    with TapCallbacks, KeyboardEvents, HorizontalDragDetector {
  LetterRunnerGame({
    required this.onHud,
    required this.onMiss,
    required this.onSyllableDone,
    required this.onNeedGameOver,
    required this.onStreak,
  });

  final void Function({
    required int score,
    required int combo,
    required int lives,
    required int wave,
    required SyllableTarget target,
    required int stepIndex,
  }) onHud;

  final VoidCallback onMiss;
  final VoidCallback onSyllableDone;
  final VoidCallback onNeedGameOver;
  final VoidCallback onStreak;

  final _rng = Random();
  int lane = 1;
  double _laneX = 1;
  int score = 0;
  int combo = 0;
  int lives = 3;
  int wave = 1;
  bool halted = false;
  bool _gameOverSent = false;
  double missPulse = 0;
  double collectFlash = 0;

  late SyllableTarget target;
  int stepIndex = 0;

  final List<_RoadItem> _items = [];
  final List<_FxParticle> _fx = [];
  double _spawnTimer = 0;
  double _speed = 0.38;
  double _scroll = 0;
  double _playerBounce = 0;

  static const maxLives = 3;

  @override
  Color backgroundColor() => const Color(0xFF87CEEB);

  @override
  Future<void> onLoad() async {
    _pickTarget();
    _notifyHud();
    // İlk saniyeler dolu hissetsin
    for (var i = 0; i < 3; i++) {
      _spawn(depth: 0.55 + i * 0.18);
    }
  }

  void resetRun() {
    lane = 1;
    _laneX = 1;
    score = 0;
    combo = 0;
    lives = maxLives;
    wave = 1;
    halted = false;
    _gameOverSent = false;
    missPulse = 0;
    collectFlash = 0;
    _items.clear();
    _fx.clear();
    _spawnTimer = 0;
    _speed = 0.38;
    _scroll = 0;
    stepIndex = 0;
    _pickTarget();
    for (var i = 0; i < 3; i++) {
      _spawn(depth: 0.55 + i * 0.18);
    }
    _notifyHud();
  }

  void _pickTarget() {
    final list = SyllableTargets.all;
    final pool = min(list.length, 5 + wave);
    target = list[_rng.nextInt(pool.clamp(1, list.length))];
    stepIndex = 0;
  }

  void _notifyHud() => onHud(
        score: score,
        combo: combo,
        lives: lives,
        wave: wave,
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
    _laneX += (lane - _laneX) * (1 - exp(-14 * dt));
    _playerBounce += dt * 10;
    missPulse = (missPulse - dt * 3).clamp(0, 1);
    collectFlash = (collectFlash - dt * 2.5).clamp(0, 1);

    for (final p in _fx) {
      p.life -= dt;
      p.pos += p.vel * dt;
      p.vel = Offset(p.vel.dx * 0.98, p.vel.dy + 420 * dt);
    }
    _fx.removeWhere((p) => p.life <= 0);

    if (halted) return;

    _scroll += dt * _speed * 2.4;
    _speed = (0.38 + score * 0.0004 + wave * 0.018).clamp(0.38, 0.85);

    for (final it in _items) {
      it.depth -= _speed * dt;
      if (it.pop > 1) {
        it.pop = (it.pop - dt * 4).clamp(1, 1.6);
      }
    }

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
      _spawnTimer = (0.48 - wave * 0.02 - score * 0.0005).clamp(0.22, 0.48);
    }
  }

  void _burst(Offset at, Color c) {
    for (var i = 0; i < 12; i++) {
      final a = _rng.nextDouble() * pi * 2;
      final sp = 80 + _rng.nextDouble() * 160;
      _fx.add(_FxParticle(
        at,
        Offset(cos(a) * sp, sin(a) * sp - 40),
        c,
        0.35 + _rng.nextDouble() * 0.25,
      ));
    }
  }

  void _hitMiss() {
    lives--;
    combo = 0;
    missPulse = 1;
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
      score += 22 + combo * 5;
      stepIndex++;
      collectFlash = 1;
      final pos = _project(lane.toDouble(), 0.08);
      _burst(pos, GamePalette.accentGold);
      if (combo == 4 || combo == 8) onStreak();
      if (stepIndex >= target.steps.length) {
        score += 90 + wave * 12;
        wave++;
        onSyllableDone();
        _burst(pos, GamePalette.accentLime);
        _pickTarget();
      }
      _notifyHud();
    } else {
      _hitMiss();
    }
  }

  void _spawn({double depth = 1.05}) {
    final lanePick = _rng.nextInt(3);
    final roll = _rng.nextDouble();

    if (roll < 0.26) {
      _items.add(_RoadItem(
        lane: lanePick,
        depth: depth,
        kind: _RoadKind.obstacle,
      ));
      return;
    }

    CollectToken token;
    if (_rng.nextDouble() < 0.58) {
      token = _needed;
    } else {
      token = _randomDecoy();
    }
    _items.add(_RoadItem(
      lane: lanePick,
      depth: depth,
      kind: _RoadKind.collect,
      token: token,
    )..pop = 1.15);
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

  Offset _project(double laneIdx, double depth) {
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

    final sky = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(0, h * 0.55),
        const [Color(0xFF7EC8E3), Color(0xFFE8F6FF)],
      );
    canvas.drawRect(Offset.zero & Size(w, h), sky);

    // Parallax hills
    for (var i = 0; i < 5; i++) {
      final x = ((i * 90.0 + _scroll * 40) % (w + 120)) - 60;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, h * 0.48),
          width: 100,
          height: 40,
        ),
        Paint()..color = const Color(0xFF81C784).withOpacity(0.55),
      );
    }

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

    for (final p in _fx) {
      canvas.drawCircle(
        p.pos,
        4 * p.life.clamp(0.1, 1),
        Paint()..color = p.color.withOpacity(p.life.clamp(0, 1)),
      );
    }

    if (missPulse > 0) {
      canvas.drawRect(
        Offset.zero & Size(w, h),
        Paint()..color = Colors.red.withOpacity(0.22 * missPulse),
      );
    }
    if (collectFlash > 0) {
      canvas.drawRect(
        Offset.zero & Size(w, h),
        Paint()..color = GamePalette.accentGold.withOpacity(0.14 * collectFlash),
      );
    }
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

    for (final laneEdge in [0.5, 1.5]) {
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

    for (var i = 0; i < 14; i++) {
      final depth = ((i / 14) + (_scroll % 1)) % 1.0;
      final mid = _project(1, depth);
      final s = 2.0 + 4 * (1 - depth);
      canvas.drawCircle(
        mid,
        s,
        Paint()..color = Colors.white.withOpacity(0.28 * (1 - depth)),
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
      final pos = _project(it.lane.toDouble(), it.depth);
      final scale = _scaleAt(it.depth) * it.pop;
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
        final isNeeded = it.token != null && it.token!.matches(_needed);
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
    final pos = _project(_laneX, 0.06);
    final bob = sin(_playerBounce) * 3;
    final p = pos.translate(0, bob);
    final body = Paint()..color = GamePalette.accentCyan;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: p, width: 46, height: 58),
        const Radius.circular(14),
      ),
      body,
    );
    canvas.drawCircle(
      p.translate(0, -28),
      16,
      Paint()..color = const Color(0xFFFFE0B2),
    );
    final star = TextPainter(
      text: const TextSpan(
        text: '★',
        style: TextStyle(fontSize: 16, color: Colors.white),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    star.paint(canvas, p - Offset(star.width / 2, 8));
  }
}

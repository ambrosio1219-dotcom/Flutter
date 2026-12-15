import 'dart:math' as math;
import 'package:flutter/painting.dart';

import 'package:flame/components.dart';

import '../hero_dash_game.dart';

/// 적을 쓰러뜨렸을 때 튀는 조각.
class Burst extends PositionComponent with HasGameReference<HeroDashGame> {
  Burst({required Vector2 at, required this.color, this.count = 10})
      : super(position: at, priority: 20);

  final Color color;
  final int count;
  final List<_Bit> _bits = [];
  double _life = 0.5;
  final Paint _paint = Paint();

  @override
  Future<void> onLoad() async {
    final rnd = math.Random();
    for (var i = 0; i < count; i++) {
      final a = rnd.nextDouble() * math.pi * 2;
      final s = 120 + rnd.nextDouble() * 220;
      _bits.add(_Bit(Vector2.zero(), Vector2(math.cos(a) * s, math.sin(a) * s - 120)));
    }
  }

  @override
  void update(double dt) {
    _life -= dt;
    if (_life <= 0) {
      removeFromParent();
      return;
    }
    position.x -= game.speed * dt;
    for (final b in _bits) {
      b.v.y += 900 * dt;
      b.p.add(b.v * dt);
    }
  }

  @override
  void render(Canvas canvas) {
    final alpha = (_life / 0.5).clamp(0.0, 1.0);
    _paint.color = color.withValues(alpha: alpha);
    for (final b in _bits) {
      canvas.drawRect(Rect.fromCenter(center: Offset(b.p.x, b.p.y), width: 7, height: 7), _paint);
    }
  }
}

class _Bit {
  _Bit(this.p, this.v);
  final Vector2 p;
  final Vector2 v;
}

/// 점수를 얻었을 때 잠깐 떠오르는 글자.
class FloatingText extends TextComponent with HasGameReference<HeroDashGame> {
  FloatingText(String text, Vector2 at, {Color color = const Color(0xFFFFFFFF)})
      : super(
          text: text,
          position: at,
          anchor: Anchor.center,
          priority: 30,
          textRenderer: TextPaint(
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              shadows: const [Shadow(color: Color(0xAA000000), offset: Offset(2, 2))],
            ),
          ),
        );

  double _life = 0.7;

  @override
  void update(double dt) {
    _life -= dt;
    position.y -= 60 * dt;
    if (_life <= 0) removeFromParent();
  }
}

import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../config.dart';
import '../hero_dash_game.dart';

/// 화면 오른쪽에서 왼쪽으로 흘러오는 모든 것의 바탕.
abstract class Scroller extends PositionComponent with HasGameReference<HeroDashGame> {
  Scroller({super.position, super.size, super.anchor, this.extraSpeed = 0})
      : super(priority: 5);

  /// 땅보다 더 빠르게 다가오는 만큼.
  final double extraSpeed;
  double t = 0;

  Rect get hitbox;

  @override
  void update(double dt) {
    t += dt;
    position.x -= (game.speed + extraSpeed) * dt;
    if (position.x + size.x < -60) removeFromParent();
  }
}

/// 부딪히면 다치는 것.
abstract class Hazard extends Scroller {
  Hazard({super.position, super.size, super.anchor, super.extraSpeed});

  /// 대시나 밟기로 쓰러뜨릴 수 있는지.
  bool get killable;
  Color get burstColor;
  bool dead = false;
}

/// 바위: 뛰어넘어야 한다.
class Rock extends Hazard {
  Rock(double x)
      : super(
          position: Vector2(x, GameConfig.groundY),
          size: Vector2(44, 40),
          anchor: Anchor.bottomLeft,
        );

  @override
  bool get killable => false;
  @override
  Color get burstColor => const Color(0xFF9E9E9E);

  @override
  Rect get hitbox => Rect.fromLTWH(position.x + 6, position.y - 34, 32, 34);

  final Paint _p = Paint()..color = const Color(0xFF8D8D8D);
  final Paint _hl = Paint()..color = const Color(0xFFB8B8B8);

  @override
  void render(Canvas canvas) {
    final path = Path()
      ..moveTo(0, 40)
      ..lineTo(6, 14)
      ..lineTo(18, 2)
      ..lineTo(34, 6)
      ..lineTo(44, 40)
      ..close();
    canvas.drawPath(path, _p);
    canvas.drawRect(const Rect.fromLTWH(14, 10, 10, 6), _hl);
  }
}

/// 가시밭: 낮고 넓어서 일찍 뛰어야 한다.
class Spikes extends Hazard {
  Spikes(double x)
      : super(
          position: Vector2(x, GameConfig.groundY),
          size: Vector2(84, 26),
          anchor: Anchor.bottomLeft,
        );

  @override
  bool get killable => false;
  @override
  Color get burstColor => const Color(0xFFB0BEC5);

  @override
  Rect get hitbox => Rect.fromLTWH(position.x + 4, position.y - 20, 76, 20);

  final Paint _p = Paint()..color = const Color(0xFFCFD8DC);
  final Paint _base = Paint()..color = const Color(0xFF455A64);

  @override
  void render(Canvas canvas) {
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final x = i * 14.0;
      path
        ..moveTo(x, 26)
        ..lineTo(x + 7, 0)
        ..lineTo(x + 14, 26)
        ..close();
    }
    canvas.drawPath(path, _p);
    canvas.drawRect(const Rect.fromLTWH(0, 22, 84, 4), _base);
  }
}

/// 슬라임: 땅을 기어 온다. 밟거나 대시로 쓰러뜨린다.
class Slime extends Hazard {
  Slime(double x)
      : super(
          position: Vector2(x, GameConfig.groundY),
          size: Vector2(44, 34),
          anchor: Anchor.bottomLeft,
          extraSpeed: 50,
        );

  @override
  bool get killable => true;
  @override
  Color get burstColor => const Color(0xFF66BB6A);

  @override
  Rect get hitbox => Rect.fromLTWH(position.x + 5, position.y - 28, 34, 28);

  final Paint _p = Paint()..color = const Color(0xFF43A047);
  final Paint _w = Paint()..color = const Color(0xFFFFFFFF);
  final Paint _k = Paint()..color = const Color(0xFF1B1B1B);

  @override
  void render(Canvas canvas) {
    final squish = math.sin(t * 10) * 3;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB(0, 6 + squish, 44, 34),
        topLeft: const Radius.circular(20),
        topRight: const Radius.circular(20),
        bottomLeft: const Radius.circular(4),
        bottomRight: const Radius.circular(4),
      ),
      _p,
    );
    canvas.drawCircle(Offset(12, 18 + squish), 5, _w);
    canvas.drawCircle(Offset(26, 18 + squish), 5, _w);
    canvas.drawCircle(Offset(11, 19 + squish), 2.4, _k);
    canvas.drawCircle(Offset(25, 19 + squish), 2.4, _k);
  }
}

/// 박쥐: 공중에서 출렁이며 날아온다. 대시로 쓰러뜨린다.
class Bat extends Hazard {
  Bat(double x, double height)
      : _baseY = GameConfig.groundY - height,
        super(
          position: Vector2(x, GameConfig.groundY - height),
          size: Vector2(46, 28),
          anchor: Anchor.center,
          extraSpeed: 70,
        );

  final double _baseY;

  @override
  bool get killable => true;
  @override
  Color get burstColor => const Color(0xFF9C27B0);

  @override
  Rect get hitbox => Rect.fromCenter(center: Offset(position.x, position.y), width: 30, height: 20);

  @override
  void update(double dt) {
    super.update(dt);
    position.y = _baseY + math.sin(t * 5) * 14;
  }

  final Paint _p = Paint()..color = const Color(0xFF6A1B9A);
  final Paint _eye = Paint()..color = const Color(0xFFFFEB3B);

  @override
  void render(Canvas canvas) {
    final flap = math.sin(t * 24) * 10;
    final wings = Path()
      ..moveTo(23, 14)
      ..lineTo(0, 6 + flap)
      ..lineTo(8, 20)
      ..close()
      ..moveTo(23, 14)
      ..lineTo(46, 6 + flap)
      ..lineTo(38, 20)
      ..close();
    canvas.drawPath(wings, _p);
    canvas.drawCircle(const Offset(23, 15), 9, _p);
    canvas.drawCircle(const Offset(19, 13), 2, _eye);
    canvas.drawCircle(const Offset(27, 13), 2, _eye);
  }
}

/// 동전: 닿으면 점수.
class Coin extends Scroller {
  Coin(double x, double y)
      : super(position: Vector2(x, y), size: Vector2(20, 20), anchor: Anchor.center);

  bool taken = false;

  @override
  Rect get hitbox => Rect.fromCenter(center: Offset(position.x, position.y), width: 24, height: 24);

  final Paint _p = Paint()..color = const Color(0xFFFFC107);
  final Paint _in = Paint()..color = const Color(0xFFFFE082);

  @override
  void render(Canvas canvas) {
    final squeeze = (math.cos(t * 6)).abs();
    final w = 20 * (0.3 + 0.7 * squeeze);
    canvas.drawOval(Rect.fromCenter(center: const Offset(10, 10), width: w, height: 20), _p);
    canvas.drawOval(Rect.fromCenter(center: const Offset(10, 10), width: w * 0.5, height: 12), _in);
  }
}

/// 결승 깃발. 주인공이 지나가면 스테이지 클리어.
class GoalFlag extends Scroller {
  GoalFlag(double x)
      : super(position: Vector2(x, GameConfig.groundY), size: Vector2(60, 150), anchor: Anchor.bottomLeft);

  @override
  Rect get hitbox => Rect.fromLTWH(position.x, position.y - 150, 10, 150);

  final Paint _pole = Paint()..color = const Color(0xFFECEFF1);
  final Paint _flag = Paint()..color = const Color(0xFFFFEB3B);
  final Paint _check = Paint()..color = const Color(0xFF212121);

  @override
  void update(double dt) {
    t += dt;
    position.x -= game.speed * dt;
    if (position.x + size.x < -60) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    canvas.drawRect(const Rect.fromLTWH(0, 0, 8, 150), _pole);
    final wave = math.sin(t * 8) * 4;
    final flag = Path()
      ..moveTo(8, 6)
      ..lineTo(58, 16 + wave)
      ..lineTo(8, 46)
      ..close();
    canvas.drawPath(flag, _flag);
    for (var i = 0; i < 3; i++) {
      canvas.drawRect(Rect.fromLTWH(14 + i * 12.0, 18 + (i % 2) * 8.0, 8, 8), _check);
    }
  }
}

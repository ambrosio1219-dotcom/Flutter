import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../config.dart';
import '../hero_dash_game.dart';

/// 주인공. 땅에서 탭하면 점프, 공중에서 탭하면 앞으로 대시 공격.
/// position은 발밑 가운데다 (anchor: bottomCenter).
class HeroPlayer extends PositionComponent with HasGameReference<HeroDashGame> {
  HeroPlayer()
      : super(
          size: Vector2(40, 56),
          anchor: Anchor.bottomCenter,
          priority: 10,
        );

  double vy = 0;
  bool onGround = true;
  bool canDash = true;
  double dashTime = 0;
  double invulnerable = 0;
  double _t = 0;
  double _dashOffset = 0;

  bool get isDashing => dashTime > 0;
  bool get isFalling => !onGround && vy > 0;

  /// 몸통 충돌 상자 (게임 좌표).
  Rect get hitbox => Rect.fromLTWH(position.x - 13, position.y - 52, 26, 50);

  /// 대시 중 칼끝까지 닿는 공격 범위.
  Rect get attackBox =>
      Rect.fromLTWH(position.x - 12, position.y - 78, 100, 92);

  void reset() {
    position = Vector2(GameConfig.heroX, GameConfig.groundY);
    vy = 0;
    onGround = true;
    canDash = true;
    dashTime = 0;
    invulnerable = 0;
    _dashOffset = 0;
  }

  @override
  Future<void> onLoad() async => reset();

  /// 탭 한 번: 땅이면 점프, 공중이면 대시 공격.
  void action() {
    if (onGround) {
      vy = GameConfig.jumpVelocity;
      onGround = false;
    } else if (canDash) {
      canDash = false;
      dashTime = GameConfig.dashDuration;
      vy = math.min(vy, -120);
    }
  }

  /// 적을 밟았을 때 위로 튕긴다. 대시를 다시 쓸 수 있다.
  void bounce() {
    vy = GameConfig.stompBounce;
    onGround = false;
    canDash = true;
  }

  void hurt() {
    invulnerable = GameConfig.hurtInvulnerability;
  }

  @override
  void update(double dt) {
    _t += dt;
    if (invulnerable > 0) invulnerable -= dt;

    if (isDashing) {
      dashTime -= dt;
      vy += GameConfig.gravity * 0.15 * dt;
      _dashOffset = math.min(_dashOffset + 420 * dt, 46);
    } else {
      vy += GameConfig.gravity * dt;
      _dashOffset = math.max(_dashOffset - 160 * dt, 0);
    }
    position.y += vy * dt;
    position.x = GameConfig.heroX + _dashOffset;

    if (position.y >= GameConfig.groundY) {
      position.y = GameConfig.groundY;
      vy = 0;
      onGround = true;
      canDash = true;
    }
  }

  final Paint _body = Paint()..color = const Color(0xFFE53935);
  final Paint _cape = Paint()..color = const Color(0xFF1E3A8A);
  final Paint _skin = Paint()..color = const Color(0xFFFFD3A6);
  final Paint _band = Paint()..color = const Color(0xFFFFC107);
  final Paint _dark = Paint()..color = const Color(0xFF222222);
  final Paint _leg = Paint()..color = const Color(0xFF263238);
  final Paint _slash = Paint()
    ..color = const Color(0xEEFFFFFF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 6
    ..strokeCap = StrokeCap.round;
  final Paint _trail = Paint()..color = const Color(0x55FFFFFF);

  @override
  void render(Canvas canvas) {
    // 무적일 때 깜빡임
    if (invulnerable > 0 && (invulnerable * 12).floor().isEven) return;

    final run = onGround ? math.sin(_t * 22) : 0.0;

    if (isDashing) {
      for (var i = 1; i <= 3; i++) {
        canvas.drawRect(Rect.fromLTWH(-i * 16.0, 14 + i * 6.0, 30, 4), _trail);
      }
    }

    // 망토 (몸 뒤)
    final wave = math.sin(_t * 14) * 5;
    final cape = Path()
      ..moveTo(10, 18)
      ..lineTo(-14 + wave, 40 + (onGround ? 0 : -10))
      ..lineTo(-4, 46)
      ..lineTo(14, 34)
      ..close();
    canvas.drawPath(cape, _cape);

    // 다리
    if (onGround) {
      canvas.drawRect(Rect.fromLTWH(12 + run * 6, 40, 7, 16), _leg);
      canvas.drawRect(Rect.fromLTWH(21 - run * 6, 40, 7, 16), _leg);
    } else {
      canvas.drawRect(Rect.fromLTWH(10, 38, 7, 12), _leg);
      canvas.drawRect(Rect.fromLTWH(22, 40, 7, 14), _leg);
    }

    // 몸통
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(8, 18, 24, 26), const Radius.circular(6)),
      _body,
    );
    canvas.drawRect(const Rect.fromLTWH(8, 36, 24, 4), _band);

    // 머리
    canvas.drawCircle(const Offset(21, 11), 11, _skin);
    canvas.drawRect(const Rect.fromLTWH(10, 5, 22, 5), _band);
    canvas.drawCircle(const Offset(26, 12), 2.2, _dark);

    // 대시 공격: 칼 휘두르기
    if (isDashing) {
      final p = 1 - (dashTime / GameConfig.dashDuration);
      canvas.drawArc(
        const Rect.fromLTWH(10, -14, 70, 70),
        -math.pi / 2 + p * 0.6,
        math.pi * 0.9,
        false,
        _slash,
      );
    }
  }
}

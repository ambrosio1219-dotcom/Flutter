import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../core/models/skin.dart';
import '../config.dart';
import 'hero_art.dart';
import '../hero_dash_game.dart';

/// 탭 한 번으로 일어난 움직임.
enum HeroMove { jump, dash }

/// 주인공. 땅에서 탭하면 점프, 공중에서 탭하면 앞으로 대시 공격.
/// position은 발밑 가운데다 (anchor: bottomCenter).
class HeroPlayer extends PositionComponent with HasGameReference<HeroDashGame> {
  HeroPlayer({required this.skin}) : super(size: Vector2(40, 56), anchor: Anchor.bottomCenter, priority: 10);

  final Skin skin;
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
  Rect get attackBox => Rect.fromLTWH(position.x - 12, position.y - 78, 100, 92);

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

  /// 탭 한 번: 땅이면 점프, 공중이면 대시 공격. 아무 일도 없으면 null.
  HeroMove? action() {
    if (onGround) {
      vy = GameConfig.jumpVelocity;
      onGround = false;
      return HeroMove.jump;
    }
    if (canDash) {
      canDash = false;
      dashTime = GameConfig.dashDuration;
      vy = math.min(vy, -120);
      return HeroMove.dash;
    }
    return null;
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

  @override
  void render(Canvas canvas) {
    // 무적일 때 깜빡임
    if (invulnerable > 0 && (invulnerable * 12).floor().isEven) return;
    paintHero(
      canvas,
      skin,
      t: _t,
      onGround: onGround,
      dashing: isDashing,
      dashProgress: 1 - (dashTime / GameConfig.dashDuration),
    );
  }
}

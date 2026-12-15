import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../config.dart';
import '../hero_dash_game.dart';

/// 하늘, 먼 산, 가까운 언덕, 땅을 그리고 속도에 맞춰 흘려 보낸다.
class Background extends Component with HasGameReference<HeroDashGame> {
  Background() : super(priority: -100);

  double _far = 0;
  double _near = 0;
  double _ground = 0;

  final Paint _skyPaint = Paint();
  final Paint _sunPaint = Paint()..color = const Color(0xFFFFF1B8);
  final Paint _farPaint = Paint()..color = const Color(0xFF7E8CC9);
  final Paint _nearPaint = Paint()..color = const Color(0xFF4E9C6B);
  final Paint _groundPaint = Paint()..color = const Color(0xFF6B4A2E);
  final Paint _grassPaint = Paint()..color = const Color(0xFF5FBF5A);
  final Paint _stripePaint = Paint()..color = const Color(0xFF5A3D25);
  final Paint _cloudPaint = Paint()..color = const Color(0xCCFFFFFF);

  @override
  void update(double dt) {
    final speed = game.phase.value == GamePhase.menu ? 60.0 : game.speed;
    _far = (_far + speed * 0.12 * dt) % 520;
    _near = (_near + speed * 0.35 * dt) % 360;
    _ground = (_ground + speed * dt) % 48;
  }

  @override
  void render(Canvas canvas) {
    final w = game.viewWidth;
    final top = game.viewTop;
    final bottom = top + game.viewHeight;
    const g = GameConfig.groundY;

    // 하늘
    _skyPaint.shader = Gradient.linear(
      Offset(0, top),
      Offset(0, g),
      const [Color(0xFF5EC8F2), Color(0xFFBDEBFF)],
    );
    canvas.drawRect(Rect.fromLTRB(0, top, w, g), _skyPaint);
    canvas.drawCircle(Offset(w * 0.78, 70), 34, _sunPaint);

    // 구름
    for (var i = 0; i < 4; i++) {
      final x = (i * 260.0 - _far * 0.6) % (w + 260) - 80;
      final y = 50.0 + (i % 2) * 40;
      canvas.drawOval(Rect.fromLTWH(x, y, 90, 26), _cloudPaint);
      canvas.drawOval(Rect.fromLTWH(x + 22, y - 14, 50, 30), _cloudPaint);
    }

    // 먼 산
    final far = Path()..moveTo(0, g);
    for (var x = -_far; x < w + 520; x += 520) {
      far
        ..lineTo(x + 40, g - 40)
        ..lineTo(x + 150, g - 150)
        ..lineTo(x + 250, g - 70)
        ..lineTo(x + 360, g - 170)
        ..lineTo(x + 470, g - 60)
        ..lineTo(x + 520, g - 40);
    }
    far
      ..lineTo(w + 520, g)
      ..close();
    canvas.drawPath(far, _farPaint);

    // 가까운 언덕
    final near = Path()..moveTo(0, g);
    for (var x = -_near; x < w + 360; x += 4) {
      final y = g - 45 - math.sin((x + _near) / 360 * math.pi * 2) * 22;
      near.lineTo(x, y);
    }
    near
      ..lineTo(w, g)
      ..close();
    canvas.drawPath(near, _nearPaint);

    // 땅
    canvas.drawRect(Rect.fromLTRB(0, g, w, bottom), _groundPaint);
    for (var x = -_ground; x < w; x += 48) {
      canvas.drawRect(Rect.fromLTWH(x, g + 18, 24, 8), _stripePaint);
      canvas.drawRect(Rect.fromLTWH(x + 24, g + 40, 24, 8), _stripePaint);
    }
    canvas.drawRect(Rect.fromLTRB(0, g, w, g + 10), _grassPaint);
  }
}

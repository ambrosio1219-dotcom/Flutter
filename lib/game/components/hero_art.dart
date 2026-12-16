import 'dart:math' as math;
import 'dart:ui';

import '../../core/models/skin.dart';

/// 주인공 그림. 게임 화면과 메뉴(캐릭터 선택·상점)에서 함께 쓴다.
/// 40x56 칸 안에 그린다.
void paintHero(
  Canvas canvas,
  Skin skin, {
  double t = 0,
  bool onGround = true,
  bool dashing = false,
  double dashProgress = 0,
}) {
  final body = Paint()..color = skin.body;
  final cape = Paint()..color = skin.cape;
  final band = Paint()..color = skin.band;
  final skinTone = Paint()..color = const Color(0xFFFFD3A6);
  final dark = Paint()..color = const Color(0xFF222222);
  final leg = Paint()..color = const Color(0xFF263238);

  final run = onGround ? math.sin(t * 22) : 0.0;

  if (dashing) {
    final trail = Paint()..color = const Color(0x55FFFFFF);
    for (var i = 1; i <= 3; i++) {
      canvas.drawRect(Rect.fromLTWH(-i * 16.0, 14 + i * 6.0, 30, 4), trail);
    }
  }

  final wave = math.sin(t * 14) * 5;
  final capePath = Path()
    ..moveTo(10, 18)
    ..lineTo(-14 + wave, 40 + (onGround ? 0 : -10))
    ..lineTo(-4, 46)
    ..lineTo(14, 34)
    ..close();
  canvas.drawPath(capePath, cape);

  if (onGround) {
    canvas.drawRect(Rect.fromLTWH(12 + run * 6, 40, 7, 16), leg);
    canvas.drawRect(Rect.fromLTWH(21 - run * 6, 40, 7, 16), leg);
  } else {
    canvas.drawRect(const Rect.fromLTWH(10, 38, 7, 12), leg);
    canvas.drawRect(const Rect.fromLTWH(22, 40, 7, 14), leg);
  }

  canvas.drawRRect(
    RRect.fromRectAndRadius(const Rect.fromLTWH(8, 18, 24, 26), const Radius.circular(6)),
    body,
  );
  canvas.drawRect(const Rect.fromLTWH(8, 36, 24, 4), band);

  canvas.drawCircle(const Offset(21, 11), 11, skinTone);
  canvas.drawRect(const Rect.fromLTWH(10, 5, 22, 5), band);
  canvas.drawCircle(const Offset(26, 12), 2.2, dark);

  if (dashing) {
    final slash = Paint()
      ..color = const Color(0xEEFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      const Rect.fromLTWH(10, -14, 70, 70),
      -math.pi / 2 + dashProgress * 0.6,
      math.pi * 0.9,
      false,
      slash,
    );
  }
}

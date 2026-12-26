import 'dart:math';

import 'package:flutter/widgets.dart';

import '../game/guitar.dart';

/// 기타 한 대 그림 (픽셀). 세로로 세운 모습. 통기타는 둥근 몸통과 소리 구멍,
/// 일렉은 각진 몸통과 픽업. 상점과 악기점에서 쓴다.
class GuitarIcon extends CustomPainter {
  GuitarIcon(this.model);
  final GuitarModel model;

  @override
  void paint(Canvas c, Size s) {
    // 24 x 48 격자에 그리고 크기에 맞춰 늘린다.
    final k = min(s.height / 48, s.width / 24 * .8).clamp(0.1, 100.0);
    final ox = (s.width - 24 * k) / 2;
    final p = Paint()..isAntiAlias = false;
    void r(double x, double y, double w, double h, Color col) =>
        c.drawRect(Rect.fromLTWH(ox + x * k, y * k, w * k, h * k), p..color = col);
    final body = Color(model.body);
    final dark = Color.lerp(body, const Color(0xff000000), .45)!;
    final light = Color.lerp(body, const Color(0xffffffff), .25)!;
    const wood = Color(0xff5a3a24);
    const metal = Color(0xffd8d4c8);
    // 헤드와 줄감개
    r(9, 0, 6, 6, wood);
    r(7, 1, 2, 1, metal);
    r(15, 1, 2, 1, metal);
    r(7, 3, 2, 1, metal);
    r(15, 3, 2, 1, metal);
    // 넥
    r(10, 6, 4, 18, const Color(0xff7a5236));
    for (var f = 0; f < 5; f++) {
      r(10, 9 + f * 3.0, 4, 1, metal);
    }
    if (model.electric) {
      // 각진 일렉 몸통
      r(4, 24, 16, 20, dark);
      r(5, 24, 14, 19, body);
      r(3, 28, 2, 12, body);
      r(19, 26, 2, 10, body);
      r(6, 25, 4, 3, light);
      // 픽업 두 개와 브리지
      r(8, 30, 8, 2, const Color(0xff1e1a1c));
      r(8, 35, 8, 2, const Color(0xff1e1a1c));
      r(8, 40, 8, 1, metal);
      // 노브
      r(16, 39, 2, 2, metal);
    } else {
      // 둥근 통기타 몸통 (위가 좁고 아래가 넓다)
      r(6, 23, 12, 8, dark);
      r(7, 23, 10, 7, body);
      r(3, 30, 18, 15, dark);
      r(4, 30, 16, 14, body);
      r(5, 29, 14, 2, body);
      r(6, 24, 3, 2, light);
      // 소리 구멍과 브리지
      r(9, 31, 6, 5, const Color(0xff2a1a12));
      r(8, 40, 8, 2, wood);
    }
    // 줄
    for (final x in const [11.0, 12.0, 13.0]) {
      r(x, 6, .4, model.electric ? 34 : 34, const Color(0x99f0ead8));
    }
  }

  @override
  bool shouldRepaint(covariant GuitarIcon old) => old.model.id != model.id;
}

/// 악기점 벽: 기타들이 나란히 걸려 있다.
class GuitarWall extends CustomPainter {
  GuitarWall(this.owned);
  final Set<String> owned;

  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..isAntiAlias = false;
    // 벽과 바닥
    c.drawRect(Offset.zero & s, p..color = const Color(0xff4a3e5a));
    for (var x = 0.0; x < s.width; x += 24) {
      c.drawRect(Rect.fromLTWH(x, 0, 1, s.height * .78), p..color = const Color(0xff433852));
    }
    c.drawRect(Rect.fromLTWH(0, s.height * .78, s.width, s.height * .22), p..color = const Color(0xff6a4a36));
    c.drawRect(Rect.fromLTWH(0, s.height * .78, s.width, 3), p..color = const Color(0xff3a2a20));
    // 가로대와 기타
    final n = guitarModels.length;
    final gw = s.width / n;
    final top = s.height * .16;
    final h = s.height * .55;
    c.drawRect(Rect.fromLTWH(8, top - 6, s.width - 16, 4), p..color = const Color(0xff8a6a4a));
    for (var i = 0; i < n; i++) {
      final g = guitarModels[i];
      c.save();
      c.translate(i * gw, top);
      GuitarIcon(g).paint(c, Size(gw, h));
      c.restore();
      // 가격표
      final tag = Rect.fromLTWH(i * gw + gw / 2 - 14, top + h + 6, 28, 10);
      c.drawRect(tag, p..color = owned.contains(g.id) ? const Color(0xff7fd1b9) : const Color(0xfff6eedd));
    }
  }

  @override
  bool shouldRepaint(covariant GuitarWall old) => old.owned.length != owned.length;
}

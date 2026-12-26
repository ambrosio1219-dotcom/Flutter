import 'dart:math';
import 'dart:ui';

import 'iso.dart';

/// 방을 그릴 때 필요한 지금 상태.
class IsoState {
  IsoState({
    required this.t,
    required this.level,
    required this.monitorOn,
    required this.typing,
    required this.lampOn,
    required this.guitarOut,
    required this.musicOn,
    required this.sleeping,
    required this.treats,
    this.upgraded = const {'desk', 'bed', 'shelf', 'coffee'},
    this.guitarBody = 0xffd08a3a,
  });

  /// 기타 몸통 색 (든 기타 브랜드).
  final int guitarBody;

  /// 좋은 것으로 바꾼 가구. 없으면 낡은 것(박스 책상, 바닥 매트리스 등)으로 그린다.
  final Set<String> upgraded;
  final double t;
  final int level;
  final bool monitorOn;
  final double typing;
  final bool lampOn;
  final bool guitarOut;
  final bool musicOn;
  final bool sleeping;
  final bool treats;

  bool up(String id) => upgraded.contains(id);
}

/// 방 단계별 벽지·바닥 색.
class RoomPalette {
  const RoomPalette(this.wall, this.wallStripe, this.base, this.floor, this.floorLine, this.rug, this.rugEdge);
  final Color wall, wallStripe, base, floor, floorLine, rug, rugEdge;
}

const roomPalettes = [
  RoomPalette(
    Color(0xff5d5476),
    Color(0xff564d6e),
    Color(0xff3f3550),
    Color(0xff7a5a43),
    Color(0xff644837),
    Color(0xffa86a72),
    Color(0xff8a5260),
  ),
  RoomPalette(
    Color(0xff6c6a86),
    Color(0xff65627e),
    Color(0xff474158),
    Color(0xff8a6648),
    Color(0xff73523a),
    Color(0xff6f8fa8),
    Color(0xff557590),
  ),
  RoomPalette(
    Color(0xff7d7393),
    Color(0xff766c8b),
    Color(0xff514864),
    Color(0xff9a7454),
    Color(0xff815f44),
    Color(0xffc9a46a),
    Color(0xffa6824e),
  ),
];

Color _shade(Color c, double k) => Color.fromARGB(
  (c.a * 255).round(),
  (c.r * 255 * k).clamp(0, 255).round(),
  (c.g * 255 * k).clamp(0, 255).round(),
  (c.b * 255 * k).clamp(0, 255).round(),
);

const _ink = Color(0xff2a2233);

/// 비스듬한 방의 붓.
/// [hd]가 켜져 있으면 부드러운 가장자리, 면마다 명암 그라데이션, 바닥에 닿는 그림자를 그린다.
/// 꺼져 있으면 예전처럼 계단 같은 또렷한 픽셀 선.
class IsoPen {
  IsoPen(this.c);
  final Canvas c;

  /// 고화질 그림 (명암 그라데이션과 그림자).
  static bool hd = true;

  /// 가장자리를 부드럽게 섞을지. 고운 픽셀 판에 그릴 때는 꺼서 픽셀 가장자리를 또렷하게.
  static bool aa = false;

  static Paint _p(Color col) => Paint()
    ..color = col
    ..isAntiAlias = hd && aa;

  static double _r(double v) => hd ? v : v.roundToDouble();

  Path _path(List<Offset> pts) {
    final path = Path()..moveTo(_r(pts[0].dx), _r(pts[0].dy));
    for (final p in pts.skip(1)) {
      path.lineTo(_r(p.dx), _r(p.dy));
    }
    return path..close();
  }

  void poly(List<Offset> pts, Color col) => c.drawPath(_path(pts), _p(col));

  /// 위에서 아래로 (또는 a에서 b로) 색이 변하는 면.
  void polyGrad(List<Offset> pts, Offset a, Offset b, Color ca, Color cb) {
    if (!hd) {
      poly(pts, Color.lerp(ca, cb, .5)!);
      return;
    }
    c.drawPath(
      _path(pts),
      Paint()
        ..isAntiAlias = aa
        ..shader = Gradient.linear(a, b, [ca, cb]),
    );
  }

  void line(Offset a, Offset b, Color col, [double w = 1]) {
    if (hd) {
      c.drawLine(a, b, _p(col.withValues(alpha: col.a * .8))..strokeWidth = w * .75);
      return;
    }
    c.drawLine(
      Offset(a.dx.roundToDouble() + .5, a.dy.roundToDouble() + .5),
      Offset(b.dx.roundToDouble() + .5, b.dy.roundToDouble() + .5),
      _p(col)..strokeWidth = 1,
    );
  }

  void dot(Offset a, Color col, [double w = 1, double h = 1]) {
    if (hd) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(a.dx, a.dy, w, h), Radius.circular(min(w, h) * .3)), _p(col));
      return;
    }
    c.drawRect(Rect.fromLTWH(a.dx.roundToDouble(), a.dy.roundToDouble(), w, h), _p(col));
  }

  /// 바닥에 닿은 물건 밑의 부드러운 그림자. 창이 왼쪽 벽에 있어 오른쪽 앞으로 길게 진다.
  void floorShadow(double x0, double y0, double x1, double y1, double height) {
    if (!hd) return;
    final p = Iso.p;
    final reach = (height / 60).clamp(.1, .7);
    for (var i = 0; i < 3; i++) {
      final g = .05 + i * .07;
      final a = [.16, .09, .05][i];
      poly([
        p(x0 - g * .4, y0 + g * .2),
        p(x1 + g + reach, y0 + g * .2),
        p(x1 + g + reach, y1 + g + reach * .5),
        p(x0 - g * .4, y1 + g + reach * .5),
      ], Color.fromRGBO(20, 12, 24, a));
    }
  }

  /// 상자 하나. 윗면, 왼쪽 앞면(gy 끝), 오른쪽 앞면(gx 끝)을 칠하고 테두리를 두른다.
  void box(
    double x0,
    double y0,
    double x1,
    double y1,
    double z0,
    double z1,
    Color col, {
    Color? top,
    Color? left,
    Color? right,
    bool outline = true,
  }) {
    final t = top ?? _shade(col, 1.12);
    final l = left ?? col;
    final r = right ?? _shade(col, .78);
    final p = Iso.p;
    if (!hd) {
      poly([p(x0, y1, z0), p(x1, y1, z0), p(x1, y1, z1), p(x0, y1, z1)], l);
      poly([p(x1, y0, z0), p(x1, y1, z0), p(x1, y1, z1), p(x1, y0, z1)], r);
      poly([p(x0, y0, z1), p(x1, y0, z1), p(x1, y1, z1), p(x0, y1, z1)], t);
      if (outline) {
        final o = _ink.withValues(alpha: .55);
        line(p(x0, y0, z1), p(x1, y0, z1), o);
        line(p(x0, y0, z1), p(x0, y1, z1), o);
        line(p(x0, y1, z1), p(x0, y1, z0), o);
        line(p(x1, y0, z1), p(x1, y0, z0), o);
        line(p(x0, y1, z0), p(x1, y1, z0), o);
        line(p(x1, y1, z0), p(x1, y0, z0), o);
        line(p(x1, y1, z1), p(x1, y1, z0), _shade(t, 1.08));
      }
      return;
    }
    final h = z1 - z0;
    if (z0 <= .5 && h > 3 && outline) floorShadow(x0, y0, x1, y1, h);
    // 앞면들: 위는 밝고 아래로 갈수록 어두워진다 (바닥 쪽 그늘).
    final dim = h > 6 ? .8 : .92;
    polyGrad(
      [p(x0, y1, z0), p(x1, y1, z0), p(x1, y1, z1), p(x0, y1, z1)],
      p(x0, y1, z1),
      p(x0, y1, z0),
      _shade(l, 1.06),
      _shade(l, dim),
    );
    polyGrad(
      [p(x1, y0, z0), p(x1, y1, z0), p(x1, y1, z1), p(x1, y0, z1)],
      p(x1, y1, z1),
      p(x1, y1, z0),
      _shade(r, 1.02),
      _shade(r, dim - .04),
    );
    // 윗면: 창 쪽(왼쪽 뒤)이 밝다.
    polyGrad(
      [p(x0, y0, z1), p(x1, y0, z1), p(x1, y1, z1), p(x0, y1, z1)],
      p(x0, y0, z1),
      p(x1, y1, z1),
      _shade(t, 1.08),
      _shade(t, .97),
    );
    if (outline) {
      final o = _ink.withValues(alpha: .32);
      line(p(x0, y0, z1), p(x1, y0, z1), o);
      line(p(x0, y0, z1), p(x0, y1, z1), o);
      line(p(x0, y1, z1), p(x0, y1, z0), o);
      line(p(x1, y0, z1), p(x1, y0, z0), o);
      line(p(x0, y1, z0), p(x1, y1, z0), o);
      line(p(x1, y1, z0), p(x1, y0, z0), o);
      // 모서리에 맺힌 빛
      final hi = _shade(t, 1.25).withValues(alpha: .7);
      line(p(x0, y1, z1), p(x1, y1, z1), hi);
      line(p(x1, y1, z1), p(x1, y0, z1), hi.withValues(alpha: .45));
      line(p(x1, y1, z1), p(x1, y1, z0), _shade(t, 1.1).withValues(alpha: .5));
    }
  }
}

/// 가구 하나를 자기 좌표(앞이 ly+ 쪽)로 그리게 돕는다. rot 1이면 축을 바꿔 앞이 gx+ 로 간다.
class _Local {
  _Local(this.pen, this.pl);
  final IsoPen pen;
  final Placement pl;

  (double, double) w(double lx, double ly) => pl.rot == 0 ? (pl.gx + lx, pl.gy + ly) : (pl.gx + ly, pl.gy + lx);

  Offset at(double lx, double ly, [double z = 0]) {
    final (gx, gy) = w(lx, ly);
    return Iso.p(gx, gy, z);
  }

  void box(
    double lx0,
    double ly0,
    double lx1,
    double ly1,
    double z0,
    double z1,
    Color col, {
    Color? top,
    Color? front,
    Color? side,
    bool outline = true,
  }) {
    final (ax, ay) = w(lx0, ly0);
    final (bx, by) = w(lx1, ly1);
    // rot 0 이면 앞면이 왼쪽 앞(gy끝), rot 1 이면 오른쪽 앞(gx끝)
    pen.box(
      min(ax, bx),
      min(ay, by),
      max(ax, bx),
      max(ay, by),
      z0,
      z1,
      col,
      top: top,
      left: pl.rot == 0 ? front : side,
      right: pl.rot == 0 ? side : front,
      outline: outline,
    );
  }

  /// 앞면 위의 평평한 사각형 (화면, 서랍, 문 등). lx 구간, z 구간, 앞면 ly 위치.
  void face(double lx0, double lx1, double ly, double z0, double z1, Color col) {
    pen.poly([at(lx0, ly, z0), at(lx1, ly, z0), at(lx1, ly, z1), at(lx0, ly, z1)], col);
  }
}

/// 방을 그리는 화가. 벽·바닥은 [paintRoom], 가구는 [paintFurniture] 로 깊이 순서에 맞춰 부른다.
class IsoPainter {
  IsoPainter(this.plan, this.s);
  final RoomPlan plan;
  final IsoState s;

  RoomPalette get pal => roomPalettes[s.level.clamp(0, 2)];

  /// 바닥 받침, 바닥, 벽, 창틀, 현관. [sky]는 창유리 영역에 하늘을 그린다.
  void paintRoom(Canvas c, void Function(Canvas c, Rect glass) sky) {
    final pen = IsoPen(c);
    final p = Iso.p;
    const cw = Iso.cols * 1.0, rw = Iso.rows * 1.0;
    // 방 아래 받침 (방이 상자처럼 떠 보이게)
    pen.poly([p(0, rw, 0), p(cw, rw, 0), p(cw, rw, -14), p(0, rw, -14)], const Color(0xff2e2538));
    pen.poly([p(cw, 0, 0), p(cw, rw, 0), p(cw, rw, -14), p(cw, 0, -14)], const Color(0xff241d2c));
    if (IsoPen.hd) {
      c.drawPicture(_floorPicture());
    } else {
      // 바닥
      pen.poly([p(0, 0), p(cw, 0), p(cw, rw), p(0, rw)], pal.floor);
      // 마루 널: gx 방향으로 길게, 이음매는 엇갈리게
      for (var y = 0.0; y <= rw; y += .5) {
        pen.line(p(0, y), p(cw, y), pal.floorLine);
      }
      for (var row = 0; row < Iso.rows * 2; row++) {
        final y0 = row * .5, y1 = y0 + .5;
        for (var x = (row % 3) * .7 + .4; x < cw; x += 2.1) {
          pen.line(p(x, y0), p(x, y1), pal.floorLine);
        }
        // 널마다 살짝 다른 밝기
        if (row % 4 == 1) {
          pen.poly([p(0, y0 + .05), p(cw, y0 + .05), p(cw, y1 - .05), p(0, y1 - .05)], _shade(pal.floor, 1.04));
        }
      }
      // 벽 그림자 (벽 쪽 바닥이 살짝 어둡게)
      pen.poly([p(0, 0), p(cw, 0), p(cw, .35), p(.35, .35), p(.35, rw), p(0, rw)], const Color(0x22000000));

      // 왼쪽 벽 (gx = 0)
      const H = Iso.wallH;
      pen.poly([p(0, 0, 0), p(0, rw, 0), p(0, rw, H), p(0, 0, H)], _shade(pal.wall, 1.06));
      for (var y = .25; y < rw; y += .5) {
        pen.poly([p(0, y, 8), p(0, y + .12, 8), p(0, y + .12, H), p(0, y, H)], _shade(pal.wallStripe, 1.06));
      }
      // 오른쪽 벽 (gy = 0)
      pen.poly([p(0, 0, 0), p(cw, 0, 0), p(cw, 0, H), p(0, 0, H)], _shade(pal.wall, .9));
      for (var x = .25; x < cw; x += .5) {
        pen.poly([p(x, 0, 8), p(x + .12, 0, 8), p(x + .12, 0, H), p(x, 0, H)], _shade(pal.wallStripe, .9));
      }
      // 걸레받이
      pen.poly([p(0, 0, 0), p(0, rw, 0), p(0, rw, 8), p(0, 0, 8)], pal.base);
      pen.poly([p(0, 0, 0), p(cw, 0, 0), p(cw, 0, 8), p(0, 0, 8)], _shade(pal.base, .85));
      // 벽 윗단 (잘린 벽 두께)
      pen.poly([p(0, 0, H), p(cw, 0, H), p(cw + .12, -.12, H), p(-.12, -.12, H)], const Color(0xff2e2538));
      pen.poly([p(0, 0, H), p(-.12, -.12, H), p(-.12, rw, H), p(0, rw, H)], const Color(0xff3a3046));
      pen.line(p(0, 0, 0), p(0, 0, H), _shade(pal.wall, .7));
    }

    // 창문 (왼쪽 벽)
    final w = windowFeature;
    pen.poly([
      p(0, w.gy0 - .12, w.z0 - 6),
      p(0, w.gy1 + .12, w.z0 - 6),
      p(0, w.gy1 + .12, w.z1 + 6),
      p(0, w.gy0 - .12, w.z1 + 6),
    ], const Color(0xffe8dcc4));
    final glass = Path()
      ..moveTo(p(0, w.gy0, w.z0).dx, p(0, w.gy0, w.z0).dy)
      ..lineTo(p(0, w.gy1, w.z0).dx, p(0, w.gy1, w.z0).dy)
      ..lineTo(p(0, w.gy1, w.z1).dx, p(0, w.gy1, w.z1).dy)
      ..lineTo(p(0, w.gy0, w.z1).dx, p(0, w.gy0, w.z1).dy)
      ..close();
    c.save();
    c.clipPath(glass, doAntiAlias: false);
    sky(c, glassRect);
    c.restore();
    // 창살
    final midY = (w.gy0 + w.gy1) / 2, midZ = (w.z0 + w.z1) / 2;
    pen.poly([
      p(0, midY - .04, w.z0),
      p(0, midY + .04, w.z0),
      p(0, midY + .04, w.z1),
      p(0, midY - .04, w.z1),
    ], const Color(0xffe8dcc4));
    pen.poly([
      p(0, w.gy0, midZ - 2),
      p(0, w.gy1, midZ - 2),
      p(0, w.gy1, midZ + 2),
      p(0, w.gy0, midZ + 2),
    ], const Color(0xffe8dcc4));
    // 창턱
    pen.box(0, w.gy0 - .2, .22, w.gy1 + .2, w.z0 - 8, w.z0 - 4, const Color(0xffd8cab0));
    // 커튼
    for (final (a, b) in [(w.gy0 - .5, w.gy0 + .05), (w.gy1 - .05, w.gy1 + .5)]) {
      pen.poly([
        p(.04, a, 6 + w.z0 - 30),
        p(.04, b, 6 + w.z0 - 30),
        p(.04, b, w.z1 + 10),
        p(.04, a, w.z1 + 10),
      ], const Color(0xffcfc3c8));
      for (var k = a + .1; k < b; k += .14) {
        pen.line(p(.04, k, w.z0 - 22), p(.04, k, w.z1 + 8), const Color(0xffb3a6b0));
      }
    }
    pen.poly([
      p(.04, w.gy0 - .6, w.z1 + 10),
      p(.04, w.gy1 + .6, w.z1 + 10),
      p(.04, w.gy1 + .6, w.z1 + 13),
      p(.04, w.gy0 - .6, w.z1 + 13),
    ], const Color(0xff8a6a4a));

    // 욕실 문 (왼쪽 벽, 흰 문)
    final b = bathFeature;
    pen.poly([
      p(0, b.gy0 - .06, 0),
      p(0, b.gy1 + .06, 0),
      p(0, b.gy1 + .06, b.z1 + 4),
      p(0, b.gy0 - .06, b.z1 + 4),
    ], const Color(0xff9a8e86));
    pen.poly([p(0, b.gy0, 0), p(0, b.gy1, 0), p(0, b.gy1, b.z1), p(0, b.gy0, b.z1)], const Color(0xffe4ddd2));
    pen.poly([
      p(0, b.gy0 + .2, b.z1 - 22),
      p(0, b.gy1 - .2, b.z1 - 22),
      p(0, b.gy1 - .2, b.z1 - 8),
      p(0, b.gy0 + .2, b.z1 - 8),
    ], const Color(0xffa9c4d6));
    pen.dot(p(0, b.gy1 - .14, 34), const Color(0xff8a8f9a), 2, 2);
    pen.poly([p(0, b.gy0 + .1), p(.5, b.gy0 + .1), p(.5, b.gy1 - .1), p(0, b.gy1 - .1)], const Color(0xffb7c9cf));

    // 현관 (왼쪽 벽)
    final d = doorFeature;
    pen.poly([
      p(0, d.gy0 - .08, 0),
      p(0, d.gy1 + .08, 0),
      p(0, d.gy1 + .08, d.z1 + 5),
      p(0, d.gy0 - .08, d.z1 + 5),
    ], const Color(0xff3a2e28));
    pen.poly([p(0, d.gy0, 0), p(0, d.gy1, 0), p(0, d.gy1, d.z1), p(0, d.gy0, d.z1)], const Color(0xff8a5a3c));
    for (final (z0, z1) in [(8.0, 34.0), (40.0, 66.0)]) {
      pen.poly([
        p(0, d.gy0 + .18, z0),
        p(0, d.gy1 - .18, z0),
        p(0, d.gy1 - .18, z1),
        p(0, d.gy0 + .18, z1),
      ], const Color(0xff7a4e34));
    }
    pen.dot(p(0, d.gy1 - .14, 36), const Color(0xfff2c879), 2, 2);
    // 현관 매트
    pen.poly([p(0, d.gy0 + .05), p(.7, d.gy0 + .05), p(.7, d.gy1 - .05), p(0, d.gy1 - .05)], const Color(0xff5f7a5a));
    pen.poly([
      p(.08, d.gy0 + .15),
      p(.62, d.gy0 + .15),
      p(.62, d.gy1 - .15),
      p(.08, d.gy1 - .15),
    ], const Color(0xff6f8c69));

    // 오른쪽 벽: 코드 포스터와 선반
    pen.poly([p(.45, 0, 58), p(1.25, 0, 58), p(1.25, 0, 92), p(.45, 0, 92)], const Color(0xff263049));
    for (var i = 0; i < 4; i++) {
      final z = 85.0 - i * 7;
      pen.poly([
        p(.6, 0, z),
        p(.6 + .25 + (i % 3) * .12, 0, z),
        p(.6 + .25 + (i % 3) * .12, 0, z - 2),
        p(.6, 0, z - 2),
      ], [const Color(0xff7fd1b9), const Color(0xfff2c879), const Color(0xff9aa8ff), const Color(0xffe58a9a)][i]);
    }
    pen.box(4.1, 0, 5.9, .3, 94, 97, const Color(0xff8a6a4a), outline: false);
  }

  static Picture? _floorPic;
  static int _floorLevel = -1;

  /// 바닥과 벽은 거의 바뀌지 않으니 한 번 그려 두고 매 프레임 다시 쓴다.
  Picture _floorPicture() {
    final lv = s.level.clamp(0, 2);
    final cached = _floorPic;
    if (cached != null && _floorLevel == lv) return cached;
    final rec = PictureRecorder();
    final cc = Canvas(rec);
    _hdFloorAndWalls(cc, IsoPen(cc));
    _floorPic?.dispose();
    _floorLevel = lv;
    return _floorPic = rec.endRecording();
  }

  /// 고화질 바닥과 벽: 널마다 다른 결, 벽 모서리와 바닥 이음매의 그늘, 위아래 명암.
  void _hdFloorAndWalls(Canvas c, IsoPen pen) {
    final p = Iso.p;
    const cw = Iso.cols * 1.0, rw = Iso.rows * 1.0;
    const H = Iso.wallH;
    // 바닥: 창 쪽이 밝고 먼 구석이 어둡다
    pen.polyGrad(
      [p(0, 0), p(cw, 0), p(cw, rw), p(0, rw)],
      p(0, rw * .45),
      p(cw, rw),
      _shade(pal.floor, 1.1),
      _shade(pal.floor, .86),
    );
    // 마루 널
    final rnd = Random(7);
    for (var row = 0; row < Iso.rows * 2; row++) {
      final y0 = row * .5, y1 = y0 + .5;
      var x = -((row * 37) % 9) * .2;
      while (x < cw) {
        final len = 1.6 + rnd.nextDouble() * 1.4;
        final xa = max(0.0, x), xb = min(cw, x + len);
        final tone = rnd.nextDouble();
        final col = tone < .5
            ? Color.fromRGBO(0, 0, 0, .03 + tone * .08)
            : Color.fromRGBO(255, 236, 210, .02 + (tone - .5) * .07);
        pen.poly([p(xa, y0), p(xb, y0), p(xb, y1), p(xa, y1)], col);
        // 나뭇결
        for (var k = 0; k < 2; k++) {
          final gy = y0 + .14 + k * .2 + rnd.nextDouble() * .05;
          final ga = xa + rnd.nextDouble() * .3, gb = xb - rnd.nextDouble() * .3;
          if (gb > ga) pen.line(p(ga, gy), p(gb, gy), Color.fromRGBO(60, 36, 20, .07), .8);
        }
        if (x + len < cw) pen.line(p(x + len, y0), p(x + len, y1), pal.floorLine.withValues(alpha: .55));
        x += len;
      }
      pen.line(p(0, y1), p(cw, y1), pal.floorLine.withValues(alpha: .45));
    }
    // 벽 쪽 바닥 그늘 (두 벽을 따라)
    pen.polyGrad(
      [p(0, 0), p(cw, 0), p(cw, .8), p(0, .8)],
      p(0, 0),
      p(0, .8),
      const Color(0x44100818),
      const Color(0x00100818),
    );
    pen.polyGrad(
      [p(0, 0), p(.8, 0), p(.8, rw), p(0, rw)],
      p(0, 0),
      p(.8, 0),
      const Color(0x44100818),
      const Color(0x00100818),
    );

    // 왼쪽 벽 (gx = 0): 위가 살짝 어둡고 아래로 밝아진다
    pen.polyGrad(
      [p(0, 0, 0), p(0, rw, 0), p(0, rw, H), p(0, 0, H)],
      p(0, rw / 2, H),
      p(0, rw / 2, 0),
      _shade(pal.wall, .92),
      _shade(pal.wall, 1.12),
    );
    for (var y = .25; y < rw; y += .5) {
      pen.poly([p(0, y, 8), p(0, y + .12, 8), p(0, y + .12, H), p(0, y, H)], pal.wallStripe.withValues(alpha: .45));
    }
    // 오른쪽 벽 (gy = 0): 빛을 덜 받아 조금 더 어둡다
    pen.polyGrad(
      [p(0, 0, 0), p(cw, 0, 0), p(cw, 0, H), p(0, 0, H)],
      p(cw / 2, 0, H),
      p(cw / 2, 0, 0),
      _shade(pal.wall, .8),
      _shade(pal.wall, .98),
    );
    for (var x = .25; x < cw; x += .5) {
      pen.poly([
        p(x, 0, 8),
        p(x + .12, 0, 8),
        p(x + .12, 0, H),
        p(x, 0, H),
      ], _shade(pal.wallStripe, .9).withValues(alpha: .45));
    }
    // 걸레받이
    pen.polyGrad(
      [p(0, 0, 0), p(0, rw, 0), p(0, rw, 8), p(0, 0, 8)],
      p(0, 0, 8),
      p(0, 0, 0),
      _shade(pal.base, 1.15),
      pal.base,
    );
    pen.polyGrad(
      [p(0, 0, 0), p(cw, 0, 0), p(cw, 0, 8), p(0, 0, 8)],
      p(0, 0, 8),
      p(0, 0, 0),
      _shade(pal.base, 1.0),
      _shade(pal.base, .8),
    );
    pen.line(p(0, 0, 8), p(0, rw, 8), _shade(pal.base, 1.4).withValues(alpha: .6));
    pen.line(p(0, 0, 8), p(cw, 0, 8), _shade(pal.base, 1.3).withValues(alpha: .5));
    // 벽 아래 그늘 (바닥과 만나는 곳)
    pen.polyGrad(
      [p(0, 0, 8), p(0, rw, 8), p(0, rw, 26), p(0, 0, 26)],
      p(0, 0, 8),
      p(0, 0, 26),
      const Color(0x30100818),
      const Color(0x00100818),
    );
    pen.polyGrad(
      [p(0, 0, 8), p(cw, 0, 8), p(cw, 0, 26), p(0, 0, 26)],
      p(0, 0, 8),
      p(0, 0, 26),
      const Color(0x30100818),
      const Color(0x00100818),
    );
    // 벽 모서리 그늘
    pen.polyGrad(
      [p(0, 0, 0), p(.9, 0, 0), p(.9, 0, H), p(0, 0, H)],
      p(0, 0, 40),
      p(.9, 0, 40),
      const Color(0x38100818),
      const Color(0x00100818),
    );
    pen.polyGrad(
      [p(0, 0, 0), p(0, .9, 0), p(0, .9, H), p(0, 0, H)],
      p(0, 0, 40),
      p(0, .9, 40),
      const Color(0x30100818),
      const Color(0x00100818),
    );
    // 천장 쪽 그늘
    pen.polyGrad(
      [p(0, 0, H - 26), p(cw, 0, H - 26), p(cw, 0, H), p(0, 0, H)],
      p(0, 0, H),
      p(0, 0, H - 26),
      const Color(0x2a100818),
      const Color(0x00100818),
    );
    pen.polyGrad(
      [p(0, 0, H - 26), p(0, rw, H - 26), p(0, rw, H), p(0, 0, H)],
      p(0, 0, H),
      p(0, 0, H - 26),
      const Color(0x22100818),
      const Color(0x00100818),
    );
    // 벽 윗단 (잘린 벽 두께)
    pen.poly([p(0, 0, H), p(cw, 0, H), p(cw + .12, -.12, H), p(-.12, -.12, H)], const Color(0xff2e2538));
    pen.poly([p(0, 0, H), p(-.12, -.12, H), p(-.12, rw, H), p(0, rw, H)], const Color(0xff3a3046));
    pen.line(p(0, 0, H), p(cw, 0, H), const Color(0x55ffffff), .6);
    pen.line(p(0, 0, H), p(0, rw, H), const Color(0x55ffffff), .6);
  }

  /// 창유리를 감싸는 사각형 (하늘을 이 안에 그리고 창 모양으로 자른다).
  static Rect get glassRect {
    final w = windowFeature;
    final a = Iso.p(0, w.gy0, w.z1), b = Iso.p(0, w.gy1, w.z0);
    return Rect.fromLTRB(b.dx, a.dy, a.dx, b.dy);
  }

  /// 모니터 화면 가운데 (빛, 반짝이).
  Offset get monitorCenter {
    final pl = plan.placements['desk'];
    if (pl == null) return Iso.p(2, 1, 40);
    return _Local(IsoPen(_nullCanvas), pl).at(1, .25, 42);
  }

  /// 스탠드 갓 자리 (빛).
  Offset? get lampHead {
    final pl = plan.placements['lamp'];
    if (pl == null) return null;
    return _Local(IsoPen(_nullCanvas), pl).at(.5, .5, 66);
  }

  /// 책상 스탠드 자리.
  Offset get deskLamp {
    final pl = plan.placements['desk'];
    if (pl == null) return Iso.p(2, 1, 40);
    return _Local(IsoPen(_nullCanvas), pl).at(1.8, .3, 44);
  }

  static final Canvas _nullCanvas = Canvas(PictureRecorder());

  /// 가구 하나를 그린다.
  void paintFurniture(Canvas c, String id) {
    final pl = plan.placements[id];
    if (pl == null) return;
    final pen = IsoPen(c);
    final l = _Local(pen, pl);
    switch (id) {
      case 'desk':
        s.up('desk') ? _desk(l) : _boxDesk(l);
      case 'guitar':
        _guitar(l);
      case 'shelf':
        s.up('shelf') ? _shelf(l) : _crates(l);
      case 'coffee':
        s.up('coffee') ? _counter(l) : _kitchenette(l);
      case 'bed':
        s.up('bed') ? _bed(l) : _mattress(l);
      case 'radio':
        _radio(l);
      case 'lamp':
        _lamp(l);
      case 'plant':
        _plant(l);
      case 'catbed':
        _catbed(l);
      case 'basket':
        _basket(l);
      case 'rug':
        _rug(l);
    }
  }

  /// 의자 (책상 앞). 앉았을 때 사람 뒤에 그리도록 따로 부른다.
  void paintChair(Canvas c) {
    final pl = plan.placements['desk'];
    if (pl == null) return;
    final l = _Local(IsoPen(c), pl);
    if (!s.up('desk')) {
      // 낡은 방석
      l.box(.7, 1.1, 1.3, 1.6, 0, 4, const Color(0xff8a6a7a));
      return;
    }
    const seat = Color(0xff3d4a6e);
    l.box(.72, 1.18, 1.28, 1.24, 0, 14, const Color(0xff2a2f3f), outline: false);
    l.box(.62, 1.05, 1.38, 1.6, 14, 18, seat);
    l.box(.62, 1.52, 1.38, 1.66, 18, 40, seat);
  }

  // ───────── 가구들 ─────────

  void _desk(_Local l) {
    const wood = Color(0xffb98a5a);
    const dark = Color(0xff8a6440);
    // 다리
    for (final (x, y) in const [(.08, .1), (1.86, .1), (1.86, .86)]) {
      l.box(x, y, x + .07, y + .07, 0, 26, dark, outline: false);
    }
    // 서랍장
    l.box(.06, .12, .7, .94, 0, 26, wood);
    for (var k = 0; k < 3; k++) {
      l.face(.12, .64, .94, 3 + k * 8, 9 + k * 8, const Color(0xffa47648));
      l.pen.dot(l.at(.38, .94, 7 + k * 8), const Color(0xfff2c879), 2, 1);
    }
    // 상판
    l.box(0, .06, 2, 1, 26, 30, wood, top: const Color(0xffcf9e6a));
    // 모니터 받침과 화면
    l.box(.92, .3, 1.08, .42, 30, 36, const Color(0xff33384a), outline: false);
    l.box(.5, .22, 1.5, .3, 34, 56, const Color(0xff20242f));
    final scr = s.monitorOn ? const Color(0xff2a3a66) : const Color(0xff141a28);
    l.face(.56, 1.44, .3, 37, 54, scr);
    if (s.monitorOn) {
      final rnd = Random(3);
      for (var i = 0; i < 6; i++) {
        final z = 51.0 - ((i * 3 + s.typing * 9) % 15);
        final x0 = .62 + rnd.nextInt(3) * .05;
        l.face(
          x0,
          x0 + .2 + rnd.nextDouble() * .4,
          .305,
          z,
          z + 1,
          const [Color(0xff7fd1b9), Color(0xfff2c879), Color(0xff9aa8ff), Color(0xffe58a9a)][i % 4],
        );
      }
    } else if ((s.t * 1.5).floor().isEven) {
      l.face(.62, .7, .305, 50, 52, const Color(0xff4f8c7a));
    }
    // 키보드와 마우스
    l.box(.62, .55, 1.38, .72, 30, 31.5, const Color(0xffdcd6e4), outline: false);
    l.box(1.5, .58, 1.6, .7, 30, 32, const Color(0xffdcd6e4), outline: false);
    // 머그컵
    l.box(.18, .3, .3, .42, 30, 36, const Color(0xfff2ece0));
    // 책상 스탠드
    l.box(1.72, .2, 1.86, .34, 30, 32, const Color(0xff3a3a44), outline: false);
    l.box(1.77, .25, 1.81, .29, 32, 44, const Color(0xff3a3a44), outline: false);
    l.box(1.68, .2, 1.9, .36, 42, 48, const Color(0xfff2c879));
    // 작은 화분
    l.box(1.4, .2, 1.55, .32, 30, 35, const Color(0xffc7d6c2), outline: false);
    l.pen.dot(l.at(1.47, .26, 40), const Color(0xff6fbf73), 4, 4);
  }

  // ───────── 가난한 시작의 낡은 가구 ─────────

  void _boxDesk(_Local l) {
    // 이삿짐 상자를 책상 삼아, 그 위에 낡은 노트북
    const card = Color(0xffc49a62);
    l.box(.3, .2, 1.7, .95, 0, 22, card);
    l.pen.line(l.at(.3, .95, 11), l.at(1.7, .95, 11), const Color(0xffa47c48));
    l.box(.7, .2, 1.3, .95, 21, 22.5, const Color(0xffd8b47a), outline: false);
    // 노트북: 받침과 화면
    l.box(.72, .45, 1.28, .8, 22, 24, const Color(0xff6a6e7a));
    l.box(.72, .4, 1.28, .46, 24, 40, const Color(0xff4a4e5a));
    l.face(.76, 1.24, .46, 26, 38, s.monitorOn ? const Color(0xff2a3a66) : const Color(0xff141a28));
    if (s.monitorOn) {
      for (var i = 0; i < 4; i++) {
        final z = 35.0 - ((i * 3 + s.typing * 7) % 9);
        l.face(.8, .9 + (i % 3) * .08, .465, z, z + 1, const Color(0xff7fd1b9));
      }
    }
    // 스티커 한 장
    l.pen.dot(l.at(1.4, .95, 15), const Color(0xffe58a9a), 3, 3);
  }

  void _mattress(_Local l) {
    l.box(.1, .2, 1.9, 2.9, 0, 6, const Color(0xffd8d2dc));
    l.box(.25, .3, 1.0, .75, 6, 9, const Color(0xfff2eef6));
    final blanket = const Color(0xff7a8a9a);
    l.box(.15, s.sleeping ? .9 : 1.3, 1.85, 2.85, 6, s.sleeping ? 12 : 8, blanket, top: const Color(0xff8a9aaa));
    if (s.sleeping) l.box(.6, 1.1, 1.4, 2.3, 12, 16, blanket, top: const Color(0xff8a9aaa), outline: false);
  }

  void _crates(_Local l) {
    const wood = Color(0xffb08a5a);
    for (final (x0, z0) in [(.1, 0.0), (1.0, 0.0), (.55, 22.0)]) {
      l.box(x0, .1, x0 + .85, .8, z0, z0 + 22, wood);
      l.face(x0 + .08, x0 + .77, .8, z0 + 4, z0 + 18, const Color(0xff7a5a3a));
      l.pen.line(l.at(x0, .8, z0 + 11), l.at(x0 + .85, .8, z0 + 11), const Color(0xffc8a26e));
    }
    // 책 몇 권
    l.box(.2, .25, .3, .7, 0, 14, const Color(0xff9aa8ff), outline: false);
    l.box(.32, .25, .4, .7, 0, 12, const Color(0xffe58a9a), outline: false);
    l.box(1.1, .25, 1.18, .7, 0, 13, const Color(0xfff2c879), outline: false);
  }

  void _kitchenette(_Local l) {
    // 작은 냉장고와 개수대, 전기 레인지 하나
    l.box(.1, .1, .8, .85, 0, 44, const Color(0xffe8e4dc));
    l.face(.16, .74, .85, 26, 42, const Color(0xfff2efe8));
    l.pen.dot(l.at(.7, .85, 34), const Color(0xff8a8f9a), 1, 6);
    l.box(.9, .1, 1.9, .9, 0, 34, const Color(0xff8a8a92));
    l.box(.9, .06, 1.9, .94, 34, 37, const Color(0xffb8b8c0));
    l.box(1.05, .25, 1.45, .7, 37, 38, const Color(0xff3a3a44), outline: false);
    l.box(1.6, .2, 1.85, .45, 37, 50, const Color(0xff8a8f9a), outline: false);
    // 냄비
    l.box(1.1, .3, 1.4, .62, 38, 46, const Color(0xffb8b8c0));
  }

  void _guitar(_Local l) {
    // 스탠드 다리
    final base = l.at(.5, .55);
    l.pen.line(base + const Offset(-6, 0), base + const Offset(0, -16), const Color(0xff2a2a30));
    l.pen.line(base + const Offset(6, 0), base + const Offset(0, -16), const Color(0xff2a2a30));
    if (s.guitarOut) return;
    // 기타 (앞에서 본 모양으로 세워 둔다)
    final c0 = base + const Offset(0, -14);
    final body = Color(s.guitarBody);
    final edge = _shade(body, .55);
    void row(double y, double w, Color col) => l.pen.dot(Offset(c0.dx - w / 2, c0.dy + y), col, w, 1);
    const shape = [
      (-24, 8),
      (-23, 10),
      (-22, 11),
      (-21, 11),
      (-20, 10),
      (-19, 9),
      (-18, 9),
      (-17, 10),
      (-16, 12),
      (-15, 13),
      (-14, 14),
      (-13, 14),
      (-12, 14),
      (-11, 14),
      (-10, 14),
      (-9, 13),
      (-8, 12),
      (-7, 10),
    ];
    for (final (y, w) in shape) {
      row(y.toDouble(), w + 2.0, edge);
      row(y.toDouble(), w.toDouble(), body);
    }
    l.pen.dot(Offset(c0.dx - 2, c0.dy - 17), const Color(0xff3a2416), 4, 4);
    l.pen.dot(Offset(c0.dx - 1, c0.dy - 54), const Color(0xff5a3a22), 3, 32);
    l.pen.dot(Offset(c0.dx - 2, c0.dy - 58), const Color(0xff2a1a12), 5, 5);
    l.pen.dot(Offset(c0.dx - 3, c0.dy - 11), const Color(0xff2a1a12), 6, 1);
  }

  void _shelf(_Local l) {
    const wood = Color(0xff8a6a4a);
    const inner = Color(0xff5d4532);
    l.box(0, 0, 2, .16, 0, 84, inner, outline: false);
    l.box(0, 0, .1, .8, 0, 84, wood);
    l.box(1.9, 0, 2, .8, 0, 84, wood);
    final books = [
      const Color(0xffe58a9a),
      const Color(0xff7fd1b9),
      const Color(0xfff2c879),
      const Color(0xff9aa8ff),
      const Color(0xffcfd6e4),
      const Color(0xff6b5b95),
      const Color(0xffe07a6a),
    ];
    for (var k = 0; k < 4; k++) {
      final z = k * 21.0;
      l.box(.1, 0, 1.9, .8, z, z + 3, wood, top: const Color(0xffa68262));
      if (k == 3) continue;
      var x = .16;
      var i = k * 3;
      while (x < 1.8) {
        final bw = .08 + (i % 3) * .03;
        final bh = 12.0 + (i * 5 % 6);
        if ((i + k) % 7 == 5) {
          // 작은 소품
          l.box(x, .3, x + .14, .44, z + 3, z + 9, const Color(0xff6fbf73));
          x += .2;
        } else {
          l.box(x, .18, x + bw, .66, z + 3, z + 3 + bh, books[i % books.length], outline: false);
          x += bw + .01;
        }
        i++;
      }
    }
    l.box(0, 0, 2, .8, 84, 87, wood, top: const Color(0xffa68262));
  }

  void _counter(_Local l) {
    const body = Color(0xff8fb0a6);
    l.box(0, .04, 2, .9, 0, 38, body);
    for (var k = 0; k < 3; k++) {
      final x0 = .06 + k * .64;
      l.face(x0, x0 + .58, .9, 4, 34, const Color(0xff9fc0b6));
      l.pen.dot(l.at(x0 + .5, .9, 26), const Color(0xffe8dcc4), 1, 3);
    }
    l.box(0, 0, 2, .96, 38, 42, const Color(0xffe6e0d4), top: const Color(0xfff0ebe2));
    // 커피 머신
    l.box(.2, .1, .62, .5, 42, 70, const Color(0xff2a2f3a));
    l.face(.28, .54, .5, 50, 62, const Color(0xff1a1d24));
    l.box(.32, .5, .5, .6, 42, 47, const Color(0xff8a8f9a), outline: false);
    l.pen.dot(l.at(.45, .5, 66), const Color(0xff7fd1b9), 2, 1);
    // 주전자
    l.box(1.2, .25, 1.48, .55, 42, 56, const Color(0xffd5705a));
    l.box(1.28, .33, 1.4, .47, 56, 60, const Color(0xffb85a46), outline: false);
    // 병들
    l.box(1.62, .2, 1.74, .34, 42, 56, const Color(0xffe8dcc4));
    l.box(1.8, .2, 1.9, .32, 42, 52, const Color(0xff7fb5a5));
  }

  void _bed(_Local l) {
    const wood = Color(0xff8a5a3c);
    l.box(0, 0, 2, .14, 0, 40, wood);
    l.box(0, .14, 2, 3, 0, 10, wood);
    l.box(.05, .16, 1.95, 2.95, 10, 18, const Color(0xffe8e4ee));
    // 베개
    l.box(.2, .25, .95, .75, 18, 23, const Color(0xfff6f3f9));
    l.box(1.05, .25, 1.8, .75, 18, 23, const Color(0xfff6f3f9));
    // 이불
    final blanket = const Color(0xff2f7f7a);
    if (s.sleeping) {
      l.box(.05, .9, 1.95, 2.97, 18, 24, blanket, top: const Color(0xff3c938d));
      l.box(.55, 1.1, 1.45, 2.4, 24, 30, blanket, top: const Color(0xff3c938d), outline: false);
    } else {
      l.box(.05, 1.2, 1.95, 2.97, 18, 21, blanket, top: const Color(0xff3c938d));
      l.box(.05, 1.0, 1.95, 1.25, 18, 22, const Color(0xff4aa39c), outline: false);
    }
    // 이불 무늬
    for (var y = 1.5; y < 2.9; y += .4) {
      l.pen.line(l.at(.1, y, s.sleeping ? 24 : 21), l.at(1.9, y, s.sleeping ? 24 : 21), const Color(0xff267068));
    }
  }

  void _radio(_Local l) {
    const wood = Color(0xffb98a5a);
    l.box(.45, .45, .55, .55, 0, 26, const Color(0xff8a6440), outline: false);
    l.box(.15, .15, .85, .85, 4, 6, const Color(0xff8a6440), outline: false);
    l.box(.1, .1, .9, .9, 26, 30, wood, top: const Color(0xffcf9e6a));
    l.box(.22, .3, .78, .62, 30, 42, const Color(0xff2f2a30));
    l.face(.3, .52, .62, 33, 39, s.musicOn ? const Color(0xffd9a443) : const Color(0xff5a4a2a));
    for (var k = 0; k < 3; k++) {
      l.pen.dot(l.at(.6 + k * .05, .62, 36), const Color(0xff8a8f9a));
    }
    l.box(.68, .45, .72, .49, 42, 50, const Color(0xff8a8f9a), outline: false);
  }

  void _lamp(_Local l) {
    l.box(.3, .3, .7, .7, 0, 3, const Color(0xff2a2a30));
    l.box(.47, .47, .53, .53, 3, 58, const Color(0xff3a3a44), outline: false);
    final shade = s.lampOn ? const Color(0xfffff3d0) : const Color(0xffcfc7b0);
    l.box(.25, .25, .75, .75, 56, 72, shade, top: s.lampOn ? const Color(0xffffffff) : null);
  }

  void _plant(_Local l) {
    l.box(.25, .25, .75, .75, 0, 16, const Color(0xffc0644a));
    l.box(.22, .22, .78, .78, 14, 18, const Color(0xffd0745a), outline: false);
    final top = l.at(.5, .5, 18);
    const leaves = [
      (-10, -26, 9),
      (6, -30, 10),
      (-3, -40, 9),
      (10, -18, 8),
      (-14, -14, 8),
      (2, -20, 9),
      (-8, -34, 7),
      (12, -38, 7),
    ];
    for (final (dx, dy, r) in leaves) {
      final at = top + Offset(dx.toDouble(), dy.toDouble());
      l.pen.dot(Offset(at.dx - r / 2, at.dy - r / 2 + 1), const Color(0xff2f5a46), r.toDouble(), r.toDouble());
      l.pen.dot(Offset(at.dx - r / 2, at.dy - r / 2), const Color(0xff4f8f68), r - 1.0, r - 1.0);
      l.pen.dot(Offset(at.dx - r / 2 + 1, at.dy - r / 2 + 1), const Color(0xff6fb27f), 2, 2);
    }
    l.pen.line(top, top + const Offset(-4, -22), const Color(0xff3a6a4a));
    l.pen.line(top, top + const Offset(5, -26), const Color(0xff3a6a4a));
  }

  void _catbed(_Local l) {
    l.box(.1, .1, .9, .9, 0, 5, const Color(0xff8a5260));
    l.box(.2, .2, .8, .8, 5, 6, const Color(0xffe6d8bd), outline: false);
    if (s.treats) {
      l.box(.72, .72, .95, .95, 0, 3, const Color(0xff9aa8ff), outline: false);
      l.pen.dot(l.at(.83, .83, 4), const Color(0xffc07a4a), 3, 1);
    }
  }

  void _basket(_Local l) {
    l.box(.15, .15, .85, .85, 0, 18, const Color(0xffc9a46a));
    for (var z = 3.0; z < 18; z += 5) {
      l.pen.line(l.at(.15, .85, z), l.at(.85, .85, z), const Color(0xffa6824e));
    }
    l.pen.dot(l.at(.4, .5, 22), const Color(0xff7fb5c8), 8, 4);
    l.pen.dot(l.at(.6, .45, 22), const Color(0xffe58a9a), 6, 4);
    l.pen.dot(l.at(.5, .6, 21), const Color(0xfff6eedd), 7, 3);
  }

  void _rug(_Local l) {
    final p0 = l.at(.15, .15), p1 = l.at(2.85, .15), p2 = l.at(2.85, 1.85), p3 = l.at(.15, 1.85);
    l.pen.poly([p0, p1, p2, p3], pal.rugEdge);
    l.pen.poly([l.at(.3, .3), l.at(2.7, .3), l.at(2.7, 1.7), l.at(.3, 1.7)], pal.rug);
    for (var x = .6; x < 2.6; x += .45) {
      for (final y in [.45, 1.55]) {
        l.pen.dot(l.at(x, y), _shade(pal.rug, 1.25), 2, 1);
      }
    }
    l.pen.poly([l.at(1.5, .65), l.at(1.95, 1.0), l.at(1.5, 1.35), l.at(1.05, 1.0)], _shade(pal.rug, 1.18));
  }
}

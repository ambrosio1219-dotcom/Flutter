import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../model/progress.dart';
import 'assets.dart';
import 'town.dart';
import 'weather.dart';
import 'hero_painter.dart';
import 'iso_painter.dart' show IsoPen;
import 'guitar.dart';
import '../ui/guitar_icon.dart';

/// 비 오는 동네를 그린다. 방과 같은 비스듬한 픽셀 그림체.
class TownPainter extends CustomPainter {
  TownPainter({
    required this.art,
    required this.walk,
    required this.minute,
    required this.openNow,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final GameArt art;
  final TownWalk walk;
  final double Function() minute;

  /// 건물 id → 지금 들어갈 수 있는지 (간판 불).
  final bool Function(String id) openNow;

  static Paint _p(Color c) => Paint()
    ..color = c
    ..isAntiAlias = false;

  void _poly(Canvas c, List<Offset> pts, Color col) {
    final path = Path()..moveTo(pts[0].dx.roundToDouble(), pts[0].dy.roundToDouble());
    for (final q in pts.skip(1)) {
      path.lineTo(q.dx.roundToDouble(), q.dy.roundToDouble());
    }
    c.drawPath(path..close(), _p(col));
  }

  void _line(Canvas c, Offset a, Offset b, Color col) => c.drawLine(
    Offset(a.dx.roundToDouble() + .5, a.dy.roundToDouble() + .5),
    Offset(b.dx.roundToDouble() + .5, b.dy.roundToDouble() + .5),
    _p(col)..strokeWidth = 1,
  );

  static Color _shade(Color c, double k) => Color.fromARGB(
    255,
    (c.r * 255 * k).clamp(0, 255).round(),
    (c.g * 255 * k).clamp(0, 255).round(),
    (c.b * 255 * k).clamp(0, 255).round(),
  );

  void _box(Canvas c, double x0, double y0, double x1, double y1, double z0, double z1, Color col, {Color? top}) {
    final p = Town.p;
    _poly(c, [p(x0, y1, z0), p(x1, y1, z0), p(x1, y1, z1), p(x0, y1, z1)], col);
    _poly(c, [p(x1, y0, z0), p(x1, y1, z0), p(x1, y1, z1), p(x1, y0, z1)], _shade(col, .78));
    _poly(c, [p(x0, y0, z1), p(x1, y0, z1), p(x1, y1, z1), p(x0, y1, z1)], top ?? _shade(col, 1.12));
    final o = const Color(0x8c2a2233);
    _line(c, p(x0, y0, z1), p(x1, y0, z1), o);
    _line(c, p(x0, y0, z1), p(x0, y1, z1), o);
    _line(c, p(x0, y1, z1), p(x0, y1, z0), o);
    _line(c, p(x1, y0, z1), p(x1, y0, z0), o);
    _line(c, p(x0, y1, z0), p(x1, y1, z0), o);
    _line(c, p(x1, y1, z0), p(x1, y0, z0), o);
  }

  /// 지금 화면에서 픽셀 하나가 동네 좌표로 얼마인지.
  double _onePx = .5;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / TownWalk.screenW;
    _onePx = 1 / (s * TownWalk.zoom);
    final v = walk.visible;
    canvas.save();
    canvas.scale(s);
    canvas.drawRect(const Rect.fromLTWH(0, 0, TownWalk.screenW, TownWalk.screenH), _p(const Color(0xff1c1826)));
    canvas.scale(TownWalk.zoom);
    canvas.translate(-v.left, -v.top);
    final m = minute();
    final light = DayClock.daylight(m.round());
    final dark = 1 - light;
    final indoor = district.indoor;
    if (indoor) {
      _room(canvas);
    } else {
      _ground(canvas, dark);
    }
    final draws = <(double, void Function())>[];
    // 사람이 건물 뒤에 가려지면 그 건물을 반쯤 비치게 그린다.
    final pd = _depthOf(walk.player);
    final spots = {for (final sp in townSpots()) sp.id: sp};
    for (final b in buildings) {
      final hides = b.depth > pd && (spots[b.id]?.shape.contains(walk.player + const Offset(0, -8)) ?? false);
      draws.add((
        b.depth,
        () {
          if (hides) {
            canvas.saveLayer(null, Paint()..color = const Color(0x70000000));
            _building(canvas, b, dark);
            canvas.restore();
          } else {
            _building(canvas, b, dark);
          }
        },
      ));
    }
    for (final (x, y) in trees) {
      draws.add((x + y + 1.0, () => _tree(canvas, x, y)));
    }
    for (final (x, y) in lamps) {
      draws.add((x + y + 1.0, () => _lamp(canvas, x, y, dark)));
    }
    final bench = district.bench;
    if (bench != null) draws.add((bench.$1 + bench.$2 + 1.0, () => _bench(canvas, bench)));
    final bus = district.bus;
    if (bus != null) draws.add((bus.$1 + bus.$2 + 1.0, () => _busStop(canvas, bus)));
    for (final (_, _, at, _) in district.spots) {
      draws.add((at.$1 + at.$2 + .6, () => _streetSpot(canvas, at)));
    }
    for (final pb in walk.passers) {
      final pos = pb.pos;
      final a = (pos.dx - Town.ox) / Town.hw, b = (pos.dy - Town.oy) / Town.hh;
      draws.add(((a + b) / 2 + (b - a) / 2, () => _passer(canvas, pb)));
    }
    final pa = (walk.player.dx - Town.ox) / Town.hw, pb = (walk.player.dy - Town.oy) / Town.hh;
    draws.add(((pa + pb) / 2 + (pb - pa) / 2, () => _player(canvas)));
    draws.sort((x, y) => x.$1.compareTo(y.$1));
    for (final d in draws) {
      d.$2();
    }
    // 밤이 되면 어둡게, 그 위에 가로등·창문 빛
    if (indoor) {
      // 실내: 따뜻한 천장 불빛
      canvas.drawRect(v.inflate(40), Paint()..color = const Color(0xff141836).withValues(alpha: .12 * dark + .04));
      _glow(
        canvas,
        Town.p(Town.cols / 2, Town.rows / 2, 60),
        Town.cols * 18.0,
        const Color(0xffffd9a0),
        .18 + .12 * dark,
      );
      canvas.restore();
      return;
    }
    canvas.drawRect(v.inflate(40), Paint()..color = const Color(0xff141836).withValues(alpha: .5 * dark + .08));
    for (final (x, y) in lamps) {
      _glow(canvas, Town.p(x + .5, y + .5, 52), 46, const Color(0xffffc46b), .45 * dark + .03);
    }
    for (final b in buildings) {
      if (b.place != null && openNow(b.id)) {
        final (dx, dy) = b.door;
        _glow(canvas, Town.center(dx, dy) + const Offset(0, -22), 34, const Color(0xfffff0b0), .35 * dark + .05);
      }
    }
    _rain(canvas, v);
    canvas.restore();
  }

  static double _depthOf(Offset at) {
    final a = (at.dx - Town.ox) / Town.hw, b = (at.dy - Town.oy) / Town.hh;
    return (a + b) / 2 + (b - a) / 2;
  }

  void _glow(Canvas c, Offset at, double r, Color col, double k) {
    if (k <= .01) return;
    c.drawCircle(
      at,
      r,
      Paint()
        ..shader = ui.Gradient.radial(at, r, [col.withValues(alpha: k), col.withValues(alpha: 0)])
        ..blendMode = BlendMode.plus,
    );
  }

  static ui.Picture? _groundPic;
  static String _groundKey = '';

  /// 땅과 차선은 구역마다 한 번만 그려 두고 다시 쓴다. 물웅덩이만 매 화면 반짝인다.
  void _ground(Canvas c, double dark) {
    final key = '${district.id}:${Town.cols}x${Town.rows}';
    var pic = _groundPic;
    if (pic == null || _groundKey != key) {
      final rec = ui.PictureRecorder();
      _groundStatic(Canvas(rec));
      _groundPic?.dispose();
      pic = _groundPic = rec.endRecording();
      _groundKey = key;
    }
    c.drawPicture(pic);
    _puddles(c);
  }

  void _groundStatic(Canvas c) {
    // 동네 받침
    final p = Town.p;
    final cw = Town.cols * 1.0, rw = Town.rows * 1.0;
    _poly(c, [p(0, rw), p(cw, rw), p(cw, rw, -12), p(0, rw, -12)], const Color(0xff2e2538));
    _poly(c, [p(cw, 0), p(cw, rw), p(cw, rw, -12), p(cw, 0, -12)], const Color(0xff241d2c));
    for (var y = 0; y < Town.rows; y++) {
      for (var x = 0; x < Town.cols; x++) {
        final g = Town.ground(x, y);
        final col = switch (g) {
          'road' => (x + y).isEven ? const Color(0xff4a4a56) : const Color(0xff474753),
          'grass' => (x * 3 + y).isEven ? const Color(0xff4f7a52) : const Color(0xff4a744d),
          'plaza' => (x + y).isEven ? const Color(0xffa08a78) : const Color(0xff988270),
          _ => (x + y).isEven ? const Color(0xff8a8490) : const Color(0xff84808c),
        };
        _poly(c, [p(x * 1.0, y * 1.0), p(x + 1.0, y * 1.0), p(x + 1.0, y + 1.0), p(x * 1.0, y + 1.0)], col);
        if (g == 'walk') {
          _line(c, p(x * 1.0, y * 1.0), p(x + 1.0, y * 1.0), const Color(0xff76717e));
          _line(c, p(x * 1.0, y * 1.0), p(x * 1.0, y + 1.0), const Color(0xff76717e));
        }
      }
    }
    // 차선 (점선): 차도가 두 칸 붙은 곳의 가운데
    for (var y = 0; y < Town.rows; y++) {
      for (var x = 0; x < Town.cols; x++) {
        if (Town.ground(x, y) != 'road') continue;
        final xr = x + 1 < Town.cols && Town.ground(x + 1, y) == 'road';
        final yr = y + 1 < Town.rows && Town.ground(x, y + 1) == 'road';
        final xRoadAll = Town.ground(x, max(0, y - 1)) == 'road' && Town.ground(x, min(Town.rows - 1, y + 1)) == 'road';
        final yRoadAll = Town.ground(max(0, x - 1), y) == 'road' && Town.ground(min(Town.cols - 1, x + 1), y) == 'road';
        if (xr && xRoadAll && !yRoadAll) {
          _line(c, p(x + 1.0, y + .2), p(x + 1.0, y + .5), const Color(0xffd8cfa0));
        }
        if (yr && yRoadAll && !xRoadAll) {
          _line(c, p(x + .2, y + 1.0), p(x + .5, y + 1.0), const Color(0xffd8cfa0));
        }
      }
    }
  }

  void _puddles(Canvas c) {
    final p = Town.p;
    // 물웅덩이 (하늘이 비친다)
    final pr = Random(district.id.hashCode);
    final puddles = <(double, double)>[];
    for (var i = 0; i < 40 && puddles.length < (Town.cols * Town.rows) ~/ 40; i++) {
      final x = pr.nextInt(Town.cols), y = pr.nextInt(Town.rows);
      if (Town.ground(x, y) == 'road' || Town.ground(x, y) == 'walk') puddles.add((x + .2, y + .3));
    }
    for (final (x, y) in puddles) {
      final shimmer = (sin(walk.t * 2 + x) + 1) * .5;
      _poly(c, [
        p(x, y),
        p(x + .5, y),
        p(x + .5, y + .3),
        p(x, y + .3),
      ], Color.lerp(const Color(0xff5a6480), const Color(0xff6a7898), shimmer)!);
    }
  }

  void _building(Canvas c, Building b, double dark) {
    if (b.kind != 'building') {
      _prop(c, b);
      return;
    }
    final x0 = b.gx.toDouble(), y0 = b.gy.toDouble(), x1 = x0 + b.w, y1 = y0 + b.d;
    _box(c, x0, y0, x1, y1, 0, b.h, b.wall, top: b.roof);
    final p = Town.p;
    // 창문 (두 앞면에 줄지어)
    final rnd = Random(b.id.hashCode);
    for (var z = 24.0; z < b.h - 14; z += 22) {
      for (var gx = x0 + .25; gx < x1 - .2; gx += .55) {
        final lit = dark > .3 && rnd.nextDouble() < .55;
        final col = lit ? const Color(0xfff2d58a) : const Color(0xff3a4560);
        _poly(c, [p(gx, y1, z), p(gx + .3, y1, z), p(gx + .3, y1, z + 12), p(gx, y1, z + 12)], col);
      }
      for (var gy = y0 + .25; gy < y1 - .2; gy += .55) {
        final lit = dark > .3 && rnd.nextDouble() < .45;
        final col = lit ? const Color(0xffd8bb72) : const Color(0xff2f3850);
        _poly(c, [p(x1, gy, z), p(x1, gy + .3, z), p(x1, gy + .3, z + 12), p(x1, gy, z + 12)], col);
      }
    }
    // 문과 간판
    final (dx, dy) = b.door;
    final open = b.place == null || openNow(b.id);
    if (b.front == 'y') {
      final cx = dx + .5;
      _poly(c, [p(cx - .3, y1, 0), p(cx + .3, y1, 0), p(cx + .3, y1, 22), p(cx - .3, y1, 22)], const Color(0xff3a2e28));
      _poly(c, [
        p(cx - .25, y1, 0),
        p(cx + .25, y1, 0),
        p(cx + .25, y1, 19),
        p(cx - .25, y1, 19),
      ], open ? const Color(0xff8a6a4a) : const Color(0xff5a4a3a));
      _sign(c, p(cx, y1, 30), b, open);
    } else {
      final cy = dy + .5;
      _poly(c, [p(x1, cy - .3, 0), p(x1, cy + .3, 0), p(x1, cy + .3, 22), p(x1, cy - .3, 22)], const Color(0xff3a2e28));
      _poly(c, [
        p(x1, cy - .25, 0),
        p(x1, cy + .25, 0),
        p(x1, cy + .25, 19),
        p(x1, cy - .25, 19),
      ], open ? const Color(0xff8a6a4a) : const Color(0xff5a4a3a));
      _sign(c, p(x1, cy, 34), b, open);
    }
    // 차양 (카페·편의점)
    if (b.id == 'cafe' || b.id == 'store') {
      final col = b.id == 'cafe' ? const Color(0xffc98a5a) : const Color(0xff4a7aa8);
      _poly(c, [p(x1, y0 + .1, 20), p(x1, y1 - .1, 20), p(x1 + .3, y1 - .1, 15), p(x1 + .3, y0 + .1, 15)], col);
    }
  }

  void _sign(Canvas c, Offset at, Building b, bool open) {
    final pb = ui.ParagraphBuilder(ui.ParagraphStyle(fontFamily: 'Galmuri', fontSize: 8, textAlign: TextAlign.center))
      ..pushStyle(ui.TextStyle(color: open ? const Color(0xff2a2233) : const Color(0xff6a6070)))
      ..addText(b.name);
    final para = pb.build()..layout(const ui.ParagraphConstraints(width: 80));
    final w = para.longestLine + 6;
    final r = Rect.fromCenter(center: at, width: w, height: 12);
    c.drawRect(r.inflate(1), _p(const Color(0xff2a2233)));
    c.drawRect(r, _p(open ? const Color(0xfff6eedd) : const Color(0xffa8a0a8)));
    c.drawParagraph(para, Offset(at.dx - 40, r.top + 1));
  }

  void _tree(Canvas c, int x, int y) {
    final base = Town.center(x, y);
    c.drawRect(Rect.fromLTWH(base.dx - 2, base.dy - 18, 4, 18), _p(const Color(0xff5a3a2a)));
    for (final (dx, dy, r) in const [(-10, -30, 14), (6, -34, 14), (-2, -44, 13), (0, -26, 16)]) {
      final at = base + Offset(dx.toDouble(), dy.toDouble());
      c.drawRect(
        Rect.fromCenter(center: at + const Offset(0, 1), width: r + 2.0, height: r + 0.0),
        _p(const Color(0xff2a4a36)),
      );
      c.drawRect(Rect.fromCenter(center: at, width: r.toDouble(), height: r - 2.0), _p(const Color(0xff3f7050)));
      c.drawRect(Rect.fromLTWH(at.dx - r / 4, at.dy - r / 4, 3, 3), _p(const Color(0xff5f9a68)));
    }
  }

  void _lamp(Canvas c, int x, int y, double dark) {
    final base = Town.center(x, y) + const Offset(10, -2);
    c.drawRect(Rect.fromLTWH(base.dx - 1, base.dy - 50, 2, 50), _p(const Color(0xff2a2a34)));
    c.drawRect(
      Rect.fromLTWH(base.dx - 5, base.dy - 54, 10, 4),
      _p(dark > .2 ? const Color(0xfffff0b0) : const Color(0xffcfc7b0)),
    );
  }

  /// 건물 안: 바닥과 두 벽, 나가는 문.
  void _room(Canvas c) {
    final p = Town.p;
    final cw = Town.cols * 1.0, rw = Town.rows * 1.0;
    final fl = district.floor, wl = district.wallColor;
    const wallH = 64.0;
    // 받침
    _poly(c, [p(0, rw), p(cw, rw), p(cw, rw, -10), p(0, rw, -10)], const Color(0xff2e2538));
    _poly(c, [p(cw, 0), p(cw, rw), p(cw, rw, -10), p(cw, 0, -10)], const Color(0xff241d2c));
    // 바닥 (널빤지)
    for (var y = 0; y < Town.rows; y++) {
      for (var x = 0; x < Town.cols; x++) {
        final col = (x + y).isEven ? fl : Color.lerp(fl, const Color(0xff000000), .06)!;
        _poly(c, [p(x * 1.0, y * 1.0), p(x + 1.0, y * 1.0), p(x + 1.0, y + 1.0), p(x * 1.0, y + 1.0)], col);
      }
    }
    // 오른쪽 벽 (gy = 0), 왼쪽 벽 (gx = 0)
    _poly(c, [p(0, 0), p(cw, 0), p(cw, 0, wallH), p(0, 0, wallH)], Color.lerp(wl, const Color(0xffffffff), .06)!);
    _poly(c, [p(0, 0), p(0, rw), p(0, rw, wallH), p(0, 0, wallH)], wl);
    // 걸레받이
    _poly(c, [p(0, 0), p(cw, 0), p(cw, 0, 5), p(0, 0, 5)], Color.lerp(wl, const Color(0xff000000), .3)!);
    _poly(c, [p(0, 0), p(0, rw), p(0, rw, 5), p(0, 0, 5)], Color.lerp(wl, const Color(0xff000000), .35)!);
    // 창문 (오른쪽 벽 위쪽에 띄엄띄엄)
    for (var x = 1.5; x < cw - .5; x += 3) {
      _poly(c, [p(x, 0, 30), p(x + 1.2, 0, 30), p(x + 1.2, 0, 54), p(x, 0, 54)], const Color(0xff3a4a6a));
      _poly(c, [p(x + .1, 0, 32), p(x + 1.1, 0, 32), p(x + 1.1, 0, 52), p(x + .1, 0, 52)], const Color(0xff5a7098));
    }
    // 나가는 문 (왼쪽 벽 앞쪽 끝)
    final ex = district.exit;
    if (ex != null) {
      final y0 = ex.$2 + .1, y1 = ex.$2 + .9;
      _poly(c, [p(0, y0), p(0, y1), p(0, y1, 46), p(0, y0, 46)], const Color(0xff5a3a2a));
      _poly(c, [p(0, y0 + .08), p(0, y1 - .08), p(0, y1 - .08, 42), p(0, y0 + .08, 42)], const Color(0xff7a5236));
      _poly(c, [p(0, y0 + .2), p(0, y1 - .2), p(0, y1 - .2, 38), p(0, y0 + .2, 38)], const Color(0xffb8d0e8));
      // 발판
      _poly(c, [p(0, y0), p(.6, y0), p(.6, y1), p(0, y1)], const Color(0xff4a6a5a));
    }
  }

  /// 건물 안 가구 (할 일 자리).
  void _prop(Canvas c, Building b) {
    final x = b.gx.toDouble(), y = b.gy.toDouble();
    final col = b.wall;
    final p = Town.p;
    switch (b.kind) {
      case 'shelf':
        _box(c, x + .05, y + .1, x + .95, y + .9, 0, b.h, col);
        for (var z = 8.0; z < b.h - 4; z += 10) {
          for (var k = 0; k < 4; k++) {
            final cc = const [
              Color(0xffe58a9a),
              Color(0xff7fd1b9),
              Color(0xfff2c879),
              Color(0xff9aa8ff),
            ][(k + z ~/ 10) % 4];
            final a = b.front == 'y' ? p(x + .15 + k * .2, y + .9, z) : p(x + .95, y + .15 + k * .2, z);
            c.drawRect(Rect.fromLTWH(a.dx - 1.5, a.dy - 6, 3, 6), _p(cc));
          }
        }
      case 'rack':
        // 기타 스탠드 위에 세운 기타
        _box(c, x + .25, y + .3, x + .75, y + .7, 0, 4, Color.lerp(col, const Color(0xff000000), .25)!);
        final g = guitarModels.where((m) => m.id == b.id).toList();
        final model = g.isNotEmpty ? g.first : guitarModels.first;
        final base = p(x + .5, y + .5, 4);
        c.save();
        c.translate(base.dx - 9, base.dy - 23);
        GuitarIcon(model).paint(c, const Size(18, 36));
        c.restore();
      case 'board':
        _box(c, x + .1, y + .05, x + .9, y + .2, 6, b.h, const Color(0xff2a4a3a), top: const Color(0xff1a2a22));
        final a = p(x + .2, y + .22, b.h - 10);
        c.drawRect(Rect.fromLTWH(a.dx, a.dy, 10, 1), _p(const Color(0xffe8e8e0)));
        c.drawRect(Rect.fromLTWH(a.dx + 2, a.dy + 6, 12, 1), _p(const Color(0xffe8e8e0)));
      case 'person':
        _person(c, Town.center(b.gx, b.gy), b.id.hashCode);
      case 'desk':
        _box(c, x + .1, y + .15, x + .9, y + .85, 0, b.h, col, top: const Color(0xffb89a78));
        final m = p(x + .5, y + .4, b.h);
        c.drawRect(Rect.fromLTWH(m.dx - 6, m.dy - 12, 12, 9), _p(const Color(0xff25252e)));
        c.drawRect(Rect.fromLTWH(m.dx - 5, m.dy - 11, 10, 7), _p(const Color(0xff4a6a9a)));
      case 'counter':
        _box(c, x + .05, y + .1, x + .95, y + .9, 0, b.h, col, top: const Color(0xffe8dcc4));
        final m = p(x + .5, y + .5, b.h);
        c.drawRect(Rect.fromLTWH(m.dx - 3, m.dy - 6, 6, 6), _p(const Color(0xfff6eedd)));
        c.drawRect(Rect.fromLTWH(m.dx - 2, m.dy - 5, 4, 2), _p(const Color(0xff8a5a3c)));
      default:
        _box(c, x + .15, y + .15, x + .85, y + .85, 0, b.h, col, top: Color.lerp(col, const Color(0xffffffff), .25));
        final m = p(x + .5, y + .5, b.h);
        c.drawRect(Rect.fromLTWH(m.dx - 2, m.dy - 3, 4, 3), _p(const Color(0xfff6eedd)));
    }
  }

  /// 가게 사람 (작은 픽셀 사람).
  void _person(Canvas c, Offset feet, int seed) {
    final hair = const [Color(0xff2a2230), Color(0xff6a4a3a), Color(0xffc8a060)][seed.abs() % 3];
    final shirt = const [Color(0xffe58a9a), Color(0xff7fd1b9), Color(0xff9aa8ff), Color(0xfff2c879)][seed.abs() % 4];
    c.drawRect(Rect.fromLTWH(feet.dx - 5, feet.dy - 1, 10, 2), _p(const Color(0x33201010)));
    c.drawRect(Rect.fromLTWH(feet.dx - 3, feet.dy - 8, 2, 8), _p(const Color(0xff2a2a34)));
    c.drawRect(Rect.fromLTWH(feet.dx + 1, feet.dy - 8, 2, 8), _p(const Color(0xff2a2a34)));
    c.drawRect(Rect.fromLTWH(feet.dx - 4, feet.dy - 17, 8, 10), _p(shirt));
    c.drawRect(Rect.fromLTWH(feet.dx - 3, feet.dy - 24, 6, 7), _p(const Color(0xffe8c0a0)));
    c.drawRect(Rect.fromLTWH(feet.dx - 4, feet.dy - 26, 8, 4), _p(hair));
  }

  void _busStop(Canvas c, (int, int) at) {
    final (x, y) = at;
    final base = Town.center(x, y) + const Offset(6, -2);
    c.drawRect(Rect.fromLTWH(base.dx - 1, base.dy - 34, 2, 34), _p(const Color(0xff2a2a34)));
    c.drawRect(Rect.fromLTWH(base.dx - 8, base.dy - 42, 16, 12), _p(const Color(0xff3a8a5a)));
    c.drawRect(Rect.fromLTWH(base.dx - 6, base.dy - 40, 12, 3), _p(const Color(0xfff6eedd)));
    c.drawRect(Rect.fromLTWH(base.dx - 6, base.dy - 35, 7, 2), _p(const Color(0xfff6eedd)));
    // 작은 지붕 의자
    _box(c, x + .05, y + .55, x + .45, y + .85, 0, 5, const Color(0xff6a7a8a));
  }

  /// 밖의 자리 (버스킹 거리): 작은 깔개와 앰프.
  void _streetSpot(Canvas c, (int, int) at) {
    final (x, y) = at;
    _box(c, x + .1, y + .1, x + .9, y + .9, 0, 1, const Color(0xff8a4a5a));
    _box(c, x + .55, y + .15, x + .85, y + .4, 1, 12, const Color(0xff2a2a30));
    c.drawRect(
      Rect.fromLTWH(Town.p(x + .7, y + .4, 8).dx - 2, Town.p(x + .7, y + .4, 8).dy - 2, 4, 4),
      _p(const Color(0xff5a5a64)),
    );
  }

  void _bench(Canvas c, (int, int) at) {
    final (x, y) = at;
    _box(c, x + .15, y + .3, x + .85, y + .7, 6, 9, const Color(0xff9a6a4a));
    _box(c, x + .15, y + .2, x + .85, y + .3, 9, 20, const Color(0xff9a6a4a));
  }

  void _passer(Canvas c, Passerby pb) {
    final pos = pb.pos;
    final bob = (sin(walk.t * 8 + pb.t) > 0) ? 1.0 : 0.0;
    // 몸
    c.drawRect(Rect.fromLTWH(pos.dx - 3, pos.dy - 16 + bob, 6, 12), _p(const Color(0xff3a3a4a)));
    c.drawRect(Rect.fromLTWH(pos.dx - 3, pos.dy - 4, 2, 4), _p(const Color(0xff2a2a34)));
    c.drawRect(Rect.fromLTWH(pos.dx + 1, pos.dy - 4, 2, 4), _p(const Color(0xff2a2a34)));
    if (rainNow <= 0) {
      // 비가 안 오면 우산 없이: 머리와 색 있는 윗옷
      c.drawRect(Rect.fromLTWH(pos.dx - 3, pos.dy - 16 + bob, 6, 7), _p(pb.color));
      c.drawRect(Rect.fromLTWH(pos.dx - 2.5, pos.dy - 21 + bob, 5, 5), _p(const Color(0xffe8c0a0)));
      c.drawRect(Rect.fromLTWH(pos.dx - 2.5, pos.dy - 22 + bob, 5, 2), _p(const Color(0xff2a2230)));
      return;
    }
    // 우산
    c.drawRect(Rect.fromLTWH(pos.dx - 9, pos.dy - 24 + bob, 18, 4), _p(pb.color));
    c.drawRect(Rect.fromLTWH(pos.dx - 6, pos.dy - 26 + bob, 12, 2), _p(pb.color));
    c.drawRect(Rect.fromLTWH(pos.dx, pos.dy - 20 + bob, 1, 6), _p(const Color(0xff2a2a34)));
  }

  void _player(Canvas c) {
    final hero = IsoPen.hd ? art.heroFor(0xffd08a3a) : null;
    if (hero != null) {
      final k = TownWalk.playerScale;
      final moving = walk.walking || walk.steering;
      hero.paint(
        c,
        walk.player,
        facing: walk.facing,
        act: moving ? (walk.run ? HeroAct.run : HeroAct.walk) : HeroAct.stand,
        phase: walk.walkPhase,
        t: walk.t,
        scale: k,
        onePx: _onePx / k,
      );
      if (!district.indoor && rainNow > 0) _umbrella(c, walk.player, 62 * k);
      return;
    }
    final f = walk.frame();
    final mine = art.playerFrames[f.$1];
    var src = mine ?? art.frames[f.$1];
    if (src == null) return;
    var sheet = mine != null ? art.playerSheet! : art.sheet;
    final hdSheet = mine != null ? art.playerSheetHd : art.sheetHd;
    final hd = IsoPen.hd && hdSheet != null;
    final moving = walk.walking || walk.steering;
    final feet =
        walk.player +
        Offset(
          0,
          !moving ? 0 : (IsoPen.hd ? -sin(walk.walkPhase * pi).abs() * 1.2 : (walk.walkPhase.floor().isOdd ? -1 : 0)),
        );
    // 동네에서는 건물·길·지나가는 사람과 맞게 집 안의 절반 크기로 그린다.
    final k = TownWalk.playerScale;
    c.drawRect(Rect.fromLTWH(feet.dx - 5, feet.dy - 1, 10, 2), Paint()..color = const Color(0x33201010));
    final dst = hd
        ? Rect.fromLTWH(feet.dx - src.width * k / 2, feet.dy - src.height * k, src.width * k, src.height * k)
        : Rect.fromLTWH(
            (feet.dx - src.width * k / 2).roundToDouble(),
            (feet.dy - src.height * k).roundToDouble(),
            src.width * k,
            src.height * k,
          );
    if (hd) {
      sheet = hdSheet;
      src = Rect.fromLTWH(src.left * 4, src.top * 4, src.width * 4, src.height * 4);
    }
    final paint = Paint()
      ..filterQuality = hd && IsoPen.aa ? FilterQuality.medium : FilterQuality.none
      ..isAntiAlias = hd && IsoPen.aa;
    if (f.$2) {
      c.save();
      c.translate(dst.center.dx * 2, 0);
      c.scale(-1, 1);
      c.drawImageRect(sheet, src, dst, paint);
      c.restore();
    } else {
      c.drawImageRect(sheet, src, dst, paint);
    }
    // 우산 (비 올 때만, 안에서는 접는다)
    if (district.indoor || rainNow <= 0) return;
    _umbrella(c, feet, dst.height);
  }

  /// 늘 쓰고 다니는 우산 (밖에서는 늘 비가 온다).
  void _umbrella(Canvas c, Offset feet, double height) {
    final top = feet.dy - height - 4;
    c.drawRect(Rect.fromLTWH(feet.dx - 9, top, 18, 3), _p(const Color(0xff7fb5c8)));
    c.drawRect(Rect.fromLTWH(feet.dx - 6, top - 2, 12, 2), _p(const Color(0xff7fb5c8)));
    c.drawRect(Rect.fromLTWH(feet.dx + 4, top + 3, 1, 9), _p(const Color(0xff2a2a34)));
  }

  void _rain(Canvas c, Rect v) {
    final paint = _p(const Color(0x66c8d4ff));
    final n = (90 * rainNow).round();
    for (var i = 0; i < n; i++) {
      final x = v.left + (i * 37.3) % v.width;
      final y = v.top + ((i * 91.7) + walk.t * (220 + (i % 5) * 20)) % (v.height + 20) - 10;
      c.drawRect(Rect.fromLTWH((x - (y - v.top) * .12).roundToDouble(), y.roundToDouble(), 1, 4), paint);
    }
  }

  @override
  bool shouldRepaint(covariant TownPainter oldDelegate) => true;
}

import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../model/progress.dart';
import 'assets.dart';
import 'layout.dart';
import 'decor.dart';
import 'world.dart';

/// 방 한 장면을 360 x 720 가상 픽셀에 그린다.
class ScenePainter extends CustomPainter {
  ScenePainter({required this.art, required this.world, required this.minute, required Listenable repaint})
      : super(repaint: repaint);

  final GameArt art;
  final World world;
  final double Function() minute;

  static final _px = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / RoomLayout.width;
    canvas.save();
    canvas.scale(s);
    final cam = world.cam;
    final v = cam.visible;
    canvas.save();
    canvas.scale(cam.zoom);
    canvas.translate(-v.left, -v.top);
    final m = minute();
    final light = DayClock.daylight(m.round());
    _sky(canvas, m, light);
    canvas.drawImage(art.room, Offset.zero, _px);
    if (world.pose == Pose.guitar) {
      canvas.drawImage(art.guitarGone, const Offset(206, 192), _px);
    }
    _monitor(canvas, light);
    for (final e in world.decor.entries) {
      if (decorById(e.key).wall) paintDecor(canvas, e.key, e.value, world.t);
    }
    _actors(canvas);
    _tint(canvas, light);
    _glows(canvas, light);
    _particles(canvas);
    _markers(canvas);
    canvas.restore();
    _vignette(canvas, cam.closeness);
    canvas.restore();
  }

  /// 다가간 시점일 때 가장자리를 살짝 어둡게 해서 그 물건에 눈이 가게 한다.
  void _vignette(Canvas c, double amount) {
    if (amount <= .01) return;
    const r = Rect.fromLTWH(0, 0, RoomLayout.width, RoomLayout.height);
    c.drawRect(
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          r.center,
          RoomLayout.height * .62,
          [const Color(0x00000000), Color.fromRGBO(12, 8, 24, .42 * amount)],
          [.55, 1],
        ),
    );
  }

  // ───────── 창밖 ─────────

  static const _night = [Color(0xff10152b), Color(0xff26305a)];
  static const _dawn = [Color(0xff6f7fb4), Color(0xffe9a98a)];
  static const _day = [Color(0xff8a9db3), Color(0xffbfcad6)];
  static const _dusk = [Color(0xff4d4277), Color(0xffd98c78)];

  List<Color> _skyColors(double minute) {
    final h = minute / 60;
    List<Color> mix(List<Color> a, List<Color> b, double t) =>
        [Color.lerp(a[0], b[0], t)!, Color.lerp(a[1], b[1], t)!];
    if (h < 6) return _night;
    if (h < 7.5) return mix(_night, _dawn, (h - 6) / 1.5);
    if (h < 10) return mix(_dawn, _day, (h - 7.5) / 2.5);
    if (h < 17) return _day;
    if (h < 19) return mix(_day, _dusk, (h - 17) / 2);
    if (h < 21) return mix(_dusk, _night, (h - 19) / 2);
    return _night;
  }

  void _sky(Canvas c, double minute, double light) {
    final g = RoomLayout.windowGlass;
    c.save();
    c.clipRect(g);
    final cols = _skyColors(minute);
    // 띠 모양 하늘 (계단식 그라데이션)
    const bands = 12;
    for (var i = 0; i < bands; i++) {
      final t = i / (bands - 1);
      c.drawRect(Rect.fromLTWH(g.left, g.top + g.height * i / bands, g.width, g.height / bands + 1),
          Paint()..color = Color.lerp(cols[0], cols[1], t)!);
    }
    // 먼 빌딩
    final far = Color.lerp(const Color(0xff1b2140), const Color(0xff7d8ca0), light)!;
    final near = Color.lerp(const Color(0xff121629), const Color(0xff5f6d82), light)!;
    _buildings(c, g, 11, far, 34, 70, light, .5);
    _buildings(c, g, 29, near, 18, 46, light, 1);
    // 비
    final rain = Paint()..color = Color.lerp(const Color(0x88b9c8ff), const Color(0x99ffffff), light)!;
    final t = world.t;
    for (var i = 0; i < 70; i++) {
      final sx = (i * 53.7) % g.width;
      final speed = 150 + (i % 7) * 18;
      final y = ((i * 97.3) + t * speed) % (g.height + 20) - 10;
      final x = (sx - y * .18) % g.width;
      c.drawRect(Rect.fromLTWH(g.left + x, g.top + y, 1, 3 + (i % 3).toDouble()), rain);
    }
    // 유리에 맺힌 물방울
    final drop = Paint()..color = const Color(0x55ffffff);
    for (var i = 0; i < 9; i++) {
      final x = g.left + 6 + (i * 37.0) % (g.width - 12);
      final y = g.top + ((i * 29.0) + t * (2 + i % 3)) % g.height;
      c.drawRect(Rect.fromLTWH(x, y, 2, 2), drop);
      c.drawRect(Rect.fromLTWH(x, y - 3, 1, 3), Paint()..color = const Color(0x22ffffff));
    }
    _fog(c, g);
    c.restore();
  }

  /// 창문에 서린 김과 손가락 낙서. 선은 김을 닦아 낸 자리라 바깥이 비쳐 보인다.
  void _fog(Canvas c, Rect g) {
    final f = world.fog;
    if (f <= 0) return;
    c.saveLayer(g, Paint());
    // 김: 위쪽이 조금 더 짙고, 가장자리는 얼룩지게
    for (var i = 0; i < 8; i++) {
      final band = Rect.fromLTWH(g.left, g.top + g.height * i / 8, g.width, g.height / 8 + 1);
      c.drawRect(band, Paint()..color = Color.fromRGBO(214, 222, 236, (.62 - i * .03) * f));
    }
    final clear = Paint()..blendMode = BlendMode.clear;
    for (final line in world.strokes) {
      for (final pt in line) {
        // 2px 픽셀 붓: 손가락 자국이 계단처럼 고운 픽셀로 남는다.
        final x = pt.dx.floorToDouble(), y = pt.dy.floorToDouble();
        c.drawRect(Rect.fromLTWH(x - 1, y - 1, 3, 3), clear);
      }
      // 아래로 흘러내린 물방울 꼬리
      if (line.length > 6) {
        final end = line[line.length ~/ 2];
        c.drawRect(Rect.fromLTWH(end.dx.floorToDouble(), end.dy + 2, 1, 5 * f), clear);
      }
    }
    c.restore();
  }

  void _buildings(Canvas c, Rect g, int seed, Color col, double minH, double maxH, double light, double depth) {
    final r = Random(seed);
    var x = g.left - 4;
    final win = Paint();
    while (x < g.right) {
      final w = 10 + r.nextInt(16).toDouble();
      final h = minH + r.nextDouble() * (maxH - minH);
      final top = g.bottom - h;
      c.drawRect(Rect.fromLTWH(x, top, w, h), Paint()..color = col);
      // 창문 불빛
      for (var yy = top + 4; yy < g.bottom - 3; yy += 5) {
        for (var xx = x + 2; xx < x + w - 2; xx += 4) {
          final k = r.nextDouble();
          final on = k < .35 + (1 - light) * .25;
          if (!on) continue;
          final flick = sin(world.t * .6 + k * 40) > -.92;
          if (!flick) continue;
          final a = ((1 - light) * .9 + .1) * depth;
          win.color = const Color(0xffffd98a).withValues(alpha: a.clamp(0, 1));
          c.drawRect(Rect.fromLTWH(xx, yy, 2, 2), win);
        }
      }
      x += w + 1 + r.nextInt(4);
    }
  }

  // ───────── 모니터 ─────────

  static const _codeColors = [Color(0xff7fd1b9), Color(0xfff2c879), Color(0xff9aa8ff), Color(0xffe58a9a), Color(0xffd8dee9)];

  void _monitor(Canvas c, double light) {
    final r = RoomLayout.monitor;
    final on = world.pose == Pose.desk;
    c.drawRect(r, Paint()..color = on ? const Color(0xff141b2d) : const Color(0xff10151f));
    c.save();
    c.clipRect(r);
    if (on) {
      // 흐르는 코드
      final scroll = (world.typing * 9);
      final rnd = Random(3);
      final lines = List.generate(40, (_) => (rnd.nextInt(4), 8 + rnd.nextInt(40), rnd.nextInt(5)));
      for (var i = 0; i < 14; i++) {
        final idx = (i + scroll.floor()) % lines.length;
        final y = r.top + 3 + i * 3 - (scroll % 1) * 3;
        final l = lines[idx];
        var x = r.left + 3 + l.$1 * 4.0;
        final len = l.$2.toDouble();
        final split = len * .4;
        c.drawRect(Rect.fromLTWH(x, y, split, 1), Paint()..color = _codeColors[l.$3]);
        c.drawRect(Rect.fromLTWH(x + split + 2, y, len - split, 1), Paint()..color = _codeColors[(l.$3 + 2) % 5]);
      }
      // 커서
      if ((world.t * 2).floor().isEven) {
        c.drawRect(Rect.fromLTWH(r.left + 6, r.bottom - 6, 3, 2), Paint()..color = const Color(0xffffffff));
      }
    } else {
      // 화면 보호기: 천천히 움직이는 작은 별과 터미널 프롬프트
      final p = Paint()..color = const Color(0xff2b3a55);
      c.drawRect(Rect.fromLTWH(r.left + 4, r.top + 4, 10, 2), Paint()..color = const Color(0xff4f8c7a));
      if ((world.t * 1.5).floor().isEven) {
        c.drawRect(Rect.fromLTWH(r.left + 16, r.top + 4, 2, 2), Paint()..color = const Color(0xff9fb3c8));
      }
      for (var i = 0; i < 6; i++) {
        final x = r.left + ((i * 23 + world.t * (3 + i)) % r.width);
        final y = r.top + 12 + (i * 11) % (r.height - 14);
        c.drawRect(Rect.fromLTWH(x, y, 1, 1), p..color = const Color(0xff52648a));
      }
    }
    c.restore();
  }

  // ───────── 캐릭터·고양이·의자 ─────────

  void _sprite(Canvas c, String name, Offset feet, {bool flip = false, double alpha = 1}) {
    final src = art.frames[name];
    if (src == null) return;
    final dst = Rect.fromLTWH((feet.dx - src.width / 2).roundToDouble(), (feet.dy - src.height).roundToDouble(), src.width, src.height);
    final p = Paint()
      ..filterQuality = FilterQuality.none
      ..isAntiAlias = false;
    if (alpha < 1) p.color = Color.fromRGBO(0, 0, 0, alpha);
    if (flip) {
      c.save();
      c.translate(dst.center.dx * 2, 0);
      c.scale(-1, 1);
      c.drawImageRect(art.sheet, src, dst, p);
      c.restore();
    } else {
      c.drawImageRect(art.sheet, src, dst, p);
    }
  }

  void _shadow(Canvas c, Offset feet, double w) {
    final p = Paint()..color = const Color(0x33201010);
    c.drawRect(Rect.fromLTWH(feet.dx - w / 2 + 2, feet.dy - 2, w - 4, 3), p);
    c.drawRect(Rect.fromLTWH(feet.dx - w / 2, feet.dy - 1, w, 1), p);
  }

  void _actors(Canvas c) {
    final draws = <(double, void Function())>[];
    final w = world;
    const chairFeet = Offset(112, 306);
    // 의자
    draws.add((chairFeet.dy, () {
      if (w.pose == Pose.desk) {
        _sprite(c, w.frame().$1, const Offset(112, 286));
      }
      _shadow(c, chairFeet, 28);
      _sprite(c, 'chair', chairFeet + const Offset(0, 1));
    }));
    // 고양이
    draws.add((w.cat.dy, () {
      final tail = (w.t * 1.6).floor().isEven;
      final name = w.catAwake ? (tail ? 'cat_sit0' : 'cat_sit1') : ((w.t * .8).floor().isEven ? 'cat_loaf0' : 'cat_loaf1');
      _sprite(c, name, w.cat);
    }));
    // 산 소품
    for (final e in w.decor.entries) {
      final item = decorById(e.key);
      if (item.wall) continue;
      draws.add((e.value.dy, () {
        paintDecor(c, e.key, e.value, w.t, musicOn: w.musicOn);
        if (w.decorating) _outline(c, item.rectAt(e.value).inflate(3), w.dragging == e.key);
      }));
    }
    // 플레이어
    if (w.pose != Pose.desk && w.pose != Pose.out) {
      if (w.pose == Pose.sleep) {
        draws.add((600, () {
          // 이불 속 몸
          final body = Paint()..color = const Color(0xff2f7f7a);
          c.drawRect(const Rect.fromLTRB(30, 600, 112, 640), body);
          c.drawRect(const Rect.fromLTRB(34, 598, 108, 600), Paint()..color = const Color(0xff4aa39c));
          _sprite(c, 'sleep', const Offset(70, 598));
        }));
      } else {
        draws.add((w.player.dy, () {
          final f = w.frame();
          _shadow(c, w.player, 22);
          final bob = w.pose == Pose.walk && (w.walkPhase.floor() % 2 == 1) ? -1.0 : 0.0;
          _sprite(c, f.$1, w.player + Offset(0, bob), flip: f.$2);
        }));
      }
    }
    draws.sort((a, b) => a.$1.compareTo(b.$1));
    for (final d in draws) {
      d.$2();
    }
  }

  void _outline(Canvas c, Rect r, bool active) {
    final p = Paint()..color = active ? const Color(0xffffe08a) : const Color(0xccfff3d6);
    final on = (world.t * 4).floor().isEven;
    for (var x = r.left; x < r.right; x += 4) {
      if (((x - r.left) ~/ 4).isEven == on) {
        c.drawRect(Rect.fromLTWH(x, r.top, 2, 1), p);
        c.drawRect(Rect.fromLTWH(x, r.bottom, 2, 1), p);
      }
    }
    for (var y = r.top; y < r.bottom; y += 4) {
      if (((y - r.top) ~/ 4).isEven == on) {
        c.drawRect(Rect.fromLTWH(r.left, y, 1, 2), p);
        c.drawRect(Rect.fromLTWH(r.right, y, 1, 2), p);
      }
    }
  }

  // ───────── 빛 ─────────

  void _tint(Canvas c, double light) {
    final dark = 1 - light;
    if (dark <= 0.01) {
      // 비 오는 낮의 은은한 푸른 기운
      c.drawRect(Offset.zero & const Size(360, 720), Paint()..color = const Color(0x0f4060a0));
      return;
    }
    c.drawRect(Offset.zero & const Size(360, 720),
        Paint()..color = const Color(0xff141836).withValues(alpha: .52 * dark + .06));
  }

  void _glow(Canvas c, Offset at, double radius, Color color, double strength) {
    if (strength <= 0.01) return;
    final shader = ui.Gradient.radial(at, radius, [color.withValues(alpha: strength), color.withValues(alpha: 0)]);
    c.drawCircle(at, radius, Paint()
      ..shader = shader
      ..blendMode = BlendMode.plus);
  }

  void _glows(Canvas c, double light) {
    final dark = 1 - light;
    final mon = world.pose == Pose.desk ? .55 : .25;
    _glow(c, RoomLayout.monitor.center, 70, const Color(0xff6d8cff), mon * (dark * .8 + .25));
    _glow(c, const Offset(186, 212), 64, const Color(0xffffc46b), .42 * dark + .05);
    if (world.floorLamp) {
      _glow(c, const Offset(336, 312), 96, const Color(0xffffb35c), .5 * dark + .06);
    }
    final lights = world.decor['lights'];
    if (lights != null) {
      for (var i = 0; i < 16; i += 2) {
        _glow(c, lights + Offset(-150.0 + i * 20, 6), 26, const Color(0xffffc46b), .32 * dark + .04);
      }
    }
    final tank = world.decor['fishtank'];
    if (tank != null) _glow(c, tank + const Offset(0, -24), 34, const Color(0xff6fd0ff), .3 * dark);
    // 창으로 들어오는 빛
    _glow(c, const Offset(107, 150), 120, const Color(0xffbcd0ff), .16 * light);
    // 화면이 너무 다 보이지 않게 가장자리를 살짝 어둡게
    final vignette = ui.Gradient.radial(const Offset(180, 380), 420,
        [const Color(0x00000000), const Color(0x00000000), const Color(0x55000000)], [0, .6, 1]);
    c.drawRect(Offset.zero & const Size(360, 720), Paint()..shader = vignette);
  }

  // ───────── 효과 ─────────

  static const _heart = ['.##.##.', '#######', '#######', '.#####.', '..###..', '...#...'];
  static const _note = ['..##', '..#.', '..#.', '###.', '###.'];
  static const _z = ['####', '..#.', '.#..', '####'];

  void _pattern(Canvas c, List<String> rows, Offset at, Color col, {double scale = 1}) {
    final p = Paint()..color = col;
    for (var y = 0; y < rows.length; y++) {
      for (var x = 0; x < rows[y].length; x++) {
        if (rows[y][x] == '#') {
          c.drawRect(Rect.fromLTWH(at.dx.roundToDouble() + x * scale, at.dy.roundToDouble() + y * scale, scale, scale), p);
        }
      }
    }
  }

  void _particles(Canvas c) {
    for (final p in world.particles) {
      final a = (1 - p.age / p.life).clamp(0.0, 1.0);
      switch (p.kind) {
        case 'heart':
          _pattern(c, _heart, p.pos, const Color(0xffff7a93).withValues(alpha: a));
        case 'note':
          _pattern(c, _note, p.pos, const Color(0xfffff1b8).withValues(alpha: a));
        case 'z':
          _pattern(c, _z, p.pos, const Color(0xffdfe7ff).withValues(alpha: a));
        case 'steam':
          final r = 1 + p.age * 1.5;
          c.drawRect(Rect.fromLTWH(p.pos.dx, p.pos.dy, r, r), Paint()..color = const Color(0xffffffff).withValues(alpha: a * .5));
        default:
          c.drawRect(Rect.fromLTWH(p.pos.dx, p.pos.dy, 2, 2), Paint()..color = const Color(0xfffff3a0).withValues(alpha: a));
          c.drawRect(Rect.fromLTWH(p.pos.dx - 1, p.pos.dy + .5, 4, 1), Paint()..color = const Color(0xfffff3a0).withValues(alpha: a * .6));
      }
    }
  }

  static const _arrow = ['#######', '#.....#', '##...##', '.##.##.', '..###..', '...#...'];
  static const _arrowFill = ['.......', '.#####.', '..###..', '...#...', '.......', '.......'];

  void _markers(Canvas c) {
    if (!world.showMarkers) return;
    final bob = (sin(world.t * 4) * 2).roundToDouble();
    for (final h in hotspots) {
      final a = world.markerAlpha(h);
      if (a <= .02) continue;
      // 또렷할수록 통통 튄다. 은은할 때는 가만히 있다.
      final lift = a > .6 ? bob : 0.0;
      final at = Offset(h.tap.center.dx - 7, h.tap.top - 16 + lift);
      _pattern(c, _arrow, at, const Color(0xff2a2233).withValues(alpha: a), scale: 2);
      _pattern(c, _arrowFill, at, const Color(0xfff2c879).withValues(alpha: a), scale: 2);
    }
  }

  @override
  bool shouldRepaint(covariant ScenePainter oldDelegate) => true;
}

import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../model/progress.dart';
import 'assets.dart';
import 'iso.dart';
import 'hero_painter.dart';
import 'iso_painter.dart';
import 'layout.dart';
import 'decor.dart';
import 'weather.dart';
import 'world.dart';

/// 방 한 장면을 가로 720 x 360 가상 픽셀에 그린다.
class ScenePainter extends CustomPainter {
  ScenePainter({required this.art, required this.world, required this.minute, required Listenable repaint})
    : super(repaint: repaint);

  final GameArt art;
  final World world;
  final double Function() minute;

  /// 지금 화면에서 픽셀 하나가 방 좌표로 얼마인지.
  double _onePx = .6;

  /// 고운 픽셀 주인공. 그릴 수 없으면 false (예전 그림으로).
  bool _hero(Canvas c, Offset feet, HeroAct act, {Facing? facing}) {
    if (!IsoPen.hd) return false;
    final h = art.heroFor(world.guitarBody);
    if (h == null) return false;
    h.paint(
      c,
      feet,
      facing: facing ?? world.facing,
      act: act,
      phase: world.walkPhase,
      t: world.t,
      onePx: _onePx,
      blink: world.blinkFor > 0,
    );
    return true;
  }

  static final _px = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / RoomLayout.width;
    canvas.save();
    canvas.scale(s);
    final cam = world.cam;
    _onePx = 1 / (s * cam.zoom);
    final v = cam.visible;
    canvas.save();
    canvas.scale(cam.zoom);
    canvas.translate(-v.left, -v.top);
    final m = minute();
    final light = DayClock.daylight(m.round());
    final iso = _iso();
    iso.paintRoom(canvas, (c, g) => _sky(c, m, light, g: g));
    if (IsoPen.hd) _windowShaft(canvas, light);
    if (world.decor.containsKey('lights')) _stringLights(canvas, light);
    _actors(canvas);
    _tint(canvas, light);
    _glows(canvas, light);
    _particles(canvas);
    _markers(canvas);
    canvas.restore();
    _vignette(canvas, cam.closeness);
    final pa = world.povAlpha;
    final scene = world.povScene;
    if (pa > 0 && scene != null && art.povAt(scene, world.roomLevel) != null) {
      canvas.saveLayer(
        const Rect.fromLTWH(0, 0, RoomLayout.width, RoomLayout.height),
        Paint()..color = Color.fromRGBO(0, 0, 0, pa),
      );
      // 눈높이 장면은 세로 그림(360 x 720)이라, 가로 화면 가운데에 세로 카드로 보여 준다.
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, RoomLayout.width, RoomLayout.height),
        Paint()..color = const Color(0xd0140f1e),
      );
      final card = povCard(scene);
      canvas.drawRect(card.inflate(4), Paint()..color = const Color(0xff2a2233));
      canvas.save();
      canvas.clipRect(card);
      final (o, k, top) = _povXf(scene);
      canvas.translate(o.dx, o.dy);
      canvas.scale(k);
      canvas.translate(0, -top);
      _pov(canvas, scene, m, light);
      canvas.restore();
      canvas.restore();
      // 들어가고 나올 때 살짝 눈을 깜빡이듯 어두워진다
      final dip = sin(pi * pa) * .32;
      if (dip > .01) {
        canvas.drawRect(
          const Rect.fromLTWH(0, 0, RoomLayout.width, RoomLayout.height),
          Paint()..color = Color.fromRGBO(12, 8, 24, dip),
        );
      }
    }
    canvas.restore();
  }

  // ───────── 캐릭터 눈으로 본 장면 ─────────

  static const povGlass = Rect.fromLTRB(44, 74, 316, 500);

  /// 눈높이 장면 카드: 세로 그림의 [_povRows] 줄을 [_povK] 배로 줄여 가운데에 둔다.
  static const double _povK = .75;
  static const double _povRows = RoomLayout.height / _povK; // 480줄
  static const _povCenter = {'desk': 318.0, 'window': 290.0, 'bed': 280.0, 'shelf': 330.0, 'coffee': 290.0};

  static (Offset, double, double) _povXf(String id) {
    final cy = _povCenter[id] ?? 340.0;
    final top = (cy - _povRows / 2).clamp(0.0, 720 - _povRows);
    final left = (RoomLayout.width - 360 * _povK) / 2;
    return (Offset(left, 0), _povK, top);
  }

  /// 눈높이 장면 카드가 놓이는 화면 영역.
  static Rect povCard(String id) {
    final (o, k, _) = _povXf(id);
    return Rect.fromLTWH(o.dx, o.dy, 360 * k, RoomLayout.height);
  }

  /// 화면 좌표 → 눈높이 장면 그림 좌표 (창 낙서에 쓴다).
  static Offset screenToPov(String id, Offset s) {
    final (o, k, top) = _povXf(id);
    return (s - o) / k + Offset(0, top);
  }

  static const povScreen = Rect.fromLTRB(56, 150, 304, 300);

  void _pov(Canvas c, String id, double minute, double light) {
    final dark = 1 - light;
    if (id == 'window') _sky(c, minute, light, g: povGlass);
    if (id == 'desk') _bigScreen(c, povScreen);
    c.drawImage(art.povAt(id, world.roomLevel)!, Offset.zero, _px);
    switch (id) {
      case 'desk':
        _deskGear(c);
        _glow(
          c,
          povScreen.center,
          190,
          const Color(0xff6d8cff),
          (world.pose == Pose.desk ? .4 : .2) * (dark * .8 + .25),
        );
        _glow(c, const Offset(285, 240), 120, const Color(0xffffc46b), .4 * dark + .05);
      case 'window':
        _glow(c, povGlass.center, 260, const Color(0xffbcd0ff), .14 * light + .04);
      case 'cat':
        if (world.gear.contains('treats')) _treatBowl(c, const Offset(268, 470), 4);
        if (world.catAwake) {
          // 뜬 눈: 노란 눈동자와 세로 동공
          for (final ex in const [112.0, 152.0]) {
            c.drawRect(Rect.fromLTWH(ex - 9, 358, 18, 12), Paint()..color = const Color(0xff3d3a46));
            c.drawRect(Rect.fromLTWH(ex - 7, 359, 14, 10), Paint()..color = const Color(0xfff2c879));
            c.drawRect(Rect.fromLTWH(ex - 1, 359, 3, 10), Paint()..color = const Color(0xff15131a));
            c.drawRect(Rect.fromLTWH(ex - 6, 360, 2, 2), Paint()..color = const Color(0xffffffff));
          }
        }
      case 'guitar':
        if (world.pose == Pose.guitar) {
          // 울리는 줄
          final p = Paint()..color = const Color(0xfffff6dc);
          for (var sIdx = 0; sIdx < 6; sIdx++) {
            final off = (sIdx - 2.5) * 3.2;
            final a = Offset(20 + off * .55 + 2, 30 - off * .85 - 2);
            final b = Offset(222 + off * 1.4, 578);
            final wob = sin(world.t * 40 + sIdx) * 1.2;
            for (var i = 0; i < 40; i++) {
              final t = i / 40;
              final pt = Offset.lerp(a, b, t)! + Offset(sin(pi * t) * wob, 0);
              c.drawRect(Rect.fromLTWH(pt.dx.floorToDouble(), pt.dy.floorToDouble(), 1, 1), p);
            }
          }
        }
      case 'lamp':
        if (world.floorLamp) {
          _glow(c, const Offset(180, 262), 220, const Color(0xffffb35c), .55 * dark + .12);
          c.drawOval(const Rect.fromLTRB(80, 250, 280, 276), Paint()..color = const Color(0xfffff8d8));
        } else {
          c.drawRect(const Rect.fromLTWH(0, 0, 360, 720), Paint()..color = const Color(0x55101020)); // 눈높이 장면 좌표
          c.drawOval(const Rect.fromLTRB(80, 250, 280, 276), Paint()..color = const Color(0xff6a6252));
        }
      case 'radio':
        final on = world.musicOn;
        final win = const Rect.fromLTRB(214, 304, 274, 340);
        c.drawRect(win, Paint()..color = on ? const Color(0xffd9a443) : const Color(0xff5a4a2a));
        for (var k = 0; k < 10; k++) {
          c.drawRect(
            Rect.fromLTWH(220 + k * 6.0, k.isOdd ? 320 : 326, 1, k.isOdd ? 12 : 6),
            Paint()..color = const Color(0xff2a2216),
          );
        }
        final needle = 220 + ((on ? world.t * 3 : 0) % 54);
        c.drawRect(Rect.fromLTWH(needle.floorToDouble(), 308, 2, 28), Paint()..color = const Color(0xffe0543f));
        if (on) _glow(c, win.center, 70, const Color(0xffffb35c), .35);
      case 'coffee':
        if (world.pose == Pose.coffee) {
          _glow(c, const Offset(184, 360), 60, const Color(0xffffe1b0), .25);
        }
    }
    _tint(c, light);
    _povParticles(c);
  }

  /// 고양이 간식 그릇. [k]는 픽셀 크기.
  void _treatBowl(Canvas c, Offset at, double k) {
    void r(double x, double y, double w, double h, int col) =>
        c.drawRect(Rect.fromLTWH(at.dx + x * k, at.dy + y * k, w * k, h * k), Paint()..color = Color(col));
    r(0, 2, 10, 3, 0xff5d6bd0);
    r(1, 5, 8, 1, 0xff3f4aa0);
    r(1, 1, 8, 1, 0xffc9772f);
    r(2, 0, 2, 1, 0xffe8a35a);
    r(5, 0, 2, 1, 0xffd6894a);
    r(3, 3, 4, 1, 0xff9aa8ff);
  }

  /// 책상 위에 산 장비를 그린다.
  void _deskGear(Canvas c) {
    final g = world.gear;
    final p = Paint();
    void r(double x, double y, double w, double h, int col) {
      p.color = Color(col);
      c.drawRect(Rect.fromLTWH(x, y, w, h), p);
    }

    if (g.contains('dualmonitor')) {
      // 왼쪽 가장자리의 세로 모니터
      r(0, 132, 40, 222, 0xff25252e);
      r(0, 140, 33, 206, 0xff16202e);
      const cols = [0xff7fd1b9, 0xfff2c879, 0xff9aa8ff, 0xffe58a9a, 0xffb9c2dd];
      for (var i = 0; i < 22; i++) {
        final w = 6.0 + (i * 7 % 17);
        r(4 + (i % 3) * 3.0, 148 + i * 9.0, w, 3, cols[i % 5]);
      }
      r(14, 354, 10, 16, 0xff25252e);
      r(2, 368, 34, 6, 0xff1c1c24);
    }
    if (g.contains('keyboard')) {
      // 알록달록 키캡 기계식 키보드
      r(56, 446, 250, 102, 0xff2f2f38);
      r(56, 540, 250, 8, 0xff22222a);
      const caps = [0xfff6eedd, 0xfff6eedd, 0xfff2c879, 0xfff6eedd, 0xff9aa8ff, 0xfff6eedd, 0xffe58a9a];
      for (var row = 0; row < 4; row++) {
        for (var k = 0; k < 13; k++) {
          final x = 64 + k * 18.0 + (row == 3 ? 4 : 0);
          final y = 452 + row * 20.0;
          r(x, y + 12, 15, 4, 0xff1a1a20);
          r(x, y, 15, 13, caps[(row * 5 + k * 3) % caps.length]);
        }
      }
      r(112, 532, 136, 10, 0xfff6eedd);
      r(64, 532, 40, 10, 0xff7fd1b9);
      r(256, 532, 40, 10, 0xffe58a9a);
    }
    if (g.contains('beans')) {
      // 원두 봉지
      r(92, 382, 34, 58, 0xff8a5a3c);
      r(92, 382, 34, 8, 0xff6b3f2a);
      r(98, 402, 22, 16, 0xfff3ede1);
      r(104, 406, 10, 8, 0xff6b3f2a);
    }
    if (g.contains('headphones')) {
      // 책상 앞쪽에 놓인 헤드폰 (둥근 머리띠)
      const band = 0xff3b3c45;
      r(52, 584, 56, 6, band);
      r(40, 588, 14, 6, band);
      r(106, 588, 14, 6, band);
      r(32, 594, 10, 10, band);
      r(118, 594, 10, 10, band);
      r(26, 604, 10, 14, band);
      r(124, 604, 10, 14, band);
      for (final x in const [14.0, 116.0]) {
        r(x + 4, 616, 22, 4, 0xffe58a9a);
        r(x, 620, 30, 30, 0xffe58a9a);
        r(x + 4, 650, 22, 4, 0xffc06f80);
        r(x + 6, 624, 18, 22, 0xffc06f80);
        r(x + 2, 622, 4, 10, 0xfff4b3bf);
      }
    }
  }

  void _povParticles(Canvas c) {
    for (final p in world.povParticles) {
      final a = (1 - p.age / p.life).clamp(0.0, 1.0);
      switch (p.kind) {
        case 'heart':
          _pattern(c, _heart, p.pos, const Color(0xffff7a93).withValues(alpha: a), scale: 3);
        case 'note':
          _pattern(c, _note, p.pos, const Color(0xfffff1b8).withValues(alpha: a), scale: 3);
        case 'steam':
          final r = 3 + p.age * 4;
          c.drawRect(
            Rect.fromLTWH(p.pos.dx.floorToDouble(), p.pos.dy.floorToDouble(), r.floorToDouble(), r.floorToDouble()),
            Paint()..color = const Color(0xffffffff).withValues(alpha: a * .45),
          );
        default:
          c.drawRect(
            Rect.fromLTWH(p.pos.dx, p.pos.dy, 4, 4),
            Paint()..color = const Color(0xfffff3a0).withValues(alpha: a),
          );
          c.drawRect(
            Rect.fromLTWH(p.pos.dx - 2, p.pos.dy + 1, 8, 2),
            Paint()..color = const Color(0xfffff3a0).withValues(alpha: a * .6),
          );
      }
    }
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
    List<Color> mix(List<Color> a, List<Color> b, double t) => [Color.lerp(a[0], b[0], t)!, Color.lerp(a[1], b[1], t)!];
    if (h < 6) return _night;
    if (h < 7.5) return mix(_night, _dawn, (h - 6) / 1.5);
    if (h < 10) return mix(_dawn, _day, (h - 7.5) / 2.5);
    if (h < 17) return _day;
    if (h < 19) return mix(_day, _dusk, (h - 17) / 2);
    if (h < 21) return mix(_dusk, _night, (h - 19) / 2);
    return _night;
  }

  void _sky(Canvas c, double minute, double light, {Rect? g}) {
    g ??= RoomLayout.windowGlass;
    // 가까이 본 큰 창문이면 건물과 빗줄기도 그만큼 많고 크게
    final k = g.height / RoomLayout.windowGlass.height;
    c.save();
    c.clipRect(g);
    final cols = _skyColors(minute);
    // 띠 모양 하늘 (계단식 그라데이션)
    const bands = 12;
    for (var i = 0; i < bands; i++) {
      final t = i / (bands - 1);
      c.drawRect(
        Rect.fromLTWH(g.left, g.top + g.height * i / bands, g.width, g.height / bands + 1),
        Paint()..color = Color.lerp(cols[0], cols[1], t)!,
      );
    }
    // 먼 빌딩
    final far = Color.lerp(const Color(0xff1b2140), const Color(0xff7d8ca0), light)!;
    final near = Color.lerp(const Color(0xff121629), const Color(0xff5f6d82), light)!;
    _buildings(c, g, 11, far, 34 * k, 70 * k, light, .5, wScale: k > 1.5 ? 1.8 : 1);
    _buildings(c, g, 29, near, 18 * k, 46 * k, light, 1, wScale: k > 1.5 ? 1.8 : 1);
    // 비
    final rain = Paint()..color = Color.lerp(const Color(0x88b9c8ff), const Color(0x99ffffff), light)!;
    final t = world.t;
    final drops = (45 * k * k / 1.6 * rainNow).round();
    for (var i = 0; i < drops; i++) {
      final sx = (i * 53.7) % g.width;
      final speed = (150 + (i % 7) * 18) * (k > 1.5 ? 1.9 : 1);
      final y = ((i * 97.3) + t * speed) % (g.height + 20) - 10;
      final x = (sx - y * .18) % g.width;
      c.drawRect(Rect.fromLTWH(g.left + x, g.top + y, 1, (3 + (i % 3)) * (k > 1.5 ? 2.0 : 1)), rain);
    }
    // 유리에 맺힌 물방울
    final drop = Paint()..color = const Color(0x55ffffff);
    final beads = rainNow <= 0 ? 0 : (k > 1.5 ? 16 : 6);
    final bs = k > 1.5 ? 3.0 : 2.0;
    for (var i = 0; i < beads; i++) {
      final x = g.left + 6 + (i * 37.0) % (g.width - 12);
      final y = g.top + ((i * 29.0) + t * (2 + i % 3) * (k > 1.5 ? 3 : 1)) % g.height;
      c.drawRect(Rect.fromLTWH(x, y, bs, bs), drop);
      c.drawRect(Rect.fromLTWH(x + bs / 2 - .5, y - bs * 2, 1, bs * 2), Paint()..color = const Color(0x22ffffff));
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
    // 붓 굵기: 방 창문에서는 3px, 가까이 본 창문에서는 6px (손가락 굵기는 같다)
    final brush = (g.width / RoomLayout.windowGlass.width * 3).clamp(3.0, 7.0).floorToDouble();
    Offset at(Offset u) => Offset((g.left + u.dx * g.width).floorToDouble(), (g.top + u.dy * g.height).floorToDouble());
    for (final line in world.strokes) {
      for (final u in line) {
        final pt = at(u);
        c.drawRect(Rect.fromLTWH(pt.dx - brush / 2, pt.dy - brush / 2, brush, brush), clear);
      }
      // 아래로 흘러내린 물방울 꼬리
      if (line.length > 6) {
        final end = at(line[line.length ~/ 2]);
        c.drawRect(Rect.fromLTWH(end.dx, end.dy + brush / 2, (brush / 3).ceilToDouble(), brush * 2 * f), clear);
      }
    }
    c.restore();
  }

  void _buildings(
    Canvas c,
    Rect g,
    int seed,
    Color col,
    double minH,
    double maxH,
    double light,
    double depth, {
    double wScale = 1,
  }) {
    final r = Random(seed);
    var x = g.left - 4;
    final win = Paint();
    while (x < g.right) {
      final w = (10 + r.nextInt(16).toDouble()) * wScale;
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

  static const _codeColors = [
    Color(0xff7fd1b9),
    Color(0xfff2c879),
    Color(0xff9aa8ff),
    Color(0xffe58a9a),
    Color(0xffd8dee9),
  ];

  /// 가까이 본 모니터: 코드가 흐르는 큰 화면.
  void _bigScreen(Canvas c, Rect r) {
    final on = world.pose == Pose.desk;
    c.drawRect(r, Paint()..color = on ? const Color(0xff141b2d) : const Color(0xff10151f));
    c.save();
    c.clipRect(r);
    // 편집기 틀: 왼쪽 줄 번호, 위 탭
    c.drawRect(Rect.fromLTWH(r.left, r.top, r.width, 12), Paint()..color = const Color(0xff1b2338));
    c.drawRect(Rect.fromLTWH(r.left + 4, r.top + 3, 46, 7), Paint()..color = const Color(0xff2a3554));
    c.drawRect(Rect.fromLTWH(r.left + 9, r.top + 5, 30, 2), Paint()..color = const Color(0xffd8dee9));
    c.drawRect(Rect.fromLTWH(r.left + 54, r.top + 5, 26, 2), Paint()..color = const Color(0xff5a6582));
    final scroll = on ? world.typing * 6 : 0.0;
    final rnd = Random(5);
    final lines = List.generate(48, (_) => (rnd.nextInt(5), 10 + rnd.nextInt(90), rnd.nextInt(5), rnd.nextDouble()));
    const lh = 8.0;
    for (var i = 0; i < 18; i++) {
      final idx = (i + scroll.floor()) % lines.length;
      final y = r.top + 18 + i * lh - (scroll % 1) * lh;
      final l = lines[idx];
      c.drawRect(Rect.fromLTWH(r.left + 4, y, 8, 3), Paint()..color = const Color(0xff3a4560));
      var x = r.left + 20 + l.$1 * 10.0;
      final len = l.$2.toDouble();
      final split = len * (.25 + l.$4 * .4);
      c.drawRect(Rect.fromLTWH(x, y, split, 3), Paint()..color = _codeColors[l.$3]);
      c.drawRect(Rect.fromLTWH(x + split + 5, y, len - split, 3), Paint()..color = _codeColors[(l.$3 + 2) % 5]);
    }
    if (on && (world.t * 2).floor().isEven) {
      c.drawRect(Rect.fromLTWH(r.left + 24, r.bottom - 14, 7, 5), Paint()..color = const Color(0xffffffff));
    }
    c.restore();
  }

  /// 지금 상태로 방 화가를 만든다.
  IsoPainter _iso() => IsoPainter(
    RoomLayout.plan,
    IsoState(
      t: world.t,
      level: world.roomLevel,
      monitorOn: world.pose == Pose.desk,
      typing: world.typing,
      lampOn: world.floorLamp,
      guitarOut: world.pose == Pose.guitar,
      musicOn: world.musicOn,
      sleeping: world.pose == Pose.sleep,
      treats: world.gear.contains('treats'),
      upgraded: world.upgraded,
      guitarBody: world.guitarBody,
    ),
  );

  /// 오른쪽 벽 위에 건 줄 전구.
  void _stringLights(Canvas c, double light) {
    final dark = 1 - light;
    final wire = Paint()
      ..color = const Color(0xff3a3046)
      ..isAntiAlias = false;
    for (var x = .2; x < Iso.cols - .2; x += .05) {
      final sag = sin((x % 1) * pi) * 4;
      final pt = Iso.p(x, .02, 96 - sag);
      c.drawRect(Rect.fromLTWH(pt.dx.roundToDouble(), pt.dy.roundToDouble(), 1, 1), wire);
    }
    for (var i = 0; i < 15; i++) {
      final x = .5 + i * .5;
      final sag = sin((x % 1) * pi) * 4;
      final pt = Iso.p(x, .02, 93 - sag);
      final on = (world.t * 1.2 + i * .37) % 3 > .4;
      final col = [const Color(0xfff2c879), const Color(0xffe58a9a), const Color(0xff7fd1b9)][i % 3];
      c.drawRect(
        Rect.fromLTWH(pt.dx.roundToDouble() - 1, pt.dy.roundToDouble(), 3, 3),
        Paint()..color = on ? col : col.withValues(alpha: .5),
      );
      if (on) _glow(c, pt, 14, col, .3 * dark + .04);
    }
  }

  // ───────── 캐릭터·고양이·의자 ─────────

  void _sprite(Canvas c, String name, Offset feet, {bool flip = false, double alpha = 1}) {
    final mine = art.playerFrames[name];
    var src = mine ?? art.frames[name];
    if (src == null) return;
    var sheet = mine != null ? art.playerSheet! : art.sheet;
    final hdSheet = mine != null ? art.playerSheetHd : art.sheetHd;
    final hd = IsoPen.hd && hdSheet != null;
    final dst = hd
        ? Rect.fromLTWH(feet.dx - src.width / 2, feet.dy - src.height, src.width, src.height)
        : Rect.fromLTWH(
            (feet.dx - src.width / 2).roundToDouble(),
            (feet.dy - src.height).roundToDouble(),
            src.width,
            src.height,
          );
    if (hd) {
      sheet = hdSheet;
      src = Rect.fromLTWH(src.left * 4, src.top * 4, src.width * 4, src.height * 4);
    }
    final p = Paint()
      ..filterQuality = hd && IsoPen.aa ? FilterQuality.medium : FilterQuality.none
      ..isAntiAlias = hd && IsoPen.aa;
    if (alpha < 1) p.color = Color.fromRGBO(0, 0, 0, alpha);
    if (flip) {
      c.save();
      c.translate(dst.center.dx * 2, 0);
      c.scale(-1, 1);
      c.drawImageRect(sheet, src, dst, p);
      c.restore();
    } else {
      c.drawImageRect(sheet, src, dst, p);
    }
  }

  void _shadow(Canvas c, Offset feet, double w) {
    if (IsoPen.hd) {
      c.drawOval(
        Rect.fromCenter(center: feet + const Offset(1.5, -.5), width: w + 4, height: 7),
        Paint()
          ..shader = ui.Gradient.radial(feet + const Offset(1.5, -.5), w / 2 + 2, [
            const Color(0x55201018),
            const Color(0x00201018),
          ]),
      );
      return;
    }
    final p = Paint()..color = const Color(0x33201010);
    c.drawRect(Rect.fromLTWH(feet.dx - w / 2 + 2, feet.dy - 2, w - 4, 3), p);
    c.drawRect(Rect.fromLTWH(feet.dx - w / 2, feet.dy - 1, w, 1), p);
  }

  /// 칸 위의 깊이 (gx + gy). 클수록 앞이라 나중에 그린다.
  static double _depth(Offset feet) {
    final (gx, gy) = Iso.toGrid(feet);
    return gx + gy;
  }

  void _actors(Canvas c) {
    final draws = <(double, void Function())>[];
    final w = world;
    final plan = RoomLayout.plan;
    final iso = _iso();
    // 가구 (러그는 늘 맨 아래)
    for (final id in plan.placements.keys) {
      final pl = plan.placements[id]!;
      final def = RoomPlan.defOf(id);
      final (sw, sd) = RoomPlan.sizeOf(def, pl.rot);
      final depth = def.solid ? pl.gx + sw / 2 + pl.gy + sd / 2 : -100.0;
      draws.add((
        depth,
        () {
          if (id.startsWith('decor:')) {
            final feet = Iso.center(pl.gx, pl.gy) + const Offset(0, 5);
            paintDecor(c, id.substring(6), feet, w.t, musicOn: w.musicOn);
          } else {
            iso.paintFurniture(c, id);
          }
          if (w.decorating) _isoOutline(c, id, w.dragging == id);
        },
      ));
    }
    // 의자: 앉았을 때는 사람 앞(위)에, 아닐 때는 그 칸의 사람 뒤에
    final chairAt = furniturePoint(plan, 'desk', 1, 1.35);
    if (chairAt != null) {
      draws.add((_depth(chairAt) + (w.pose == Pose.desk ? .3 : -.3), () => iso.paintChair(c)));
    }
    // 고양이
    final catBed = plan.placements['catbed'];
    if (catBed != null) {
      draws.add((
        catBed.gx + catBed.gy + 1.01,
        () {
          final tail = (w.t * 1.6).floor().isEven;
          final name = w.catAwake
              ? (tail ? 'cat_sit0' : 'cat_sit1')
              : ((w.t * .8).floor().isEven ? 'cat_loaf0' : 'cat_loaf1');
          _sprite(c, name, w.cat + const Offset(0, -3));
        },
      ));
    }
    // 플레이어
    if (w.pose == Pose.desk && chairAt != null) {
      draws.add((
        _depth(chairAt),
        () {
          if (!_hero(c, chairAt + const Offset(0, -9), HeroAct.type, facing: Facing.back)) {
            _sprite(c, w.frame().$1, chairAt + const Offset(0, -14));
          }
        },
      ));
    } else if (w.pose == Pose.sleep) {
      final head = furniturePoint(plan, 'bed', 1, .5, 22);
      final bed = plan.placements['bed'];
      if (head != null && bed != null) {
        draws.add((
          bed.gx + bed.gy + 3.02,
          () {
            if (!_hero(c, head + const Offset(0, 6), HeroAct.sleep, facing: Facing.front)) {
              _sprite(c, 'sleep', head + const Offset(0, 6));
            }
          },
        ));
      }
    } else if (w.pose != Pose.out) {
      draws.add((
        _depth(w.player),
        () {
          final act = switch (w.pose) {
            Pose.walk => w.run ? HeroAct.run : HeroAct.walk,
            Pose.guitar => HeroAct.guitar,
            Pose.coffee => HeroAct.reach,
            _ => HeroAct.stand,
          };
          if (_hero(c, w.player, act)) return;
          final f = w.frame();
          _shadow(c, w.player, 22);
          final bob = w.pose != Pose.walk
              ? 0.0
              : (IsoPen.hd ? -sin(w.walkPhase * pi).abs() * 1.4 : (w.walkPhase.floor() % 2 == 1 ? -1.0 : 0.0));
          _sprite(c, f.$1, w.player + Offset(0, bob), flip: f.$2);
        },
      ));
    }
    draws.sort((a, b) => a.$1.compareTo(b.$1));
    for (final d in draws) {
      d.$2();
    }
  }

  /// 꾸미기 중인 가구의 바닥 칸 테두리.
  void _isoOutline(Canvas c, String id, bool active) {
    final plan = RoomLayout.plan;
    final pl = plan.placements[id]!;
    final (sw, sd) = RoomPlan.sizeOf(RoomPlan.defOf(id), pl.rot);
    final x0 = pl.gx.toDouble(), y0 = pl.gy.toDouble(), x1 = x0 + sw, y1 = y0 + sd;
    final col = active ? const Color(0xffffe08a) : const Color(0x99fff3d6);
    final on = (world.t * 4).floor().isEven;
    final p = Paint()
      ..color = col
      ..isAntiAlias = false;
    void dashed(Offset a, Offset b) {
      final n = ((b - a).distance / 3).ceil();
      for (var i = 0; i < n; i++) {
        if ((i.isEven) != on) continue;
        final pt = Offset.lerp(a, b, i / n)!;
        c.drawRect(Rect.fromLTWH(pt.dx.roundToDouble(), pt.dy.roundToDouble(), active ? 2 : 1, 1), p);
      }
    }

    dashed(Iso.p(x0, y0), Iso.p(x1, y0));
    dashed(Iso.p(x1, y0), Iso.p(x1, y1));
    dashed(Iso.p(x1, y1), Iso.p(x0, y1));
    dashed(Iso.p(x0, y1), Iso.p(x0, y0));
    if (active) {
      c.drawRect(plan.boundsOf(id).inflate(2), Paint()..color = const Color(0x18ffe08a));
    }
  }

  // ───────── 빛 ─────────

  // 방이 화면보다 넓어서, 색 입히기는 방 전체(여유 포함)에 한다.
  static final Rect _tintArea = Iso.bounds.inflate(400);

  void _tint(Canvas c, double light) {
    final dark = 1 - light;
    if (dark <= 0.01) {
      // 비 오는 낮의 은은한 푸른 기운
      c.drawRect(_tintArea, Paint()..color = const Color(0x0f4060a0));
      return;
    }
    c.drawRect(_tintArea, Paint()..color = const Color(0xff141836).withValues(alpha: .52 * dark + .06));
  }

  void _glow(Canvas c, Offset at, double radius, Color color, double strength) {
    if (strength <= 0.01) return;
    if (IsoPen.hd) {
      // 발광: 넓고 옅은 빛 위에 작고 밝은 심
      final core = ui.Gradient.radial(at, radius * .32, [
        Color.lerp(color, const Color(0xffffffff), .4)!.withValues(alpha: min(1.0, strength * 1.2)),
        color.withValues(alpha: 0),
      ]);
      c.drawCircle(
        at,
        radius * .32,
        Paint()
          ..shader = core
          ..blendMode = BlendMode.plus,
      );
    }
    final shader = ui.Gradient.radial(at, radius, [color.withValues(alpha: strength), color.withValues(alpha: 0)]);
    c.drawCircle(
      at,
      radius,
      Paint()
        ..shader = shader
        ..blendMode = BlendMode.plus,
    );
  }

  /// 창으로 들어와 바닥에 비스듬히 떨어지는 빛 (낮에 또렷, 밤엔 희미한 가로등 빛).
  void _windowShaft(Canvas c, double light) {
    final w = windowFeature;
    final p = Iso.p;
    final strength = .1 + .16 * light;
    const reach = 3.2, slide = 1.3;
    final pts = [p(0, w.gy0), p(0, w.gy1), p(reach, w.gy1 + slide), p(reach, w.gy0 + slide)];
    final path = Path()..moveTo(pts[0].dx, pts[0].dy);
    for (final q in pts.skip(1)) {
      path.lineTo(q.dx, q.dy);
    }
    path.close();
    final col = Color.lerp(const Color(0xff8aa0e0), const Color(0xfffff2d8), light)!;
    c.drawPath(
      path,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.linear(p(0, (w.gy0 + w.gy1) / 2), p(reach, (w.gy0 + w.gy1) / 2 + slide), [
          col.withValues(alpha: strength),
          col.withValues(alpha: 0),
        ]),
    );
    // 창살 그림자
    final mid = (w.gy0 + w.gy1) / 2;
    final bar = [
      p(0, mid - .03),
      p(0, mid + .03),
      p(reach * .8, mid + .03 + slide * .8),
      p(reach * .8, mid - .03 + slide * .8),
    ];
    final bp = Path()..moveTo(bar[0].dx, bar[0].dy);
    for (final q in bar.skip(1)) {
      bp.lineTo(q.dx, q.dy);
    }
    bp.close();
    c.drawPath(bp, Paint()..color = Color.fromRGBO(20, 14, 30, .1 * light));
    // 빛줄기 속에 떠다니는 먼지
    final dust = Paint()..color = col.withValues(alpha: .55 * strength + .1);
    for (var i = 0; i < 18; i++) {
      final u = ((i * 0.618 + world.t * .02 * (1 + i % 3)) % 1.0);
      final v = ((i * 0.377 + sin(world.t * .3 + i) * .05) % 1.0);
      final gx = u * reach * .9;
      final gy = w.gy0 + (w.gy1 - w.gy0) * v + slide * u;
      final z = 10 + 40 * ((i * .53 + world.t * .015) % 1.0) * (1 - u * .6);
      final at = p(gx, gy, z);
      final sz = i % 4 == 0 ? 1.4 : .9;
      c.drawRect(Rect.fromLTWH(at.dx, at.dy, sz, sz), dust);
    }
  }

  void _glows(Canvas c, double light) {
    final dark = 1 - light;
    final iso = _iso();
    final mon = world.pose == Pose.desk ? .55 : .25;
    _glow(c, iso.monitorCenter, 60, const Color(0xff6d8cff), mon * (dark * .8 + .25));
    _glow(c, iso.deskLamp, 50, const Color(0xffffc46b), .42 * dark + .05);
    final lamp = iso.lampHead;
    if (world.floorLamp && lamp != null) {
      _glow(c, lamp, 90, const Color(0xffffb35c), .5 * dark + .06);
    }
    final tank = RoomLayout.plan.placements['decor:fishtank'];
    if (tank != null) {
      _glow(c, Iso.center(tank.gx, tank.gy) + const Offset(0, -20), 30, const Color(0xff6fd0ff), .3 * dark);
    }
    // 창으로 들어오는 빛
    _glow(c, IsoPainter.glassRect.center + const Offset(30, 30), 110, const Color(0xffbcd0ff), .16 * light);
    // 화면이 너무 다 보이지 않게 가장자리를 살짝 어둡게
    final vignette = ui.Gradient.radial(
      Iso.bounds.center + const Offset(0, 40),
      440,
      [const Color(0x00000000), const Color(0x00000000), const Color(0x55000000)],
      [0, .6, 1],
    );
    c.drawRect(_tintArea, Paint()..shader = vignette);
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
          c.drawRect(
            Rect.fromLTWH(at.dx.roundToDouble() + x * scale, at.dy.roundToDouble() + y * scale, scale, scale),
            p,
          );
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
          c.drawRect(
            Rect.fromLTWH(p.pos.dx, p.pos.dy, r, r),
            Paint()..color = const Color(0xffffffff).withValues(alpha: a * .5),
          );
        default:
          c.drawRect(
            Rect.fromLTWH(p.pos.dx, p.pos.dy, 2, 2),
            Paint()..color = const Color(0xfffff3a0).withValues(alpha: a),
          );
          c.drawRect(
            Rect.fromLTWH(p.pos.dx - 1, p.pos.dy + .5, 4, 1),
            Paint()..color = const Color(0xfffff3a0).withValues(alpha: a * .6),
          );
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
      if (IsoPen.hd) {
        final lift2 = a > .6 ? sin(world.t * 4) * 2 : 0.0;
        final tip = Offset(h.tap.center.dx, h.tap.top - 4 + lift2);
        final path = Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo(tip.dx - 6, tip.dy - 7)
          ..lineTo(tip.dx + 6, tip.dy - 7)
          ..close();
        c.drawPath(path.shift(const Offset(.6, 1)), Paint()..color = Color.fromRGBO(0, 0, 0, .3 * a));
        c.drawPath(path, Paint()..color = const Color(0xfff2c879).withValues(alpha: a));
        c.drawPath(
          path,
          Paint()
            ..color = const Color(0xff2a2233).withValues(alpha: a)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1
            ..strokeJoin = StrokeJoin.round,
        );
        continue;
      }
      final at = Offset(h.tap.center.dx - 7, h.tap.top - 16 + lift);
      _pattern(c, _arrow, at, const Color(0xff2a2233).withValues(alpha: a), scale: 2);
      _pattern(c, _arrowFill, at, const Color(0xfff2c879).withValues(alpha: a), scale: 2);
    }
  }

  @override
  bool shouldRepaint(covariant ScenePainter oldDelegate) => true;
}

import 'dart:math';
import 'dart:ui';

import '../model/look.dart';
import 'layout.dart' show Facing;

/// 주인공이 하는 동작.
enum HeroAct { stand, walk, run, type, guitar, sleep, reach }

/// 고운 픽셀 주인공. 고정된 그림 대신 몸의 부위를 그때그때 그려서,
/// 걷기·뛰기·숨쉬기가 프레임 수에 묶이지 않고 매 화면마다 이어진다.
/// 고운 픽셀 판(안티에일리어싱 없음)에 그려지면 픽셀 하나하나가 또렷한 픽셀 그림이 된다.
///
/// 자기 좌표는 발이 (0, 0), 머리 꼭대기가 (0, -62)쯤. 빛은 왼쪽(창) 위에서 온다.
class HeroPainter {
  HeroPainter(this.look, {this.guitarBody = 0xffd08a3a});
  final Look look;
  final int guitarBody;

  static const _ink = Color(0xff221a2a);

  late final List<Color> skin = [for (final c in skinTones[look.skin].$2) Color(c)];
  late final List<Color> hair = _ramp4(hairColors[look.hairColor].$2);
  late final List<Color> top = _ramp4(clothColors[look.topColor].$2);
  late final List<Color> bottom = _ramp4(bottomColors[look.bottomColor].$2);
  late final List<Color> shoe = _ramp4(shoeColors[look.shoeColor].$2);

  static List<Color> _ramp4(int base) {
    Color mix(int to, double t) {
      int ch(int c, int s) => (c >> s) & 0xff;
      int m(int s) => (ch(base, s) + (ch(to, s) - ch(base, s)) * t).round().clamp(0, 255);
      return Color(0xff000000 | (m(16) << 16) | (m(8) << 8) | m(0));
    }

    // 림 라이트, 밝음, 기본, 그늘, 깊은 그늘
    return [mix(0xfffff6e0, .45), mix(0xffffffff, .16), Color(base), mix(0xff1a1030, .26), mix(0xff1a1030, .46)];
  }

  late Canvas _c;
  double _px = .6; // 픽셀 하나의 크기 (자기 좌표)

  Paint _fill(Color c) => Paint()
    ..color = c
    ..isAntiAlias = false;

  Paint get _line => Paint()
    ..color = _ink
    ..isAntiAlias = false
    ..style = PaintingStyle.stroke
    ..strokeWidth = _px * 2.2
    ..strokeJoin = StrokeJoin.round;

  RRect _rr(double l, double t, double r, double b, double rad) => RRect.fromLTRBR(l, t, r, b, Radius.circular(rad));

  /// 그림자 쪽(오른쪽)과 림 라이트(왼쪽 끝)를 넣은 부위.
  void _part(RRect r, List<Color> ramp, {double shadeFrom = .62, bool rim = true, bool outline = true}) {
    if (outline) _c.drawRRect(r, _line);
    _c.drawRRect(r, _fill(ramp[2]));
    _c.save();
    _c.clipRRect(r, doAntiAlias: false);
    // 그늘: 오른쪽
    _c.drawRect(Rect.fromLTRB(r.left + r.width * shadeFrom, r.top, r.right, r.bottom), _fill(ramp[3]));
    // 아래쪽 깊은 그늘
    _c.drawRect(Rect.fromLTRB(r.left, r.bottom - max(_px * 1.5, r.height * .12), r.right, r.bottom), _fill(ramp[3]));
    _c.drawRect(
      Rect.fromLTRB(r.left + r.width * shadeFrom, r.bottom - max(_px * 1.5, r.height * .12), r.right, r.bottom),
      _fill(ramp[4]),
    );
    // 밝음: 위 왼쪽
    _c.drawRect(
      Rect.fromLTRB(r.left, r.top, r.left + r.width * .45, r.top + max(_px * 1.5, r.height * .22)),
      _fill(ramp[1]),
    );
    // 림 라이트: 왼쪽 가장자리 한 픽셀
    if (rim) _c.drawRect(Rect.fromLTRB(r.left, r.top + _px, r.left + _px, r.bottom - _px * 2), _fill(ramp[0]));
    _c.restore();
  }

  final Map<String, Picture> _cache = {};

  /// 주인공을 그린다. [onePx]는 지금 화면에서 픽셀 하나가 자기 좌표로 얼마인지.
  /// 몸짓은 한 걸음에 16단계로 나눠 그림을 저장해 두고 다시 쓴다 (위치는 늘 소수점까지 부드럽게).
  void paint(
    Canvas c,
    Offset feet, {
    required Facing facing,
    HeroAct act = HeroAct.stand,
    double phase = 0,
    double t = 0,
    double scale = 1,
    double onePx = .6,
    bool blink = false,
  }) {
    final moving = act == HeroAct.walk || act == HeroAct.run;
    final ph = moving ? ((phase * 4) % 16).floor() / 4 : 0.0;
    final tq = switch (act) {
      HeroAct.type => ((t * 7).floor() % 2) / 7 + .01,
      HeroAct.guitar => (t * 18).floor() / 18 % (2 * pi / 9 * 4),
      HeroAct.sleep => 0.0,
      _ =>
        moving
            ? (t % 3.6 < .14 ? 0.05 : 1.0)
            : ((t * 2.4) % (2 * pi) * 5).floor() / 5 / 2.4 + (t % 3.6 < .14 ? 100 : 0),
    };
    final key = '${facing.index}|${act.index}|$ph|${tq.toStringAsFixed(3)}|${onePx.toStringAsFixed(2)}|$blink|$scale';
    var pic = _cache[key];
    if (pic == null) {
      if (_cache.length > 400) {
        for (final p in _cache.values) {
          p.dispose();
        }
        _cache.clear();
      }
      final rec = PictureRecorder();
      _paint(
        Canvas(rec),
        Offset.zero,
        facing: facing,
        act: act,
        phase: ph,
        t: tq >= 100 ? tq - 100 : tq,
        scale: scale,
        onePx: onePx,
        blink: blink,
      );
      pic = _cache[key] = rec.endRecording();
    }
    c.save();
    c.translate(feet.dx, feet.dy);
    c.drawPicture(pic);
    c.restore();
  }

  void _paint(
    Canvas c,
    Offset feet, {
    required Facing facing,
    HeroAct act = HeroAct.stand,
    double phase = 0,
    double t = 0,
    double scale = 1,
    double onePx = .6,
    bool blink = false,
  }) {
    _c = c;
    _px = onePx;
    c.save();
    c.translate(feet.dx, feet.dy);
    c.scale(scale);
    if (facing == Facing.left) c.scale(-1, 1);
    switch (act) {
      case HeroAct.type:
        _seatedBack(t);
      case HeroAct.guitar:
        _guitar(t);
      case HeroAct.sleep:
        _sleeping(t);
      default:
        final side = facing == Facing.left || facing == Facing.right;
        if (side) {
          _side(act, phase, t);
        } else {
          _frontBack(facing == Facing.back, act, phase, t, blink);
        }
    }
    c.restore();
  }

  // ───────── 앞·뒤 ─────────

  void _frontBack(bool back, HeroAct act, double phase, double t, bool blink) {
    final moving = act == HeroAct.walk || act == HeroAct.run;
    final amp = act == HeroAct.run ? 1.6 : 1.0;
    final a = phase * pi / 2; // 걸음 주기: phase 4마다 한 바퀴
    final bob = moving ? -(sin(a * 2).abs()) * 1.3 * amp : sin(t * 2.4) * .45;
    final liftL = moving ? max(0.0, sin(a)) * 3.4 * amp : 0.0;
    final liftR = moving ? max(0.0, -sin(a)) * 3.4 * amp : 0.0;
    final swing = moving ? sin(a) * 2.6 * amp : 0.0;

    _c.drawOval(Rect.fromCenter(center: const Offset(.5, 0), width: 22, height: 5), _fill(const Color(0x40100818)));
    if (!back && look.hair == 'long') _longHairBack(bob);
    if (back || look.hair != 'long') {}
    // 다리와 신발
    _legs(-5.6, -1.0, liftL, bob);
    _legs(1.0, 5.6, liftR, bob);
    // 팔 (몸 뒤쪽 부분)
    final reach = act == HeroAct.reach;
    _arm(-10.6, -7.4, bob + (reach ? -3 : swing), back);
    _arm(7.4, 10.6, bob + (reach ? -3 : -swing), back);
    // 몸통
    _torso(bob, back);
    // 머리
    _head(bob, back, blink, t);
  }

  void _legs(double x0, double x1, double lift, double bob) {
    final hip = -17.0 + bob;
    final foot = -lift;
    final skirt = look.bottom == 'skirt';
    final shorts = look.bottom == 'shorts';
    if (skirt || shorts) {
      // 맨다리
      _part(_rr(x0 + .6, hip, x1 - .6, foot - 2.4, 1), skin.length == 3 ? _skinRamp() : _skinRamp(), rim: false);
      if (shorts) _part(_rr(x0 - .2, hip - .5, x1 + .2, hip + 6, 1.2), bottom);
    } else {
      _part(_rr(x0, hip, x1, foot - 2.2, 1.2), bottom, shadeFrom: .66);
    }
    // 신발
    final boots = look.shoes == 'boots';
    final sandals = look.shoes == 'sandals';
    final top = boots ? foot - 6.5 : foot - 3.6;
    if (sandals) {
      _part(_rr(x0 - .4, foot - 2.6, x1 + .4, foot, 1.2), _skinRamp(), rim: false);
      _c.drawRect(Rect.fromLTRB(x0 - .4, foot - 1.6, x1 + .4, foot - .6), _fill(shoe[3]));
      _c.drawRect(Rect.fromLTRB(x0 - .4, foot - .7, x1 + .4, foot), _fill(shoe[2]));
    } else {
      _part(_rr(x0 - .6, top, x1 + .6, foot, 1.6), shoe, shadeFrom: .7);
      // 밑창
      _c.drawRect(
        Rect.fromLTRB(x0 - .6, foot - _px * 1.4, x1 + .6, foot),
        _fill(boots ? shoe[4] : const Color(0xffe8e2d8)),
      );
    }
  }

  List<Color> _skinRamp() => [
    Color.lerp(skin[0], const Color(0xffffffff), .35)!,
    skin[0],
    skin[1],
    skin[2],
    Color.lerp(skin[2], const Color(0xff3a1a20), .3)!,
  ];

  void _arm(double x0, double x1, double dy, bool back) {
    final sleeve = look.top == 'tshirt';
    final y0 = -33.0 + dy * .3, y1 = -18.5 + dy;
    if (sleeve) {
      _part(_rr(x0, y0, x1, y0 + 6, 1.2), top);
      _part(_rr(x0 + .3, y0 + 5.5, x1 - .3, y1, 1.2), _skinRamp(), rim: false);
    } else {
      _part(_rr(x0, y0, x1, y1, 1.4), top, shadeFrom: .55);
    }
    // 손
    _part(_rr(x0 + .2, y1 - 1, x1 - .2, y1 + 2.4, 1.4), _skinRamp(), rim: false);
  }

  void _torso(double bob, bool back) {
    final y0 = -35.0 + bob, y1 = -15.2 + bob;
    final body = _rr(-8.6, y0, 8.6, y1, 3);
    _part(body, top, shadeFrom: .64);
    final st = look.top;
    _c.save();
    _c.clipRRect(body, doAntiAlias: false);
    if (back) {
      if (st == 'hoodie') {
        // 후드
        _part(_rr(-6.2, y0 - .5, 6.2, y0 + 7, 3), top, outline: false, rim: false);
        _c.drawRect(Rect.fromLTRB(-5, y0 + 6.2, 5, y0 + 6.2 + _px * 1.2), _fill(top[4]));
      }
      // 등 주름
      _c.drawRect(Rect.fromLTRB(-.3, y0 + 9, -.3 + _px, y1 - 2), _fill(top[3]));
    } else {
      switch (st) {
        case 'hoodie':
          _c.drawRect(Rect.fromLTRB(-5.5, y0, 5.5, y0 + 2.2), _fill(top[3]));
          // 끈
          _c.drawRect(Rect.fromLTRB(-2.4, y0 + 1.5, -2.4 + _px * 1.2, y0 + 7), _fill(const Color(0xfff2eee6)));
          _c.drawRect(Rect.fromLTRB(1.8, y0 + 1.5, 1.8 + _px * 1.2, y0 + 6.2), _fill(const Color(0xfff2eee6)));
          // 앞주머니
          final pk = _rr(-5.4, y1 - 8.4, 5.4, y1 - 2.6, 1.6);
          _c.drawRRect(pk, _fill(top[3]));
          _c.drawRect(Rect.fromLTRB(-5.4, y1 - 8.4, 5.4, y1 - 8.4 + _px), _fill(top[4]));
        case 'tshirt':
          _c.drawRect(Rect.fromLTRB(-3, y0, 3, y0 + 2), _fill(_skinRamp()[2]));
          _c.drawRect(Rect.fromLTRB(-3.4, y0 + 2, 3.4, y0 + 2 + _px * 1.2), _fill(top[3]));
        case 'shirt':
          final collar = Path()
            ..moveTo(-4.5, y0)
            ..lineTo(0, y0 + 4)
            ..lineTo(4.5, y0)
            ..lineTo(3, y0 + 5)
            ..lineTo(0, y0 + 3.6)
            ..lineTo(-3, y0 + 5)
            ..close();
          _c.drawPath(collar, _fill(top[0]));
          for (var k = 0; k < 4; k++) {
            _c.drawRect(Rect.fromLTWH(-.4, y0 + 6 + k * 3.6, _px * 1.3, _px * 1.3), _fill(top[4]));
          }
        case 'cardigan':
          // 안에 입은 흰 티
          final inner = Path()
            ..moveTo(-3.2, y0)
            ..lineTo(3.2, y0)
            ..lineTo(1.6, y1)
            ..lineTo(-1.6, y1)
            ..close();
          _c.drawPath(inner, _fill(const Color(0xfff2eee6)));
          _c.drawRect(Rect.fromLTRB(-1.6, y0, 1.6, y1), _fill(const Color(0xffe2dcd2)));
          for (var k = 0; k < 3; k++) {
            _c.drawRect(Rect.fromLTWH(2.2, y0 + 7 + k * 4, _px * 1.3, _px * 1.3), _fill(top[4]));
          }
      }
    }
    // 밑단
    _c.drawRect(Rect.fromLTRB(-8.6, y1 - 2, 8.6, y1), _fill(top[3]));
    _c.restore();
    if (look.bottom == 'skirt') {
      final sk = Path()
        ..moveTo(-8, y1 - 1.5)
        ..lineTo(8, y1 - 1.5)
        ..lineTo(10, y1 + 7.5)
        ..lineTo(-10, y1 + 7.5)
        ..close();
      _c.drawPath(sk, _line);
      _c.drawPath(sk, _fill(bottom[2]));
      _c.save();
      _c.clipPath(sk, doAntiAlias: false);
      _c.drawRect(Rect.fromLTRB(3.6, y1 - 2, 11, y1 + 8), _fill(bottom[3]));
      for (var k = -6.0; k <= 6; k += 4) {
        _c.drawRect(Rect.fromLTRB(k, y1 + 1, k + _px, y1 + 7.5), _fill(bottom[4]));
      }
      _c.restore();
    }
  }

  // ───────── 머리 ─────────

  void _longHairBack(double bob) {
    final r = _rr(-11.5, -57 + bob, 11.5, -24 + bob, 5);
    _c.drawRRect(r, _line);
    _c.drawRRect(r, _fill(hair[3]));
  }

  void _head(double bob, bool back, bool blink, double t) {
    final y0 = -61.0 + bob, y1 = -36.0 + bob;
    final sk = _skinRamp();
    // 목
    _c.drawRect(Rect.fromLTRB(-2.4, y1 - 1, 2.4, y1 + 2.4), _fill(sk[3]));
    final face = _rr(-11, y0 + 1, 11, y1, 7);
    if (look.hair == 'pony' && !back) {
      // 묶은 꼬리 (얼굴 뒤로 살짝 보인다)
      final tail = _rr(8.5, y0 + 6, 13.5, y0 + 20, 2.5);
      _c.drawRRect(tail, _line);
      _c.drawRRect(tail, _fill(hair[3]));
    }
    // 귀
    _part(_rr(-12.4, y0 + 13, -9.6, y0 + 18.5, 1.3), sk, rim: false);
    _part(_rr(9.6, y0 + 13, 12.4, y0 + 18.5, 1.3), sk, rim: false);
    _part(face, sk, shadeFrom: .74);
    if (back) {
      _hairBack(y0, y1);
      return;
    }
    _face(y0, y1, blink, t);
    _hairFront(y0, y1);
  }

  void _face(double y0, double y1, bool blink, double t) {
    final ey = y0 + 15.2;
    final dark = const Color(0xff2a1e30);
    for (final ex in [-5.0, 3.2]) {
      if (blink) {
        _c.drawRect(Rect.fromLTRB(ex, ey + 1.6, ex + 2.2, ey + 1.6 + _px * 1.2), _fill(dark));
        continue;
      }
      switch (look.face) {
        case 'smile':
          _c.drawRect(Rect.fromLTRB(ex, ey + 1.2, ex + _px * 1.2, ey + 2.4), _fill(dark));
          _c.drawRect(Rect.fromLTRB(ex + _px, ey + .4, ex + 2.2 - _px, ey + .4 + _px * 1.2), _fill(dark));
          _c.drawRect(Rect.fromLTRB(ex + 2.2 - _px * 1.2, ey + 1.2, ex + 2.2, ey + 2.4), _fill(dark));
        case 'sharp':
          _c.drawRect(Rect.fromLTRB(ex - .4, ey + .8, ex + 2.6, ey + 2.8), _fill(dark));
          _c.drawRect(Rect.fromLTRB(ex - .4, ey + .4, ex + 2.6, ey + .4 + _px), _fill(hair[3]));
        default:
          _c.drawRect(Rect.fromLTRB(ex, ey, ex + 2.2, ey + 3.4), _fill(dark));
          _c.drawRect(Rect.fromLTWH(ex + .2, ey + .3, _px * 1.1, _px * 1.1), _fill(const Color(0xffffffff)));
          // 아래 눈동자 빛
          _c.drawRect(Rect.fromLTRB(ex, ey + 2.6, ex + 2.2, ey + 3.4), _fill(const Color(0xff4a3a5a)));
          if (look.face == 'lash') {
            _c.drawRect(Rect.fromLTRB(ex - .8, ey - .6, ex + 2.8, ey - .6 + _px * 1.1), _fill(dark));
          }
      }
    }
    if (look.face == 'glasses') {
      final g = Paint()
        ..color = const Color(0xff3a3040)
        ..isAntiAlias = false
        ..style = PaintingStyle.stroke
        ..strokeWidth = _px * 1.1;
      _c.drawRect(Rect.fromLTRB(-6.6, ey - 1.2, -.9, ey + 4.4), g);
      _c.drawRect(Rect.fromLTRB(1.6, ey - 1.2, 7.3, ey + 4.4), g);
      _c.drawRect(Rect.fromLTRB(-.9, ey + .6, 1.6, ey + .6 + _px), _fill(const Color(0xff3a3040)));
      _c.drawRect(Rect.fromLTRB(-6.2, ey - .8, -4.4, ey), _fill(const Color(0x66ffffff)));
    }
    // 볼
    _c.drawRect(Rect.fromLTRB(-8, ey + 4.2, -5.4, ey + 5.6), _fill(const Color(0x66ff7a8a)));
    _c.drawRect(Rect.fromLTRB(5.2, ey + 4.2, 7.8, ey + 5.6), _fill(const Color(0x66ff7a8a)));
    // 입
    _c.drawRect(Rect.fromLTRB(-.8, ey + 6, 1.2, ey + 6 + _px * 1.2), _fill(const Color(0xff9a4a4a)));
  }

  /// 앞에서 본 머리카락.
  void _hairFront(double y0, double y1) {
    final h = hair;
    Path cap(double bottom) {
      final p = Path()..addRRect(_rr(-12, y0 - .5, 12, bottom, 8));
      return p;
    }

    void paintHair(Path p) {
      _c.drawPath(p, _line);
      _c.drawPath(p, _fill(h[2]));
      _c.save();
      _c.clipPath(p, doAntiAlias: false);
      _c.drawRect(Rect.fromLTRB(4, y0 - 2, 13, y1 + 30), _fill(h[3]));
      // 윤기 띠
      _c.drawRect(Rect.fromLTRB(-8, y0 + 2.6, 2, y0 + 2.6 + _px * 1.6), _fill(h[1]));
      _c.drawRect(Rect.fromLTRB(-6, y0 + 1.6, -1, y0 + 1.6 + _px), _fill(h[0]));
      _c.restore();
    }

    switch (look.hair) {
      case 'buzz':
        final p = cap(y0 + 8);
        _c.drawPath(p, _fill(h[3].withValues(alpha: .9)));
        _c.drawRect(Rect.fromLTRB(-6, y0 + 2, 2, y0 + 2 + _px), _fill(h[1]));
        return;
      case 'spiky':
        final p = cap(y0 + 10)
          ..addPath(
            Path()
              ..moveTo(-12, y0 + 4)
              ..lineTo(-9, y0 - 4)
              ..lineTo(-5, y0 + 1)
              ..lineTo(-1, y0 - 5.5)
              ..lineTo(3, y0 + 1)
              ..lineTo(7, y0 - 4.5)
              ..lineTo(10, y0 + 1)
              ..lineTo(12.5, y0 + 4)
              ..close(),
            Offset.zero,
          )
          ..addPath(_fringe(y0, 10.5, jag: 3), Offset.zero);
        paintHair(p);
      case 'bowl':
        final p = cap(y0 + 12)..addRect(Rect.fromLTRB(-12, y0 + 4, 12, y0 + 12.5));
        p.addRect(Rect.fromLTRB(-12.2, y0 + 4, -9.4, y0 + 19));
        p.addRect(Rect.fromLTRB(9.4, y0 + 4, 12.2, y0 + 19));
        paintHair(p);
      case 'bob':
        final p = cap(y0 + 10)
          ..addRRect(_rr(-13, y0 + 3, -8.6, y1 + 1, 3))
          ..addRRect(_rr(8.6, y0 + 3, 13, y1 + 1, 3))
          ..addPath(_fringe(y0, 11, jag: 1.4), Offset.zero);
        paintHair(p);
      case 'long':
        final p = cap(y0 + 10)
          ..addRRect(_rr(-13, y0 + 3, -8.8, y1 + 10, 3))
          ..addRRect(_rr(8.8, y0 + 3, 13, y1 + 10, 3))
          ..addPath(_fringe(y0, 11, jag: 1.6), Offset.zero);
        paintHair(p);
      case 'pony':
        final p = cap(y0 + 9)..addPath(_fringe(y0, 10, jag: 2), Offset.zero);
        p.addRect(Rect.fromLTRB(-12, y0 + 4, -9.6, y0 + 15));
        paintHair(p);
        // 머리끈
        _c.drawRect(Rect.fromLTRB(8.6, y0 + 6, 10.4, y0 + 8), _fill(const Color(0xffe58a9a)));
      default: // short
        final p = cap(y0 + 9)
          ..addRect(Rect.fromLTRB(-12.2, y0 + 4, -9.6, y0 + 15.5))
          ..addRect(Rect.fromLTRB(9.6, y0 + 4, 12.2, y0 + 14))
          ..addPath(_fringe(y0, 10.5, jag: 2.4), Offset.zero);
        paintHair(p);
    }
  }

  /// 앞머리: 아래 끝이 들쭉날쭉한 띠.
  Path _fringe(double y0, double depth, {double jag = 2}) {
    final p = Path()..moveTo(-11.5, y0 + 3);
    p.lineTo(11.5, y0 + 3);
    p.lineTo(11.5, y0 + depth - jag * .3);
    const n = 6;
    for (var i = n; i >= 0; i--) {
      final x = -11.5 + 23 * i / n;
      final y = y0 + depth + (i.isEven ? 0 : -jag);
      p.lineTo(x, y);
    }
    return p..close();
  }

  void _hairBack(double y0, double y1) {
    final long = look.hair == 'long', bob = look.hair == 'bob', buzz = look.hair == 'buzz';
    final bottom = long ? y1 + 12 : (bob ? y1 + 1 : (buzz ? y0 + 16 : y1 - 4));
    final p = Path()..addRRect(_rr(-12.2, y0 - .5, 12.2, bottom, long || bob ? 5 : 8));
    if (look.hair == 'pony') p.addRRect(_rr(-2.6, y0 + 10, 2.6, y1 + 6, 2.4));
    if (look.hair == 'spiky') {
      p.addPath(
        Path()
          ..moveTo(-11, y0 + 4)
          ..lineTo(-7, y0 - 4)
          ..lineTo(-2, y0 + 1)
          ..lineTo(2, y0 - 5)
          ..lineTo(6, y0 + 1)
          ..lineTo(10, y0 - 3.5)
          ..lineTo(12, y0 + 4)
          ..close(),
        Offset.zero,
      );
    }
    _c.drawPath(p, _line);
    _c.drawPath(p, _fill(buzz ? hair[3] : hair[2]));
    _c.save();
    _c.clipPath(p, doAntiAlias: false);
    _c.drawRect(Rect.fromLTRB(4.5, y0 - 6, 14, bottom + 2), _fill(hair[3]));
    _c.drawRect(Rect.fromLTRB(-12, bottom - 3, 14, bottom + 2), _fill(hair[4]));
    _c.drawRect(Rect.fromLTRB(-8, y0 + 3, 1, y0 + 3 + _px * 1.6), _fill(hair[1]));
    for (var x = -8.0; x < 9; x += 3.4) {
      _c.drawRect(Rect.fromLTRB(x, y0 + 8, x + _px, bottom - 3), _fill(hair[3]));
    }
    if (look.hair == 'pony') _c.drawRect(Rect.fromLTRB(-2.4, y0 + 9, 2.4, y0 + 11), _fill(const Color(0xffe58a9a)));
    _c.restore();
  }

  // ───────── 옆 ─────────

  void _side(HeroAct act, double phase, double t) {
    final moving = act == HeroAct.walk || act == HeroAct.run;
    final run = act == HeroAct.run;
    final a = phase * pi / 2;
    final legA = moving ? sin(a) * (run ? .62 : .42) : 0.0;
    final bob = moving ? -(sin(a * 2).abs()) * (run ? 2.0 : 1.2) : sin(t * 2.4) * .45;
    final lean = run ? .12 : 0.0;
    _c.drawOval(Rect.fromCenter(center: const Offset(.5, 0), width: 18, height: 5), _fill(const Color(0x40100818)));
    // 뒤쪽 다리와 팔 (조금 어둡게)
    _sideLeg(-legA, bob, true);
    _sideArm(legA * 1.1, bob, true, run);
    _c.save();
    _c.translate(0, -17 + bob);
    _c.rotate(lean);
    _c.translate(0, 17 - bob);
    // 몸통
    final y0 = -35.0 + bob, y1 = -15.2 + bob;
    final body = _rr(-6.2, y0, 6.4, y1, 3);
    _part(body, top, shadeFrom: .7);
    if (look.top == 'hoodie') {
      _c.drawRect(Rect.fromLTRB(-6.2, y0 + 1, -2.8, y0 + 8), _fill(top[3]));
      _c.drawRect(Rect.fromLTRB(3.2, y0 + 1.5, 3.2 + _px * 1.2, y0 + 7), _fill(const Color(0xfff2eee6)));
    }
    _c.drawRect(Rect.fromLTRB(-6.2, y1 - 2, 6.4, y1), _fill(top[3]));
    if (look.bottom == 'skirt') {
      final sk = Path()
        ..moveTo(-6, y1 - 1.5)
        ..lineTo(6.2, y1 - 1.5)
        ..lineTo(8, y1 + 7)
        ..lineTo(-7.5, y1 + 7)
        ..close();
      _c.drawPath(sk, _line);
      _c.drawPath(sk, _fill(bottom[2]));
    }
    // 머리 (옆얼굴)
    _sideHead(bob, t);
    _c.restore();
    // 앞쪽 다리와 팔
    _sideLeg(legA, bob, false);
    _sideArm(-legA * 1.1, bob, false, run);
  }

  void _sideLeg(double ang, double bob, bool far) {
    _c.save();
    _c.translate(0, -16.5 + bob);
    _c.rotate(ang);
    final dim = far ? 1 : 0;
    final pants = [bottom[0 + dim], bottom[1 + dim], bottom[2 + dim], bottom[3 + dim], bottom[4]];
    final bare = look.bottom != 'pants';
    if (bare) {
      _part(_rr(-2.2, 0, 2.2, 14.4, 1), _skinRamp(), rim: false);
      if (look.bottom == 'shorts') _part(_rr(-2.8, -.5, 2.8, 6, 1.2), pants);
    } else {
      _part(_rr(-2.6, 0, 2.6, 14.4, 1.2), pants);
    }
    final sh = [shoe[0 + dim], shoe[1 + dim], shoe[2 + dim], shoe[3 + dim], shoe[4]];
    final boots = look.shoes == 'boots';
    _part(_rr(-3, boots ? 10 : 13, 5.2, 16.6, 1.6), sh, shadeFrom: .75);
    _c.drawRect(Rect.fromLTRB(-3, 16.6 - _px * 1.4, 5.2, 16.6), _fill(boots ? shoe[4] : const Color(0xffe8e2d8)));
    _c.restore();
  }

  void _sideArm(double ang, double bob, bool far, bool run) {
    _c.save();
    _c.translate(.2, -32.5 + bob);
    _c.rotate(ang * (run ? 1.4 : 1));
    final dim = far ? 1 : 0;
    final cloth = [top[0 + dim], top[1 + dim], top[2 + dim], top[3 + dim], top[4]];
    if (look.top == 'tshirt') {
      _part(_rr(-2.2, -1, 2.2, 5, 1.2), cloth);
      _part(_rr(-1.8, 4.5, 1.8, 14, 1.2), _skinRamp(), rim: false);
    } else {
      _part(_rr(-2.2, -1, 2.2, 13.5, 1.4), cloth);
    }
    _part(_rr(-1.9, 12.4, 1.9, 16.2, 1.6), _skinRamp(), rim: false);
    _c.restore();
  }

  void _sideHead(double bob, double t) {
    final y0 = -61.0 + bob, y1 = -36.0 + bob;
    final sk = _skinRamp();
    _c.drawRect(Rect.fromLTRB(-2, y1 - 1, 2.4, y1 + 2.4), _fill(sk[3]));
    if (look.hair == 'long' || look.hair == 'bob') {
      final back = _rr(-12, y0 + 2, -3, look.hair == 'long' ? y1 + 11 : y1 + 1, 4);
      _c.drawRRect(back, _line);
      _c.drawRRect(back, _fill(hair[3]));
    }
    if (look.hair == 'pony') {
      final tail = _rr(-15, y0 + 7, -9.5, y0 + 22, 2.6);
      _c.drawRRect(tail, _line);
      _c.drawRRect(tail, _fill(hair[3]));
    }
    final face = _rr(-10, y0 + 1, 10.5, y1, 7);
    _part(face, sk, shadeFrom: .9);
    // 코
    _c.drawRect(Rect.fromLTRB(10.2, y0 + 16, 11.6, y0 + 18.6), _fill(sk[2]));
    _c.drawRect(Rect.fromLTRB(10.2, y0 + 18, 11.6, y0 + 18.6), _fill(sk[3]));
    // 눈
    final blink = (t % 3.6) < .14;
    final ey = y0 + 15.2;
    if (blink) {
      _c.drawRect(Rect.fromLTRB(5.2, ey + 1.6, 7.6, ey + 1.6 + _px * 1.2), _fill(const Color(0xff2a1e30)));
    } else {
      _c.drawRect(Rect.fromLTRB(5.4, ey, 7.4, ey + 3.4), _fill(const Color(0xff2a1e30)));
      _c.drawRect(Rect.fromLTWH(6.2, ey + .3, _px * 1.1, _px * 1.1), _fill(const Color(0xffffffff)));
      if (look.face == 'glasses') {
        _c.drawRect(
          Rect.fromLTRB(4, ey - 1.2, 9.4, ey + 4.4),
          Paint()
            ..color = const Color(0xff3a3040)
            ..isAntiAlias = false
            ..style = PaintingStyle.stroke
            ..strokeWidth = _px * 1.1,
        );
      }
    }
    _c.drawRect(Rect.fromLTRB(5, ey + 4.4, 8, ey + 5.8), _fill(const Color(0x66ff7a8a)));
    // 귀
    _part(_rr(-3.2, y0 + 13, 0, y0 + 18.8, 1.4), sk, rim: false);
    // 머리카락
    final p = Path()..addRRect(_rr(-11, y0 - .5, 11, y0 + 9, 8));
    p.addRRect(_rr(-11.2, y0 + 3, -4.4, look.hair == 'buzz' ? y0 + 12 : y0 + 17, 4));
    if (look.hair != 'buzz') {
      p.addPath(
        Path()
          ..moveTo(3, y0 + 3)
          ..lineTo(11.5, y0 + 3)
          ..lineTo(11.5, y0 + 9)
          ..lineTo(9, y0 + 11)
          ..lineTo(7.4, y0 + 8.6)
          ..lineTo(5, y0 + 11.6)
          ..lineTo(3, y0 + 9)
          ..close(),
        Offset.zero,
      );
    }
    if (look.hair == 'spiky') {
      p.addPath(
        Path()
          ..moveTo(-10, y0 + 3)
          ..lineTo(-7, y0 - 4)
          ..lineTo(-3, y0 + 1)
          ..lineTo(1, y0 - 5)
          ..lineTo(5, y0 + 1)
          ..lineTo(9, y0 - 3)
          ..lineTo(11, y0 + 3)
          ..close(),
        Offset.zero,
      );
    }
    _c.drawPath(p, _line);
    _c.drawPath(p, _fill(look.hair == 'buzz' ? hair[3] : hair[2]));
    _c.save();
    _c.clipPath(p, doAntiAlias: false);
    _c.drawRect(Rect.fromLTRB(-12, y0 + 9, 0, y1), _fill(hair[3]));
    _c.drawRect(Rect.fromLTRB(-6, y0 + 2.4, 6, y0 + 2.4 + _px * 1.6), _fill(hair[1]));
    _c.drawRect(Rect.fromLTRB(-3, y0 + 1.4, 3, y0 + 1.4 + _px), _fill(hair[0]));
    _c.restore();
  }

  // ───────── 앉아서 ─────────

  /// 책상에 앉아 타자 치는 뒷모습 (의자 등받이가 아래를 가린다).
  void _seatedBack(double t) {
    final k = (t * 7).floor().isEven;
    final bob = sin(t * 2.2) * .3;
    _arm(-10.8, -7.6, bob - 3 + (k ? -.6 : 0), true);
    _arm(7.6, 10.8, bob - 3 + (k ? 0 : -.6), true);
    _torso(bob, true);
    _head(bob + (k ? 0 : .3), true, false, t);
  }

  /// 앉아서 기타 치기 (앞모습).
  void _guitar(double t) {
    final strum = sin(t * 9);
    _c.drawOval(Rect.fromCenter(center: const Offset(0, 0), width: 24, height: 5), _fill(const Color(0x40100818)));
    // 앉은 다리 (짧게 보인다)
    _part(_rr(-7, -9, -.8, -2.2, 1.6), bottom);
    _part(_rr(.8, -9, 7, -2.2, 1.6), bottom);
    _part(_rr(-7.6, -3.4, -.4, 0, 1.4), shoe);
    _part(_rr(.4, -3.4, 7.6, 0, 1.4), shoe);
    _c.save();
    _c.translate(0, 8);
    _arm(-10.6, -7.4, -2, false);
    _torso(0, false);
    _head(0, false, (t % 4) < .15, t);
    _c.restore();
    // 기타: 몸통은 오른쪽 아래, 넥은 왼쪽 위로
    _c.save();
    _c.translate(1, -15);
    _c.rotate(.42);
    _c.scale(1.25);
    final body = Color(guitarBody);
    final gb = _ramp4(guitarBody);
    final b1 = Rect.fromCenter(center: const Offset(4, 0), width: 13, height: 10);
    final b2 = Rect.fromCenter(center: const Offset(-2.5, 0), width: 9, height: 8);
    _c.drawOval(b1, _line);
    _c.drawOval(b2, _line);
    _c.drawRect(Rect.fromLTRB(-24, -1.3, -4, 1.3), _line);
    _c.drawOval(b1, _fill(body));
    _c.drawOval(b2, _fill(body));
    _c.drawOval(Rect.fromCenter(center: const Offset(5, 1.8), width: 9, height: 4), _fill(gb[3]));
    _c.drawCircle(const Offset(.8, 0), 1.9, _fill(const Color(0xff2a1e1a)));
    _c.drawRect(const Rect.fromLTRB(-24, -1, -3, 1), _fill(const Color(0xff6a4428)));
    _c.drawRect(const Rect.fromLTRB(-28, -1.6, -23.5, 1.6), _fill(const Color(0xff4a2e1c)));
    for (var y = -.7; y <= .8; y += .7) {
      _c.drawRect(Rect.fromLTRB(-24, y, 8, y + _px * .8), _fill(const Color(0xffd8d4c8)));
    }
    _c.drawRect(Rect.fromLTRB(-3, -4.8, -2, -3.8), _fill(gb[0]));
    _c.restore();
    // 줄 튕기는 오른손
    _part(_rr(4 + strum, -16 + strum * 1.4, 7.6 + strum, -12.4 + strum * 1.4, 1.6), _skinRamp(), rim: false);
  }

  /// 베개 위의 잠든 얼굴.
  void _sleeping(double t) {
    _c.save();
    _c.translate(0, 34);
    _c.rotate(-.18);
    _head(sin(t * 1.2) * .3, false, true, t);
    _c.restore();
  }
}

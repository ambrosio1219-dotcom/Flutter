import 'dart:math';
import 'dart:ui';

/// 코인으로 사서 방에 두는 소품. 그림은 코드로 픽셀을 찍어 그린다.
class DecorItem {
  const DecorItem(
    this.id,
    this.name,
    this.price,
    this.blurb,
    this.size, {
    this.wall = false,
    this.home = const Offset(180, 600),
  });
  final String id;
  final String name;
  final int price;
  final String blurb;

  /// 발밑 가운데를 기준으로 한 크기 (가로, 세로).
  final Size size;

  /// 벽에 거는 소품은 옮길 수 없다.
  final bool wall;

  /// 처음 놓이는 자리.
  final Offset home;

  /// 바닥에서 실제로 차지하는 자리 (발밑 쪽 얇은 띠).
  Rect footprintAt(Offset foot) =>
      Rect.fromLTRB(foot.dx - size.width / 2, foot.dy - 8, foot.dx + size.width / 2, foot.dy);

  Rect rectAt(Offset foot) => Rect.fromLTWH(foot.dx - size.width / 2, foot.dy - size.height, size.width, size.height);
}

const decorItems = <DecorItem>[
  DecorItem('books', '책 더미', 6, '언젠가 읽을 책이 쌓여 있어요.', Size(20, 18), home: Offset(232, 330)),
  DecorItem('cactus', '작은 선인장', 8, '물을 자주 안 줘도 되는 친구.', Size(14, 24), home: Offset(300, 520)),
  DecorItem('speaker', '작은 스피커', 12, '음악이 나오면 불빛이 숨을 쉬어요.', Size(14, 18), home: Offset(28, 470)),
  DecorItem('lights', '줄 전구', 15, '벽 위쪽에 노란 불빛을 걸어요.', Size(320, 14), wall: true, home: Offset(180, 20)),
  DecorItem('beanbag', '빈백 쿠션', 20, '푹 꺼지는 자리. 고양이가 좋아해요.', Size(42, 26), home: Offset(210, 580)),
  DecorItem('fishtank', '작은 어항', 30, '물고기 두 마리가 천천히 헤엄쳐요.', Size(38, 40), home: Offset(236, 380)),
  DecorItem('yarn', '털실 공', 10, '고양이 장난감. 쓰다듬을 때 더 좋아해요.', Size(12, 10), home: Offset(250, 520)),
  DecorItem('cattower', '캣타워', 45, '고양이가 높은 곳에서 방을 내려다봐요.', Size(30, 60), home: Offset(110, 516)),
];

DecorItem decorById(String id) => decorItems.firstWhere((d) => d.id == id);

/// 소품 하나를 그린다. foot 은 발밑 가운데, t 는 흐른 시간(초).
void paintDecor(Canvas c, String id, Offset foot, double t, {bool musicOn = false}) {
  final x0 = foot.dx.roundToDouble(), y0 = foot.dy.roundToDouble();
  final p = Paint()..isAntiAlias = false;
  void r(double x, double y, double w, double h, int color) {
    p.color = Color(color);
    c.drawRect(Rect.fromLTWH(x0 + x, y0 + y, w, h), p);
  }

  void shadow(double w) {
    p.color = const Color(0x40000000);
    c.drawOval(Rect.fromCenter(center: Offset(x0, y0 - 1), width: w, height: 5), p);
  }

  switch (id) {
    case 'books':
      shadow(22);
      const cols = [0xff3f6f8f, 0xffc0614d, 0xffd9b45a, 0xff5c8a5a];
      const widths = [20.0, 17.0, 19.0, 15.0];
      const offs = [0.0, 1.0, -1.0, 2.0];
      for (var i = 0; i < 4; i++) {
        final y = -4.0 * (i + 1) - 1;
        r(-widths[i] / 2 + offs[i], y, widths[i], 4, cols[i]);
        r(-widths[i] / 2 + offs[i], y, widths[i], 1, 0x33ffffff);
        r(widths[i] / 2 + offs[i] - 3, y + 1, 2, 2, 0xfff3ead6);
      }
    case 'cactus':
      shadow(14);
      r(-6, -8, 12, 8, 0xffb5654a);
      r(-7, -9, 14, 2, 0xffc9785b);
      r(-6, -2, 12, 2, 0xff97503b);
      r(-3, -22, 6, 13, 0xff4f8a4f);
      r(-2, -23, 4, 1, 0xff4f8a4f);
      r(-2, -21, 1, 10, 0xff6fae66);
      r(-7, -17, 3, 2, 0xff4f8a4f);
      r(-7, -20, 2, 4, 0xff4f8a4f);
      r(4, -15, 3, 2, 0xff4f8a4f);
      r(5, -19, 2, 5, 0xff4f8a4f);
      r(-1, -24, 2, 1, 0xffe58aa6);
    case 'speaker':
      shadow(14);
      r(-7, -18, 14, 18, 0xff2a2833);
      r(-7, -18, 14, 1, 0xff45424f);
      r(-4, -14, 8, 8, 0xff191820);
      r(-2, -12, 4, 4, 0xff3a3846);
      final pulse = musicOn ? (0.5 + 0.5 * sin(t * 6)) : 0.0;
      p.color = Color.lerp(const Color(0xff3c5a66), const Color(0xff8ff0e0), pulse)!;
      c.drawRect(Rect.fromLTWH(x0 - 4, y0 - 4, 8, 1), p);
    case 'lights':
      // 벽 위쪽을 가로지르는 전선과 전구
      p.color = const Color(0xff2a2430);
      for (var i = 0; i < 160; i++) {
        final x = -160.0 + i * 2;
        final sag = 6 * sin((i % 40) / 40 * pi);
        c.drawRect(Rect.fromLTWH(x0 + x, y0 + sag, 2, 1), p);
      }
      for (var i = 0; i < 16; i++) {
        final x = -150.0 + i * 20;
        final sag = 6 * sin(((x + 160) / 2 % 40) / 40 * pi);
        final on = 0.75 + 0.25 * sin(t * 2 + i * 1.7);
        const warm = [0xffffd27a, 0xffffb36b, 0xfffff0a8];
        p.color = Color(warm[i % 3]).withValues(alpha: on);
        c.drawRect(Rect.fromLTWH(x0 + x - 1, y0 + sag + 1, 3, 4), p);
      }
    case 'beanbag':
      shadow(44);
      const body = 0xffd9a24a, dark = 0xffb07f34, light = 0xffecc372;
      r(-18, -16, 36, 14, body);
      r(-20, -12, 40, 10, body);
      r(-14, -20, 28, 4, body);
      r(-20, -4, 40, 3, dark);
      r(-16, -2, 32, 2, dark);
      r(-10, -18, 12, 2, light);
      r(-14, -15, 6, 2, light);
      r(4, -10, 10, 1, dark);
    case 'fishtank':
      shadow(40);
      // 받침대
      r(-19, -10, 38, 10, 0xff7a5236);
      r(-19, -10, 38, 2, 0xff94673f);
      r(-15, -7, 12, 5, 0xff63412a);
      r(3, -7, 12, 5, 0xff63412a);
      // 유리와 물
      r(-18, -38, 36, 28, 0xff9fc6d6);
      r(-17, -33, 34, 22, 0xff3f88a8);
      r(-17, -33, 34, 2, 0xff7ec3d6);
      r(-17, -14, 34, 3, 0xffd8c79a);
      // 물풀
      for (final (dx, h) in [(-12.0, 9.0), (-9.0, 6.0), (10.0, 8.0), (13.0, 5.0)]) {
        final sway = sin(t * 1.5 + dx) > 0 ? 1.0 : 0.0;
        r(dx + sway, -14 - h, 2, h, 0xff4f9a5a);
      }
      // 물고기 두 마리
      for (var k = 0; k < 2; k++) {
        final ph = t * (0.35 + 0.12 * k) + k * 2.1;
        final fx = 11 * sin(ph);
        final fy = -26.0 + k * 6 + sin(ph * 2.3);
        final right = cos(ph) > 0;
        final col = k == 0 ? 0xffff8a4c : 0xfff2e27a;
        r(fx - 2, fy, 5, 3, col);
        r(right ? fx - 4 : fx + 3, fy + 0.0, 2, 3, col);
        r(right ? fx + 2 : fx - 2, fy, 1, 1, 0xff1c1826);
      }
      // 거품
      final b = (t * 8) % 18;
      r(6, -14 - b, 1, 1, 0xccffffff);
      r(8, -10 - ((b + 7) % 18), 1, 1, 0xccffffff);
      // 유리 테두리와 빛
      r(-18, -38, 36, 1, 0xff2e3a44);
      r(-18, -38, 1, 28, 0xff2e3a44);
      r(17, -38, 1, 28, 0xff2e3a44);
      r(-14, -31, 1, 12, 0x55ffffff);
    case 'yarn':
      shadow(12);
      r(-5, -9, 10, 8, 0xffe07a8a);
      r(-6, -7, 12, 4, 0xffe07a8a);
      r(-4, -8, 3, 1, 0xfff2a8b4);
      r(-3, -6, 6, 1, 0xffc45d6e);
      r(-2, -4, 6, 1, 0xffc45d6e);
      final tail = sin(t * 2) > 0 ? 1.0 : 0.0;
      r(5, -2, 4, 1, 0xffe07a8a);
      r(8, -1 + tail, 3, 1, 0xffe07a8a);
    case 'cattower':
      shadow(32);
      const post = 0xffd9c4a0, rope = 0xffc4ab7f, pad = 0xff8e7cc3, padD = 0xff6f5fa3;
      r(-14, -6, 28, 6, pad);
      r(-14, -6, 28, 1, 0xffa697d6);
      r(-3, -40, 6, 34, post);
      for (var k = 0; k < 8; k++) {
        r(-3, -38 + k * 4.0, 6, 1, rope);
      }
      r(-12, -46, 24, 6, pad);
      r(-12, -46, 24, 1, 0xffa697d6);
      r(-12, -41, 24, 1, padD);
      // 위 칸 작은 쿠션과 매달린 공
      r(-9, -52, 18, 6, 0xffe8d2c0);
      r(9, -46, 1, 8, 0xff8a7a66);
      r(8, -38 + (sin(t * 3) * 1).roundToDouble(), 3, 3, 0xfff2c879);
  }
}

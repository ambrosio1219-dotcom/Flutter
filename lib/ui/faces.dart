import 'package:flutter/widgets.dart';

import '../game/people.dart';

/// 사람 얼굴 (16 x 16 픽셀). 머리색·옷색·긴 머리·안경으로 구분한다.
class PersonFace extends StatelessWidget {
  const PersonFace(this.person, {super.key, this.size = 32});
  final Person person;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _FacePainter(person));
}

class _FacePainter extends CustomPainter {
  _FacePainter(this.who);
  final Person who;

  static const _skin = Color(0xfff3cfb1);
  static const _skinD = Color(0xffdfab8b);
  static const _ink = Color(0xff2a2233);
  static const _blush = Color(0xfff2a3a0);

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 16;
    final paint = Paint()..isAntiAlias = false;
    void r(int x0, int y0, int x1, int y1, Color c) {
      paint.color = c;
      canvas.drawRect(Rect.fromLTRB(x0 * u, y0 * u, x1 * u, y1 * u), paint);
    }

    final hair = Color(who.hair);
    final shirt = Color(who.shirt);
    // 긴 머리는 얼굴 뒤로 어깨까지
    if (who.longHair) r(2, 3, 14, 14, hair);
    // 옷
    r(3, 13, 13, 16, shirt);
    r(2, 14, 14, 16, shirt);
    r(6, 13, 10, 14, _skinD);
    // 얼굴
    r(4, 4, 12, 12, _skin);
    r(5, 12, 11, 13, _skin);
    r(11, 5, 12, 12, _skinD);
    // 머리
    r(3, 1, 13, 4, hair);
    r(4, 0, 12, 1, hair);
    r(3, 4, 5, 7, hair);
    r(11, 4, 13, 7, hair);
    r(6, 4, 8, 5, hair);
    // 눈
    r(6, 7, 7, 9, _ink);
    r(9, 7, 10, 9, _ink);
    if (who.glasses) {
      paint.color = _ink;
      paint.style = PaintingStyle.stroke;
      paint.strokeWidth = u * .6;
      canvas.drawRect(Rect.fromLTRB(5.2 * u, 6.4 * u, 7.8 * u, 9.4 * u), paint);
      canvas.drawRect(Rect.fromLTRB(8.2 * u, 6.4 * u, 10.8 * u, 9.4 * u), paint);
      paint.style = PaintingStyle.fill;
    }
    // 볼, 입
    r(5, 9, 6, 10, _blush);
    r(10, 9, 11, 10, _blush);
    r(7, 10, 9, 11, const Color(0xffc77d72));
  }

  @override
  bool shouldRepaint(covariant _FacePainter o) => o.who.id != who.id;
}

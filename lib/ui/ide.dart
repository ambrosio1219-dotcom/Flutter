import 'package:flutter/widgets.dart';

import 'pixel.dart';

/// 모니터 속 화면처럼 보이는 창. 책상에서 하는 모든 공부가 여기서 열린다.
class IdeWindow extends StatelessWidget {
  const IdeWindow({super.key, required this.path, required this.child, required this.onClose, this.closeLabel = '닫기'});
  final String path;
  final Widget child;
  final VoidCallback onClose;
  final String closeLabel;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _IdeFrame(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 22,
              color: Pal.ideLine,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  Container(width: 6, height: 6, color: Pal.coral),
                  const SizedBox(width: 3),
                  Container(width: 6, height: 6, color: Pal.yellow),
                  const SizedBox(width: 3),
                  Container(width: 6, height: 6, color: Pal.green),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      path,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: mono(10, color: Pal.ideDim),
                    ),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onClose,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      child: Text('[ $closeLabel ]', style: mono(10, color: Pal.yellow)),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

class _IdeFrame extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    c.drawRect(Rect.fromLTWH(2, 4, w - 2, h - 2), Paint()..color = const Color(0x66000000));
    c.drawRect(Rect.fromLTWH(0, 0, w - 2, h - 4), Paint()..color = const Color(0xff3a3f52));
    c.drawRect(Rect.fromLTWH(2, 2, w - 6, h - 8), Paint()..color = Pal.ide);
    // 스캔라인
    final line = Paint()..color = const Color(0x08ffffff);
    for (double y = 26; y < h - 8; y += 3) {
      c.drawRect(Rect.fromLTWH(2, y, w - 6, 1), line);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 터미널 말투의 한 줄 버튼.
class TermButton extends StatelessWidget {
  const TermButton(this.label, {super.key, required this.onTap, this.color = Pal.green, this.sub});
  final String label;
  final String? sub;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Pal.ideLine,
          border: Border(left: BorderSide(color: color, width: 3)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: px(12, color: onTap == null ? Pal.ideDim : Pal.ideText, bold: true)),
            ),
            if (sub != null) Text(sub!, style: mono(10, color: Pal.ideDim)),
          ],
        ),
      ),
    );
  }
}

/// 사수 선배가 말하는 줄.
class SeniorSays extends StatelessWidget {
  const SeniorSays(this.text, {super.key, this.cat = false});
  final String text;
  final bool cat;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PixelFace(cat ? catFace : seniorFace, cat ? catColors : seniorColors, scale: 2),
          const SizedBox(width: 6),
          Expanded(
            child: PixelBox(
              fill: cat ? const Color(0xffe8e4f2) : Pal.paper,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              shadow: false,
              child: Text(text, style: px(11)),
            ),
          ),
        ],
      ),
    );
  }
}

/// 코드 한 덩어리.
class CodeBlock extends StatelessWidget {
  const CodeBlock(this.code, {super.key});
  final String code;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      color: const Color(0xff0d1220),
      child: Text(code, style: mono(11, color: Pal.green)),
    );
  }
}

import 'package:flutter/widgets.dart';

/// 이 게임만의 색.
class Pal {
  static const ink = Color(0xff2a2233);
  static const inkSoft = Color(0xff5a5068);
  static const paper = Color(0xfff6eedd);
  static const paperDark = Color(0xffe6d8bd);
  static const note = Color(0xfffbe7a1);
  static const noteDark = Color(0xffe8c96a);
  static const teal = Color(0xff3e8f8a);
  static const tealLight = Color(0xff7cc4b8);
  static const coral = Color(0xffe07a6a);
  static const plum = Color(0xff6b5b95);
  static const sky = Color(0xff9ec3ea);
  static const ide = Color(0xff161c2c);
  static const ideLine = Color(0xff232c44);
  static const ideText = Color(0xffd8dee9);
  static const ideDim = Color(0xff7b86a3);
  static const green = Color(0xff7fd1b9);
  static const yellow = Color(0xfff2c879);
  static const red = Color(0xffe58a9a);
  static const blue = Color(0xff9aa8ff);
}

TextStyle px(double size, {Color color = Pal.ink, bool bold = false, double height = 1.35}) => TextStyle(
      fontFamily: 'Galmuri',
      fontSize: size,
      color: color,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      height: height,
      decoration: TextDecoration.none,
    );

TextStyle mono(double size, {Color color = Pal.ideText, double height = 1.45}) => TextStyle(
      fontFamily: 'GalmuriMono',
      fontSize: size,
      color: color,
      height: height,
      decoration: TextDecoration.none,
    );

/// 픽셀 테두리 상자. 모서리 한 칸을 비워 둥근 느낌을 낸다.
class PixelBox extends StatelessWidget {
  const PixelBox({
    super.key,
    required this.child,
    this.fill = Pal.paper,
    this.border = Pal.ink,
    this.shade,
    this.padding = const EdgeInsets.all(8),
    this.shadow = true,
  });
  final Widget child;
  final Color fill;
  final Color border;
  final Color? shade;
  final EdgeInsets padding;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BoxPainter(fill, border, shade ?? Color.lerp(fill, const Color(0xff000000), .12)!, shadow),
      child: Padding(padding: padding + const EdgeInsets.fromLTRB(2, 2, 2, 4), child: child),
    );
  }
}

class _BoxPainter extends CustomPainter {
  _BoxPainter(this.fill, this.border, this.shade, this.shadow);
  final Color fill, border, shade;
  final bool shadow;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width.floorToDouble(), h = s.height.floorToDouble();
    final b = Paint()..color = border;
    if (shadow) {
      final sh = Paint()..color = const Color(0x40000000);
      c.drawRect(Rect.fromLTWH(3, h - 1, w - 4, 2), sh);
      c.drawRect(Rect.fromLTWH(w - 1, 3, 2, h - 3), sh);
    }
    // 테두리 (모서리 한 칸 비우기)
    c.drawRect(Rect.fromLTWH(2, 0, w - 4, 2), b);
    c.drawRect(Rect.fromLTWH(2, h - 2, w - 4, 2), b);
    c.drawRect(Rect.fromLTWH(0, 2, 2, h - 4), b);
    c.drawRect(Rect.fromLTWH(w - 2, 2, 2, h - 4), b);
    c.drawRect(Rect.fromLTWH(2, 2, w - 4, h - 4), Paint()..color = fill);
    // 아래쪽 그림자 띠와 위쪽 밝은 선
    c.drawRect(Rect.fromLTWH(2, h - 4, w - 4, 2), Paint()..color = shade);
    c.drawRect(Rect.fromLTWH(2, 2, w - 4, 1), Paint()..color = Color.lerp(fill, const Color(0xffffffff), .35)!);
  }

  @override
  bool shouldRepaint(covariant _BoxPainter o) => o.fill != fill || o.border != border;
}

/// 누르면 한 칸 내려앉는 픽셀 버튼.
class PixelButton extends StatefulWidget {
  const PixelButton({
    super.key,
    required this.label,
    required this.onTap,
    this.fill = Pal.note,
    this.color = Pal.ink,
    this.size = 12,
    this.icon,
    this.expand = false,
  });
  final String label;
  final VoidCallback? onTap;
  final Color fill;
  final Color color;
  final double size;
  final String? icon;
  final bool expand;

  @override
  State<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<PixelButton> {
  bool down = false;

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onTap == null;
    final text = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[Text(widget.icon!, style: px(widget.size)), const SizedBox(width: 4)],
        Flexible(
          child: Text(widget.label,
              textAlign: TextAlign.center,
              style: px(widget.size, color: disabled ? Pal.inkSoft : widget.color, bold: true)),
        ),
      ],
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: disabled ? null : (_) => setState(() => down = true),
      onTapCancel: () => setState(() => down = false),
      onTapUp: disabled ? null : (_) => setState(() => down = false),
      onTap: widget.onTap,
      child: Transform.translate(
        offset: Offset(0, down ? 2 : 0),
        child: PixelBox(
          fill: disabled ? const Color(0xffd8d2c6) : widget.fill,
          shadow: !down,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: text,
        ),
      ),
    );
  }
}

/// 작은 픽셀 얼굴 (사수 선배, 고양이). 문자 지도로 그린다.
class PixelFace extends StatelessWidget {
  const PixelFace(this.rows, this.colors, {super.key, this.scale = 2});
  final List<String> rows;
  final Map<String, Color> colors;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: rows.first.length * scale,
      height: rows.length * scale,
      child: CustomPaint(painter: _FacePainter(rows, colors, scale)),
    );
  }
}

class _FacePainter extends CustomPainter {
  _FacePainter(this.rows, this.colors, this.scale);
  final List<String> rows;
  final Map<String, Color> colors;
  final double scale;

  @override
  void paint(Canvas c, Size s) {
    for (var y = 0; y < rows.length; y++) {
      for (var x = 0; x < rows[y].length; x++) {
        final col = colors[rows[y][x]];
        if (col == null) continue;
        c.drawRect(Rect.fromLTWH(x * scale, y * scale, scale, scale), Paint()..color = col);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 사수 선배 얼굴.
const seniorFace = [
  '...kkkkkk...',
  '..kkkkkkkk..',
  '.kkkkkkkkkk.',
  '.kkssssssskk',
  'kkssssssssk.',
  'kksoossoosk.',
  'kksoossoosk.',
  '.kssssssssk.',
  '.kspssssps..',
  '..ssmmmmss..',
  '...ssssss...',
  '..gggggggg..',
  '.gggggggggg.',
];
const seniorColors = {
  'k': Color(0xff4a3a2c),
  's': Color(0xfff1c9a5),
  'o': Color(0xff2a2233),
  'p': Color(0xffe89a95),
  'm': Color(0xffb5544f),
  'g': Color(0xff6ba37c),
};

/// 고양이 얼굴.
const catFace = [
  '.k........k.',
  '.kk......kk.',
  '.kpk....kpk.',
  '.kkkkkkkkkk.',
  'kkkkkkkkkkkk',
  'kkyykkkkyykk',
  'kkyokkkkoykk',
  'kkkkkwwkkkkk',
  'kkkkwpwwkkkk',
  '.kkkwwwwkkk.',
  '..kkkkkkkk..',
];
const catColors = {
  'k': Color(0xff4b4a5c),
  'p': Color(0xffe8a0a8),
  'y': Color(0xfff2d36b),
  'o': Color(0xff1d1b26),
  'w': Color(0xfff3eee6),
};

import 'package:material_ui/material_ui.dart';

import '../../game/components/hero_art.dart';
import '../models/skin.dart';

/// 메뉴 화면에서 주인공을 그려 보여준다. 가볍게 제자리 뛰기.
class HeroPreview extends StatefulWidget {
  const HeroPreview({super.key, required this.skin, this.size = 80, this.animate = true});
  final Skin skin;
  final double size;
  final bool animate;

  @override
  State<HeroPreview> createState() => _HeroPreviewState();
}

class _HeroPreviewState extends State<HeroPreview> with SingleTickerProviderStateMixin {
  late final AnimationController _ticker =
      AnimationController(vsync: this, duration: const Duration(seconds: 1));

  @override
  void initState() {
    super.initState();
    if (widget.animate) _ticker.repeat();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size * 40 / 56,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _ticker,
        builder: (context, _) => CustomPaint(
          painter: _HeroPainter(widget.skin, _ticker.value),
        ),
      ),
    );
  }
}

class _HeroPainter extends CustomPainter {
  _HeroPainter(this.skin, this.t);
  final Skin skin;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 40, size.height / 56);
    paintHero(canvas, skin, t: t * 2);
  }

  @override
  bool shouldRepaint(_HeroPainter old) => old.t != t || old.skin.id != skin.id;
}

import 'package:flutter/widgets.dart';

import 'pixel.dart';

/// 화면 왼쪽 아래의 가상 조이스틱. 엄지로 끌면 그쪽으로 걷는다.
///
/// [onChange]는 화면 방향의 벡터(길이 0~1)를 준다. 손을 떼면 0.
class Joystick extends StatefulWidget {
  const Joystick({super.key, required this.onChange, this.size = 104});

  final ValueChanged<Offset> onChange;
  final double size;

  @override
  State<Joystick> createState() => JoystickState();
}

class JoystickState extends State<Joystick> {
  Offset knob = Offset.zero; // 가운데에서 떨어진 정도 (-1 ~ 1)
  int? _pointer;

  double get _r => widget.size / 2;

  void _set(Offset local) {
    var v = (local - Offset(_r, _r)) / (_r * .78);
    if (v.distance > 1) v = v / v.distance;
    setState(() => knob = v);
    widget.onChange(v);
  }

  void _release() {
    _pointer = null;
    setState(() => knob = Offset.zero);
    widget.onChange(Offset.zero);
  }

  @override
  void dispose() {
    widget.onChange(Offset.zero);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return Semantics(
      label: '이동 조이스틱',
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) {
          if (_pointer != null) return;
          _pointer = e.pointer;
          _set(e.localPosition);
        },
        onPointerMove: (e) {
          if (e.pointer == _pointer) _set(e.localPosition);
        },
        onPointerUp: (e) {
          if (e.pointer == _pointer) _release();
        },
        onPointerCancel: (e) {
          if (e.pointer == _pointer) _release();
        },
        child: SizedBox(
          width: s,
          height: s,
          child: CustomPaint(painter: _StickPainter(knob, active: _pointer != null)),
        ),
      ),
    );
  }
}

class _StickPainter extends CustomPainter {
  _StickPainter(this.knob, {required this.active});
  final Offset knob;
  final bool active;

  @override
  void paint(Canvas c, Size size) {
    final r = size.width / 2;
    final center = Offset(r, r);
    final px = Paint()..isAntiAlias = false;
    c.drawCircle(center, r - 2, px..color = Pal.ink.withValues(alpha: active ? .45 : .3));
    c.drawCircle(
      center,
      r - 2,
      Paint()
        ..isAntiAlias = false
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Pal.paper.withValues(alpha: active ? .6 : .35),
    );
    // 비스듬한 방의 네 방향 표시
    for (final d in const [Offset(.87, .5), Offset(-.87, .5), Offset(.87, -.5), Offset(-.87, -.5)]) {
      c.drawRect(
        Rect.fromCenter(center: center + d * (r - 10), width: 3, height: 3),
        px..color = Pal.paper.withValues(alpha: .4),
      );
    }
    final k = center + knob * (r * .78);
    c.drawCircle(
      k,
      r * .36,
      Paint()
        ..isAntiAlias = false
        ..color = Pal.paper.withValues(alpha: active ? .9 : .7),
    );
    c.drawCircle(
      k,
      r * .36,
      Paint()
        ..isAntiAlias = false
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Pal.inkSoft,
    );
  }

  @override
  bool shouldRepaint(_StickPainter old) => old.knob != knob || old.active != active;
}

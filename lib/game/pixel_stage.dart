import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// 장면을 촘촘한 픽셀 판에 먼저 그리고, 흐림 없이(가장 가까운 픽셀로) 화면 크기로 키운다.
/// 픽셀 하나가 화면에서 2px쯤 되게 해서, 픽셀이 또렷하면서도 아주 곱게 보인다.
class PixelStagePainter extends CustomPainter {
  PixelStagePainter(this.inner, this.density, {required Listenable repaint}) : super(repaint: repaint);

  /// 실제로 장면을 그리는 화가.
  final CustomPainter inner;

  /// 가상 좌표 1당 픽셀 판의 픽셀 수.
  final double density;

  static ui.Image? _dither;

  /// 4x4 바이어 무늬: 그라데이션이 픽셀 단위 점묘로 보이게 아주 살짝 얹는다.
  static ui.Image _ditherImage() {
    final cached = _dither;
    if (cached != null) return cached;
    const bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    for (var i = 0; i < 16; i++) {
      final v = bayer[i] / 15;
      c.drawRect(
        Rect.fromLTWH((i % 4).toDouble(), (i ~/ 4).toDouble(), 1, 1),
        Paint()..color = Color.fromRGBO((v * 255).round(), (v * 255).round(), (v * 255).round(), 1),
      );
    }
    final pic = rec.endRecording();
    final img = pic.toImageSync(4, 4);
    pic.dispose();
    return _dither = img;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final gw = (size.width * density).round().clamp(1, 4096);
    final gh = (size.height * density).round().clamp(1, 4096);
    final rec = ui.PictureRecorder();
    final cc = Canvas(rec);
    inner.paint(cc, Size(gw.toDouble(), gh.toDouble()));
    // 점묘: 밝은 곳과 어두운 곳의 경계가 픽셀 무늬로 섞인다
    cc.drawRect(
      Rect.fromLTWH(0, 0, gw.toDouble(), gh.toDouble()),
      Paint()
        ..blendMode = BlendMode.overlay
        ..color = const Color(0x14ffffff)
        ..shader = ImageShader(_ditherImage(), TileMode.repeated, TileMode.repeated, Matrix4.identity().storage)
        ..filterQuality = FilterQuality.none,
    );
    final pic = rec.endRecording();
    final img = pic.toImageSync(gw, gh);
    pic.dispose();
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, gw.toDouble(), gh.toDouble()),
      Offset.zero & size,
      Paint()
        ..filterQuality = FilterQuality.none
        ..isAntiAlias = false,
    );
    img.dispose();
  }

  @override
  bool shouldRepaint(covariant PixelStagePainter old) => true;
}

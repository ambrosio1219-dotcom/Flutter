// 방 한 장면을 그리는 데 드는 시간 (Dart 쪽). 고화질과 예전 그림을 비교한다.
// flutter test tool/bench/paint_bench_test.dart
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/game/assets.dart';
import 'package:dev_life/game/iso_painter.dart';
import 'package:dev_life/game/scene_painter.dart';
import 'package:dev_life/game/world.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('paint cost', () async {
    final art = await GameArt.load();
    final world = World();
    final frame = ValueNotifier(0);
    for (final hd in [false, true]) {
      IsoPen.hd = hd;
      final painter = ScenePainter(art: art, world: world, minute: () => 14 * 60.0, repaint: frame);
      for (var i = 0; i < 30; i++) {
        final r = ui.PictureRecorder();
        painter.paint(Canvas(r), const Size(1440, 720));
        r.endRecording().dispose();
      }
      final sw = Stopwatch()..start();
      const n = 300;
      for (var i = 0; i < n; i++) {
        world.update(1 / 60);
        final r = ui.PictureRecorder();
        painter.paint(Canvas(r), const Size(1440, 720));
        r.endRecording().dispose();
      }
      // ignore: avoid_print
      print('hd=$hd  ${(sw.elapsedMicroseconds / n / 1000).toStringAsFixed(2)} ms/frame');
    }
  });
}

// 고운 픽셀 주인공 모음 그림: 방향·동작·걸음 단계.
// flutter test tool/shots/hero_shot_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/game/hero_painter.dart';
import 'package:dev_life/game/layout.dart';
import 'package:dev_life/model/look.dart';

Future<void> sheet(String name, Look look) async {
  const cell = 70.0, density = 2.0, up = 3;
  final rows = <List<(Facing, HeroAct, double)>>[
    [for (var i = 0; i < 8; i++) (Facing.right, HeroAct.walk, i * .5)],
    [for (var i = 0; i < 8; i++) (Facing.front, HeroAct.walk, i * .5)],
    [for (var i = 0; i < 8; i++) (Facing.back, HeroAct.walk, i * .5)],
    [for (var i = 0; i < 8; i++) (Facing.right, HeroAct.run, i * .5)],
    [
      (Facing.front, HeroAct.stand, 0),
      (Facing.back, HeroAct.stand, 0),
      (Facing.left, HeroAct.stand, 0),
      (Facing.back, HeroAct.type, 0),
      (Facing.front, HeroAct.guitar, 0),
      (Facing.front, HeroAct.sleep, 0),
      (Facing.back, HeroAct.reach, 0),
      (Facing.front, HeroAct.stand, 1),
    ],
  ];
  final w = (cell * 8 * density).round(), h = (cell * rows.length * density).round();
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  c.drawRect(Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), Paint()..color = const Color(0xff4a3e5a));
  c.scale(density);
  final hero = HeroPainter(look);
  for (var r = 0; r < rows.length; r++) {
    for (var i = 0; i < rows[r].length; i++) {
      final (f, a, ph) = rows[r][i];
      hero.paint(
        c,
        Offset(i * cell + cell / 2, r * cell + cell - 4),
        facing: f,
        act: a,
        phase: ph,
        t: i * .3,
        onePx: 1 / density,
        blink: a == HeroAct.stand && ph == 1,
      );
    }
  }
  final img = rec.endRecording().toImageSync(w, h);
  final big = ui.PictureRecorder();
  Canvas(big).drawImageRect(
    img,
    Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
    Rect.fromLTWH(0, 0, w * up.toDouble(), h * up.toDouble()),
    Paint()..filterQuality = FilterQuality.none,
  );
  final out = big.endRecording().toImageSync(w * up, h * up);
  final data = await out.toByteData(format: ui.ImageByteFormat.png);
  File('/tmp/shots/$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  testWidgets('hero sheets', (tester) async {
    await tester.runAsync(() async {
      await sheet('hero_default', Look());
      await sheet('hero_f', Look.forGender('f'));
      await sheet(
        'hero_mix',
        Look(
          hair: 'spiky',
          hairColor: 3,
          face: 'glasses',
          top: 'shirt',
          topColor: 6,
          bottom: 'shorts',
          shoes: 'boots',
          skin: 3,
        ),
      );
      await sheet(
        'hero_long',
        Look(
          gender: 'f',
          hair: 'long',
          hairColor: 4,
          face: 'smile',
          top: 'tshirt',
          topColor: 1,
          bottom: 'skirt',
          shoes: 'sandals',
        ),
      );
    });
  });
}

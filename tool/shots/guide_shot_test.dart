// ignore_for_file: invalid_use_of_visible_for_testing_member
// 새 게임 인트로와 초반 알림 가이드 화면 사진.
// flutter test tool/shots/guide_shot_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/game/game_screen.dart';
import 'package:dev_life/game/iso.dart';
import 'package:dev_life/game/town.dart';
import 'package:dev_life/game/layout.dart';
import 'package:dev_life/game/people.dart';
import 'package:dev_life/model/progress.dart';
import 'package:dev_life/ui/ide.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> loadFonts() async {
  final g = FontLoader('Galmuri')
    ..addFont(rootBundle.load('assets/fonts/Galmuri11.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Galmuri11-Bold.ttf'));
  await g.load();
  final m = FontLoader('GalmuriMono')..addFont(rootBundle.load('assets/fonts/GalmuriMono11.ttf'));
  await m.load();
}

Future<void> shoot(WidgetTester tester, GlobalKey key, String name) async {
  await tester.runAsync(() async {
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 2);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    File('/tmp/shots/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('intro and guide screenshots', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(loadFonts);
    tester.view.physicalSize = const Size(1440, 720);
    tester.view.devicePixelRatio = 2;
    final key = GlobalKey();
    final p = Progress()
      ..poorStart = true
      ..money = 10
      ..food = 3
      ..guideStep = 0
      ..hunger = 45
      ..hygiene = 35
      ..minute = 8 * 60;
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xff000000),
        textStyle: const TextStyle(fontFamily: 'Galmuri'),
        pageRouteBuilder: <T>(s, b) => PageRouteBuilder<T>(settings: s, pageBuilder: (c, _, _) => b(c)),
        home: RepaintBoundary(
          key: key,
          child: GameScreen(audio: false, persist: false, initial: p),
        ),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    final state = tester.state<GameScreenState>(find.byType(GameScreen));
    Future<void> wait(double sec) async {
      for (var i = 0; i < sec * 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> next() async {
      await tester.tapAt(const Offset(360, 180));
      await wait(1.2);
    }

    await tester.tap(find.text('이어하기'));
    await wait(1.5);
    expect(state.introStep, 0);
    await shoot(tester, key, 'intro_0_alarm');
    await next();
    await shoot(tester, key, 'intro_1_blink');
    await next();
    await shoot(tester, key, 'intro_2_ceiling');
    await next();
    await shoot(tester, key, 'intro_3_laptop');
    await next();
    await wait(.6);
    await shoot(tester, key, 'intro_4_dev');
    await next();
    await next();
    expect(state.introStep, -1);
    await wait(3);
    expect(find.text('몸이 찌뿌둥해요'), findsOneWidget);
    await shoot(tester, key, 'guide_1_card');
    // 걷기
    state.world.walkTo(Iso.center(5, 4));
    await wait(4);
    expect(p.guideStep, 1);
    await wait(4);
    await shoot(tester, key, 'guide_2_run');
    // 뛰기 켜고 걷기
    await tester.tap(find.text('뛰기'));
    state.world.walkTo(Iso.center(2, 6));
    await wait(3);
    expect(p.guideStep, 2);
    await tester.tap(find.text('뛰는 중'));
    await wait(4);
    await tester.tap(find.text('머리가 까치집이에요'));
    await wait(.5);
    await shoot(tester, key, 'guide_3_wash_arrow');
    await tester.pumpWidget(const SizedBox());
  });
}

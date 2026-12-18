// ignore_for_file: invalid_use_of_visible_for_testing_member
// 화면 사진을 찍는 도구. flutter test tool/shots/shot_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hero_dash/game/game_screen.dart';
import 'package:hero_dash/model/progress.dart';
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
  testWidgets('screenshots', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(loadFonts);
    tester.view.physicalSize = const Size(720, 1440);
    tester.view.devicePixelRatio = 2;
    final key = GlobalKey();
    final minute = int.tryParse(Platform.environment['SHOT_MINUTE'] ?? '') ;
    final p = Progress();
    if (minute != null) {
      p.minute = minute;
      p.seenIntro = true;
    }
    await tester.pumpWidget(WidgetsApp(
      color: const Color(0xff000000),
      textStyle: const TextStyle(fontFamily: 'Galmuri'),
      pageRouteBuilder: <T>(s, b) => PageRouteBuilder<T>(settings: s, pageBuilder: (c, _, _) => b(c)),
      home: RepaintBoundary(key: key, child: GameScreen(audio: false, persist: false, initial: p)),
    ));
    // 그림 읽기 기다리기
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(seconds: 2));
    await shoot(tester, key, 'title');
    final state = tester.state<GameScreenState>(find.byType(GameScreen));
    Future<void> wait(double sec) async {
      for (var i = 0; i < sec * 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.tapAt(const Offset(180, 600));
    await wait(1);
    await shoot(tester, key, 'started');
    await tester.tapAt(const Offset(182, 436));
    await wait(5);
    await shoot(tester, key, 'cat_menu');
    await tester.tap(find.text('▶ 쓰다듬기'));
    await wait(.6);
    await shoot(tester, key, 'cat_pet');
    await wait(4);
    await tester.tapAt(const Offset(110, 200));
    await wait(6);
    await shoot(tester, key, 'desk');
    await tester.tap(find.textContaining('마지막 점수').first);
    await wait(1);
    await tester.tap(find.text('last = scores[3]'));
    await wait(.5);
    await tester.tap(find.text('민지 선배에게 물어보기'));
    await wait(.5);
    await shoot(tester, key, 'bug');
    await tester.tap(find.text('last = scores[-1]'));
    await wait(.5);
    await shoot(tester, key, 'bug_done');
    await tester.tap(find.text('[ 뒤로 ]'));
    await wait(.5);
    await tester.tap(find.text('팀원 명단').hitTestable().evaluate().isEmpty ? find.byType(GameScreen) : find.text('팀원 명단'));
    await wait(.5);
    state.openProblemForTest('sql_join');
    await wait(.5);
    await tester.tap(find.text('bugs.id').last);
    await tester.tap(find.text('devs.name').last);
    await tester.tap(find.text('bugs').first);
    await wait(.3);
    await shoot(tester, key, 'sql');
    state.closePanelForTest();
    await wait(2);
    await tester.tapAt(const Offset(222, 250));
    await wait(4);
    await tester.tap(find.textContaining('기타 치기'));
    await wait(1.5);
    await shoot(tester, key, 'guitar');
    await wait(6);
    await tester.tapAt(const Offset(300, 90));
    await wait(4);
    await shoot(tester, key, 'notebook');
    p.money = 100;
    await tester.tap(find.text('꾸미기'));
    await wait(.5);
    await shoot(tester, key, 'shop');
    await tester.tap(find.text('30코인'));
    await wait(1);
    await shoot(tester, key, 'decorating');
    final gesture = await tester.startGesture(const Offset(236, 370));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(-10, 12));
      await tester.pump(const Duration(milliseconds: 30));
    }
    await gesture.up();
    await wait(.3);
    await tester.tap(find.text('다 했어요'));
    await wait(1);
    await tester.tapAt(const Offset(300, 90));
    await wait(4);
    await tester.tap(find.text('꾸미기'));
    await wait(.3);
    await tester.tap(find.text('15코인'));
    await wait(1);
    await tester.tapAt(const Offset(300, 90));
    await wait(4);
    await tester.tap(find.text('꾸미기'));
    await wait(.3);
    await tester.tap(find.text('20코인'));
    await wait(.5);
    await tester.tap(find.text('다 했어요'));
    await wait(3);
    await shoot(tester, key, 'decorated');
    expect(p.decor.keys, containsAll(['fishtank', 'lights', 'beanbag']));
    expect(p.decor['fishtank']!.dy, greaterThan(450));
    state.endDayForTest();
    await wait(1.5);
    await shoot(tester, key, 'summary');
    expect(state.mounted, isTrue);
    await tester.pumpWidget(const SizedBox());
  });
}

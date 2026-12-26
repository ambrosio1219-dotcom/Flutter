// ignore_for_file: invalid_use_of_visible_for_testing_member
// 시작 화면과 캐릭터 만들기 화면 사진.
// flutter test tool/shots/creator_shot_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/game/game_screen.dart';
import 'package:dev_life/game/layout.dart';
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
  testWidgets('creator screenshots', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(loadFonts);
    tester.view.physicalSize = const Size(1440, 720);
    tester.view.devicePixelRatio = 2;
    final key = GlobalKey();
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xff000000),
        textStyle: const TextStyle(fontFamily: 'Galmuri'),
        pageRouteBuilder: <T>(s, b) => PageRouteBuilder<T>(settings: s, pageBuilder: (c, _, _) => b(c)),
        home: RepaintBoundary(key: key, child: const GameScreen(audio: false, persist: false)),
      ),
    );
    Future<void> settle([int n = 20]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 60));
      }
    }

    await settle();
    for (var i = 0; i < 200 && find.text('새 게임').evaluate().isEmpty; i++) {
      await settle(1);
    }
    final state = tester.state<GameScreenState>(find.byType(GameScreen));
    await shoot(tester, key, 'cr_title');
    expect(find.text('저장된 게임이 없어요'), findsOneWidget);
    await tester.tap(find.text('설정'));
    await settle(5);
    await tester.scrollUntilVisible(find.text('개발자 소개'), 60, scrollable: find.byType(Scrollable).last);
    await settle(2);
    await tester.tap(find.text('개발자 소개'));
    await settle(5);
    await shoot(tester, key, 'cr_about');
    await tester.scrollUntilVisible(find.text('돌아가기'), 60, scrollable: find.byType(Scrollable).last);
    await settle(2);
    await tester.tap(find.text('돌아가기'));
    await tester.pump();
    await tester.tap(find.text('닫기'));
    await settle(5);
    await tester.tap(find.text('새 게임'));
    await settle(8);
    await shoot(tester, key, 'cr_creator');
    await tester.tap(find.text('여자'));
    await settle(4);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('▶').at(0)); // 미리보기 돌리기
      await settle(3);
    }
    await tester.tap(find.text('▶').at(1)); // 머리: 단발 → 긴 생머리
    await settle(4);
    await shoot(tester, key, 'cr_creator_f');
    await tester.ensureVisible(find.textContaining('사교적'));
    await tester.tap(find.textContaining('사교적'));
    await settle(4);
    await shoot(tester, key, 'cr_creator_trait');
    await tester.tap(find.text('이 모습으로 시작'));
    for (var i = 0; i < 80 && !state.started; i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await settle(10);
    expect(state.p.look.hair, 'long');
    expect(state.p.trait, 'social');
    await shoot(tester, key, 'cr_room_night');
    // 걷는 모습과 커피 머신 앞 손
    await tester.tapAt(state.world.cam.toScreen(hotspotById('cat')!.tap.center));
    await settle(6);
    await shoot(tester, key, 'cr_walk');
    state.clock = 10 * 60.0;
    await tester.tapAt(state.world.cam.toScreen(hotspotById('coffee')!.tap.center));
    for (var i = 0; i < 120 && state.world.povAlpha < .99; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await settle(6);
    await shoot(tester, key, 'cr_pov_coffee');
    await tester.pumpWidget(const SizedBox());
  });
}

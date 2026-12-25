// ignore_for_file: invalid_use_of_visible_for_testing_member
// 3단계 화면 사진: 집 밖 장소, 친구 앱, 팀플 앱, 이야기 카드.
// flutter test tool/shots/outside_shot_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/game/game_screen.dart';
import 'package:dev_life/game/iso.dart';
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
  testWidgets('outside screenshots', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(loadFonts);
    tester.view.physicalSize = const Size(720, 1440);
    tester.view.devicePixelRatio = 2;
    final key = GlobalKey();
    final p = Progress()
      ..day = 3
      ..money = 60
      ..seenIntro = true
      ..minute = 10 * 60;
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

    Future<void> tapText(String text) async {
      final f = find.text(text);
      if (f.evaluate().isEmpty) {
        final list = find.descendant(of: find.byType(IdeWindow), matching: find.byType(Scrollable)).first;
        await tester.scrollUntilVisible(f, 80, scrollable: list);
        await tester.pump();
      }
      await tester.ensureVisible(f.first);
      await tester.pump();
      await tester.tap(f.first, warnIfMissed: false);
    }

    Future<void> room(Offset at) => tester.tapAt(state.world.cam.toScreen(at));
    Future<void> toDoor() async {
      // 문이 화면 밖이면 먼저 문 쪽으로 걸어간다 (시점이 사람을 따라간다).
      await room(Iso.center(1, 6));
      await wait(3);
      await room(hotspotById('door')!.tap.center);
      for (var i = 0; i < 150 && find.textContaining('가기 ·').evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await wait(.5);
    }

    Future<void> dismiss() async {
      while (find.text('▶ 고마워').evaluate().isNotEmpty) {
        await tester.tap(find.text('▶ 고마워'));
        await wait(.3);
        await tester.tap(find.text('좋아요'));
        await wait(.4);
      }
    }

    Future<void> goTo(String placeName) async {
      state.clock = 10 * 60.0;
      await toDoor();
      await tester.tap(find.textContaining('$placeName 가기'));
      await wait(2.5);
    }

    await tester.tap(find.text('이어하기'));
    await wait(1);
    // 현관 메뉴
    await toDoor();
    await shoot(tester, key, 'out_door_menu');
    await tester.tap(find.textContaining('학교 실습실 가기'));
    await wait(2.5);
    await shoot(tester, key, 'out_school');
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('▶ 동기 만나기'));
      await wait(.3);
    }
    expect(metPeers(p), hasLength(4));
    await shoot(tester, key, 'out_school_met');
    await tester.tap(find.textContaining('집으로 돌아가기'));
    await wait(1.5);
    // 카페 (민지 선배가 오는 날)
    await goTo('빗소리 카페');
    await tester.tap(find.text('▶ 민지 선배와 커피'));
    await wait(.5);
    await shoot(tester, key, 'out_cafe');
    await tester.tap(find.textContaining('집으로 돌아가기'));
    await wait(1.5);
    await shoot(tester, key, 'out_story_minji');
    await dismiss();
    // 회사 (선배 추천으로 열림)
    p.flags.add('referral');
    await goTo('선배네 회사');
    await tester.tap(find.text('▶ 인턴 근무'));
    await wait(.5);
    await shoot(tester, key, 'out_office');
    await tester.tap(find.textContaining('집으로 돌아가기'));
    await wait(1.5);
    // 모니터: 친구, 팀플
    state.clock = 13 * 60.0;
    await room(Iso.center(2, 4));
    await wait(3);
    await room(hotspotById('desk')!.tap.center);
    for (var i = 0; i < 200 && find.text('학습 나무').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await wait(.5);
    tester.view.physicalSize = const Size(1600, 900);
    await wait(.6);
    await shoot(tester, key, 'out_mon_desktop');
    await tester.tap(find.text('친구'));
    await wait(.5);
    await tester.tap(find.textContaining('준호').first);
    await wait(.3);
    p.bonds['junho'] = 12;
    await tester.tap(find.text('요즘 어때?'));
    await wait(.5);
    await shoot(tester, key, 'out_mon_friends');
    await tester.tap(find.text('[ 닫기 ]'));
    await wait(.4);
    await tester.tap(find.text('팀플'));
    await wait(.5);
    await tester.tap(find.text('부르기').first);
    await wait(.2);
    await tester.tap(find.text('부르기').first);
    await wait(.2);
    await shoot(tester, key, 'out_mon_team_setup');
    await tapText('팀 꾸리고 시작하기');
    await wait(.5);
    await tapText('1시간 팀 작업하기 (컨디션 -7)');
    await wait(.5);
    await shoot(tester, key, 'out_mon_team_run');
    expect(p.team, isNotNull);
    state.closePanelForTest();
    tester.view.physicalSize = const Size(720, 1440);
    await wait(1.5);
    await shoot(tester, key, 'out_story');
    expect(find.textContaining('백엔드 스터디'), findsOneWidget);
    await tester.tap(find.text('▶ 고마워'));
    await wait(.4);
    await tester.tap(find.text('좋아요'));
    await wait(.5);
    // 발표 날 아침
    p.day = p.team!.startDay + 5;
    state.endDayForTest();
    await wait(1.5);
    await tester.tap(find.text('내일 아침 8시에 일어나기'));
    await wait(1);
    await shoot(tester, key, 'out_team_day');
    await tester.tap(find.text('▶ 발표하러 가기'));
    await wait(.5);
    await shoot(tester, key, 'out_team_result');
    expect(p.teamResults, isNotEmpty);
    await tester.pumpWidget(const SizedBox());
  });
}

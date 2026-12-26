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
  testWidgets('outside screenshots', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(loadFonts);
    tester.view.physicalSize = const Size(1440, 720);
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
    for (var i = 0; i < 200 && find.text('새 게임').evaluate().isEmpty; i++) {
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
      for (var i = 0; i < 150 && find.textContaining('밖으로 나가기').evaluate().isEmpty; i++) {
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

    /// 동네에서 건물까지 걸어간다 (건물을 누른 것처럼).
    Future<void> walkToSpot(String id) async {
      final spot = townSpots().firstWhere((x) => x.id == id);
      state.town!.walkTo(spot.stand, spot: id);
      for (var i = 0; i < 900 && state.town != null && state.town!.walking; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await wait(1.2);
    }

    Future<void> goTo(String id) async {
      state.clock = 10 * 60.0;
      await walkToSpot(id);
    }

    await tester.tap(find.text('이어하기'));
    await wait(1);
    // 현관 메뉴에서 동네로
    await toDoor();
    await shoot(tester, key, 'out_door_menu');
    await tester.tap(find.textContaining('밖으로 나가기'));
    await wait(3);
    await shoot(tester, key, 'out_town');
    state.clock = 21 * 60.0;
    await wait(.5);
    await shoot(tester, key, 'out_town_night');

    /// 건물 안: 가구 앞까지 걸어가 할 일을 한다.
    Future<void> useProp(String id) async {
      await dismiss();
      await walkToSpot(id);
      await wait(.4);
    }

    Future<void> leave() async {
      await dismiss();
      await walkToSpot('exit');
      await wait(1.5);
      expect(district.indoor, isFalse);
    }

    await goTo('school');
    await wait(1.5);
    expect(district.indoor, isTrue);
    await shoot(tester, key, 'out_school');
    for (var i = 0; i < 4; i++) {
      await useProp('meet');
      state.town!.walkTo(Town.center(3, 3));
      await wait(1.5);
    }
    expect(metPeers(p), hasLength(4));
    await useProp('lecture');
    await shoot(tester, key, 'out_school_met');
    await leave();
    // 카페 (민지 선배가 오는 날)
    await goTo('cafe');
    await wait(1.5);
    await useProp('minji');
    await shoot(tester, key, 'out_cafe');
    await leave();
    // 편의점
    await goTo('store');
    await wait(1.5);
    await shoot(tester, key, 'out_store');
    await useProp('groceries');
    expect(p.food, greaterThan(3));
    await leave();
    // 악기점 (기타 그림)
    state.clock = 14 * 60.0;
    await walkToSpot('music');
    await wait(1.5);
    expect(district.indoor, isTrue);
    state.town!.walkTo(Town.center(4, 2));
    await wait(3);
    await shoot(tester, key, 'out_music');
    await leave();
    // 회사 (선배 추천으로 열림)
    p.flags.add('referral');
    p.condition = 90;
    p.hunger = 90.0;
    p.hygiene = 90.0;
    p.fatigue = 5.0;
    await goTo('office');
    await wait(1.5);
    await useProp('work');
    await shoot(tester, key, 'out_office');
    await leave();
    // 버스로 다른 구역
    Future<void> ride(String label) async {
      await dismiss();
      await walkToSpot('bus');
      await wait(.5);
      expect(find.text('버스 정류장'), findsOneWidget);
      await tester.tap(find.text('▶ $label'));
      await wait(2);
    }

    p.money = 120;
    p.guitar = 'f_guitar';
    p.guitarXp = 30;
    p.stats[Stat.back] = 40;
    state.clock = 13 * 60.0;
    await walkToSpot('bus');
    await wait(.5);
    await shoot(tester, key, 'out_bus');
    state.closePanelForTest();
    await wait(.5);
    await ride('대학가 가는 버스');
    expect(district.id, 'campus');
    await shoot(tester, key, 'out_campus');
    state.clock = 13 * 60.0;
    await walkToSpot('library');
    await wait(1.5);
    await useProp('study');
    await shoot(tester, key, 'out_library');
    await leave();
    await ride('번화가 가는 버스');
    expect(district.id, 'downtown');
    state.clock = 15 * 60.0;
    await walkToSpot('busking');
    await wait(.5);
    await shoot(tester, key, 'out_busking');
    await ride('IT 단지 가는 버스');
    expect(district.id, 'itpark');
    await shoot(tester, key, 'out_itpark');
    state.clock = 18 * 60.0;
    await walkToSpot('meetup');
    await wait(1.5);
    await useProp('seminar');
    await shoot(tester, key, 'out_meetup');
    await leave();
    await ride('우리 동네 가는 버스');
    expect(district.id, 'home');
    state.town!.arrivedAt = null;
    state.town!.goingTo = null;
    await walkToSpot('home');
    await wait(1.5);
    expect(state.town, isNull);
    if (find.text('▶ 고마워').evaluate().isNotEmpty) await shoot(tester, key, 'out_story_minji');
    await dismiss();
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
    tester.view.physicalSize = const Size(1440, 720);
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

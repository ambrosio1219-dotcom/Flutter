// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:math';
// 화면 사진을 찍는 도구. flutter test tool/shots/shot_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/game/game_screen.dart';
import 'package:dev_life/game/iso.dart';
import 'package:dev_life/game/layout.dart';
import 'package:dev_life/model/progress.dart';
import 'package:dev_life/ui/ide.dart';
import 'package:dev_life/game/my_app_sim.dart';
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
    tester.view.physicalSize = const Size(1440, 720);
    tester.view.devicePixelRatio = 2;
    final key = GlobalKey();
    final minute = int.tryParse(Platform.environment['SHOT_MINUTE'] ?? '');
    final p = Progress();
    if (minute != null) {
      p.minute = minute;
      p.seenIntro = true;
    }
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
    // 그림 읽기 기다리기
    for (var i = 0; i < 200 && find.text('새 게임').evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(seconds: 2));
    await shoot(tester, key, 'title');
    final state = tester.state<GameScreenState>(find.byType(GameScreen));
    // 모니터 화면은 높이가 낮아 목록이 길면 아래로 넘겨야 보인다.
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

    Future<void> wait(double sec) async {
      for (var i = 0; i < sec * 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    // 방 좌표로 누르기 (시점이 다가가 있으면 화면 좌표로 바꿔서 누른다).
    Future<void> room(Offset at) => tester.tapAt(state.world.cam.toScreen(at));

    await tester.tap(find.text('이어하기'));
    await wait(1);
    await shoot(tester, key, 'started');
    Future<void> untilPov() async {
      for (var i = 0; i < 120 && state.world.povAlpha < .99; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> back() async {
      final b = find.text('돌아가기');
      if (b.evaluate().isNotEmpty) await tester.tap(b);
      await wait(1);
    }

    // 창문 앞으로 가면 캐릭터 눈으로 본 창밖 장면이 된다.
    await room(hotspotById('window')!.tap.center);
    await untilPov();
    await wait(.5);
    await shoot(tester, key, 'zoom_window');
    // 김 서린 유리에 하트 그리기
    await tester.tap(find.textContaining('낙서하기'));
    await wait(.5);
    // 낙서는 화면 좌표 그대로 (큰 창유리 위)
    Future<void> stroke(List<Offset> pts) async {
      Offset sc(Offset q) => Offset(44 + (q.dx - 42) / 130 * 272, 74 + (q.dy - 58) / 136 * 426);
      final g = await tester.startGesture(sc(pts.first));
      for (final q in pts.skip(1)) {
        await g.moveTo(sc(q));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
    }

    final heart = <Offset>[];
    for (var i = 0; i <= 40; i++) {
      final t = i / 40 * 2 * pi;
      heart.add(
        Offset(90 + 16 * pow(sin(t), 3).toDouble(), 120 - (13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))),
      );
    }
    await stroke(heart);
    await stroke([const Offset(124, 104), const Offset(124, 136)]);
    await stroke([const Offset(124, 104), const Offset(140, 104), const Offset(140, 120), const Offset(124, 120)]);
    await stroke([const Offset(150, 104), const Offset(150, 136), const Offset(164, 136)]);
    expect(state.world.strokes, isNotEmpty);
    await wait(.3);
    await shoot(tester, key, 'doodle');
    await tester.tap(find.text('다 했어요'));
    await wait(.5);
    // 설정
    await tester.tap(find.text('설정'));
    await wait(.6);
    await shoot(tester, key, 'settings');
    await tester.tap(find.text('닫기'));
    await wait(.3);
    await back();
    // 바닥을 누르면 걸어가면서 방 전체로 돌아온다.
    await room(Iso.center(5, 3));
    await wait(3);
    await room(hotspotById('cat')!.tap.center);
    await wait(5);
    await shoot(tester, key, 'cat_menu');
    await tester.tap(find.text('▶ 쓰다듬기'));
    await wait(.6);
    await shoot(tester, key, 'cat_pet');
    await wait(6);
    await room(hotspotById('desk')!.tap.center);
    for (var i = 0; i < 120 && state.world.povAlpha < .9; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await shoot(tester, key, 'zoom_desk');
    await wait(1.8);
    await shoot(tester, key, 'desk');
    // 모니터 화면은 폰을 눕힌 모습(가로)으로 찍는다.
    tester.view.physicalSize = const Size(1600, 900);
    await wait(.5);
    await shoot(tester, key, 'mon_landscape_desktop');
    await tester.tap(find.text('학습 나무'));
    await wait(.5);
    await shoot(tester, key, 'learn');
    await tester.tap(find.textContaining('마지막 점수').first);
    await wait(1);
    await tapText('last = scores[3]');
    await wait(.5);
    await tapText('민지 선배에게 물어보기');
    await wait(.5);
    await shoot(tester, key, 'bug');
    await tapText('last = scores[-1]');
    await wait(.5);
    await shoot(tester, key, 'bug_done');
    await tester.tap(find.text('[ 뒤로 ]'));
    await wait(.5);
    await tester.tap(
      find.text('팀원 명단').hitTestable().evaluate().isEmpty ? find.byType(GameScreen) : find.text('팀원 명단'),
    );
    await wait(.5);
    state.openProblemForTest('sql_join');
    await wait(.5);
    await tester.tap(find.text('bugs.id').last);
    await tester.tap(find.text('devs.name').last);
    await tester.tap(find.text('bugs').first);
    await wait(.3);
    await shoot(tester, key, 'sql');
    // 모니터 앱 둘러보기
    await tester.tap(find.text('[ 뒤로 ]'));
    await wait(.5);
    await tester.tap(find.text('바탕화면'));
    await wait(.5);
    p.money = 200;
    Future<void> app(String name, String shotName, [Future<void> Function()? inside]) async {
      await tester.tap(find.text(name));
      await wait(.6);
      if (inside != null) await inside();
      await shoot(tester, key, shotName);
      if (find.text('[ 닫기 ]').evaluate().isNotEmpty) {
        await tester.tap(find.text('[ 닫기 ]'));
        await wait(.4);
      }
    }

    await app('외주 게시판', 'mon_jobs');
    await tester.tap(find.text('외주 게시판'));
    await wait(.4);
    await tester.tap(find.text('맡기').first);
    await wait(.5);
    await shoot(tester, key, 'mon_job_problem');
    await tester.tap(find.text('[ 뒤로 ]'));
    await wait(.4);
    await tester.tap(find.text('[ 닫기 ]'));
    await wait(.4);
    await app('민지 선배', 'mon_chat', () async {
      await tester.tap(find.text('돈 벌 방법 있어요?'));
      await wait(2.5);
    });
    await app('코드 리뷰', 'mon_review', () async {
      await tester.tap(find.textContaining('#1 ').first);
      await wait(.4);
      await shoot(tester, key, 'mon_review_code');
      await tester.tap(find.textContaining('db.query').first);
      await wait(.2);
      await tester.tap(find.text('리뷰 제출'));
      await wait(.6);
    });
    await app('모의 면접', 'mon_interview', () async {
      await tester.tap(find.text('면접 시작'));
      await wait(.4);
    });
    await app('일기장', 'mon_diary');
    await app('데브몰', 'mon_shop', () async {
      await tester.tap(find.text('사기').first);
      await wait(.6);
    });
    await app('업적', 'mon_awards');
    // 진로와 내 앱
    p.stats[Stat.back] = (p.stats[Stat.back] ?? 0) + 12;
    await app('진로', 'mon_path', () async {
      await tester.tap(find.text('이 길로').first);
      await wait(.4);
    });
    await app('내 앱', 'mon_myapp_ideas');
    await tester.tap(find.text('내 앱'));
    await wait(.4);
    await tester.tap(find.text('시작').first);
    await wait(.4);
    await tester.tap(find.text('1시간 개발하기'));
    await wait(.4);
    await shoot(tester, key, 'mon_myapp_dev');
    p.apps.last.progress = 100;
    await tester.tap(find.text('1시간 개발하기'));
    await wait(.4);
    await tester.tap(find.text('출시하기'));
    await wait(.4);
    for (var d = 0; d < 4; d++) {
      simulateAppsDay(p, Random(d));
    }
    await tester.tap(find.text('[ 닫기 ]'));
    await wait(.3);
    await app('내 앱', 'mon_myapp_dash');
    await app('달력', 'mon_calendar');
    await shoot(tester, key, 'mon_desktop');
    state.closePanelForTest();
    tester.view.physicalSize = const Size(1440, 720);
    state.clock = 10 * 60.0;
    p.condition = 80;
    await wait(2);
    // 선배와 친해져서 열린 이야기 카드가 있으면 닫는다.
    while (find.text('▶ 고마워').evaluate().isNotEmpty) {
      await shoot(tester, key, 'story_minji');
      await tester.tap(find.text('▶ 고마워'));
      await wait(.3);
      await tester.tap(find.text('좋아요'));
      await wait(.4);
    }
    await room(hotspotById('guitar')!.tap.center);
    await wait(4);
    await tester.tap(find.textContaining('가볍게 몇 곡'));
    await wait(1.5);
    await shoot(tester, key, 'guitar');
    await wait(2);
    await back();
    await room(hotspotById('shelf')!.tap.center);
    await wait(4);
    await shoot(tester, key, 'notebook');
    p.money = 100;
    await tester.tap(find.text('꾸미기'));
    await wait(.5);
    await shoot(tester, key, 'shop');
    await tester.scrollUntilVisible(find.text('30코인'), 80, scrollable: find.byType(Scrollable).last);
    await wait(.3);
    await tester.tap(find.text('30코인'));
    await wait(1);
    await shoot(tester, key, 'decorating');
    final gesture = await tester.startGesture(state.world.cam.toScreen(Iso.center(5, 6)));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(-10, 12));
      await tester.pump(const Duration(milliseconds: 30));
    }
    await gesture.up();
    await wait(.3);
    await tester.tap(find.text('다 했어요'));
    await wait(1);
    await room(hotspotById('shelf')!.tap.center);
    await wait(4);
    await tester.tap(find.text('꾸미기'));
    await wait(.3);
    await tester.scrollUntilVisible(find.text('15코인'), 80, scrollable: find.byType(Scrollable).last);
    await wait(.3);
    await tester.tap(find.text('15코인'));
    await wait(1);
    await room(hotspotById('shelf')!.tap.center);
    await wait(4);
    await tester.tap(find.text('꾸미기'));
    await wait(.3);
    await tester.scrollUntilVisible(find.text('20코인'), 80, scrollable: find.byType(Scrollable).last);
    await wait(.3);
    await tester.tap(find.text('20코인'));
    await wait(.5);
    await tester.tap(find.text('다 했어요'));
    await wait(3);
    await shoot(tester, key, 'decorated');
    expect(p.decor.keys, containsAll(['fishtank', 'lights', 'beanbag']));
    expect((p.furni as Map).containsKey('decor:fishtank'), isTrue);
    // 나머지 물건 앞 장면 (낮 시간으로 돌려서)
    state.clock = 10 * 60.0;
    for (final id in ['coffee', 'radio', 'lamp', 'plant', 'door', 'bed']) {
      final h = hotspotById(id)!;
      await room(h.tap.center);
      await untilPov();
      await wait(.8);
      await shoot(tester, key, 'pov_$id');
      await back();
    }
    state.endDayForTest();
    await wait(1.5);
    await shoot(tester, key, 'summary');
    // 아침 사건 (해커톤)과 한 해의 끝 (엔딩)
    p.day = 16;
    await tester.tap(find.text('내일 아침 8시에 일어나기'));
    await wait(1);
    await shoot(tester, key, 'event');
    await tester.tap(find.text('▶ 참가하기'));
    await wait(.5);
    await shoot(tester, key, 'event_result');
    await tester.tap(find.text('좋아요'));
    await wait(1);
    await shoot(tester, key, 'hud_mental');
    p.day = 48;
    state.endDayForTest();
    await wait(1.5);
    await tester.tap(find.text('내일 아침 8시에 일어나기'));
    await wait(1);
    await shoot(tester, key, 'ending');
    await tester.tap(find.textContaining('이어서 살기'));
    await wait(1);
    expect(p.day, 49);
    expect(state.mounted, isTrue);
    await tester.pumpWidget(const SizedBox());
  });
}

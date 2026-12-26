import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/game/game_screen.dart';
import 'package:dev_life/game/layout.dart';
import 'package:dev_life/ui/joystick.dart';
import 'package:dev_life/model/progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('첫 화면이 뜨고, 누르면 방이 시작되고, 책상을 열 수 있다', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1440, 720);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final p = Progress();
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xff000000),
        pageRouteBuilder: <T>(s, b) => PageRouteBuilder<T>(settings: s, pageBuilder: (c, _, _) => b(c)),
        home: GameScreen(audio: false, persist: false, initial: p),
      ),
    );
    for (var i = 0; i < 200 && find.text('새 게임').evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('개발자 키우기'), findsWidgets);

    await tester.tap(find.text('이어하기'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('개발자 키우기'), findsNothing);

    // 책상까지 걸어가면 모니터 바탕화면이 열리고, 학습 나무 앱을 열 수 있다.
    final gs = tester.state<GameScreenState>(find.byType(GameScreen));
    await tester.tapAt(gs.world.cam.toScreen(hotspotById('desk')!.tap.center));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('외주 게시판'), findsOneWidget);
    await tester.tap(find.text('학습 나무'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('진짜 버그 잡기'), findsWidgets);

    // 문제 하나를 열고 풀 수 있다.
    final state = tester.state<GameScreenState>(find.byType(GameScreen));
    state.openProblemForTest('git_amend');
    await tester.pump(const Duration(milliseconds: 300));
    expect(p.solved, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('새 게임: 저장을 지울지 묻고, 캐릭터를 만들고 시작한다', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1440, 720);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final old = Progress()
      ..day = 9
      ..seenIntro = true;
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xff000000),
        pageRouteBuilder: <T>(s, b) => PageRouteBuilder<T>(settings: s, pageBuilder: (c, _, _) => b(c)),
        home: GameScreen(audio: false, persist: false, initial: old),
      ),
    );
    for (var i = 0; i < 200 && find.text('새 게임').evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('이어하기'), findsOneWidget);
    expect(find.textContaining('D9'), findsOneWidget);
    await tester.tap(find.text('새 게임'));
    await tester.pump();
    expect(find.textContaining('지워져요'), findsOneWidget);
    await tester.tap(find.text('새로 시작하기'));
    await tester.pump();
    expect(find.text('나만의 개발자 만들기'), findsOneWidget);
    // 특성을 안 고르면 시작할 수 없다.
    expect(find.text('특성을 골라 주세요'), findsOneWidget);
    await tester.tap(find.text('여자'));
    await tester.pump();
    await tester.tap(find.text('▶').at(1)); // 머리 모양 다음 (0은 미리보기 돌리기)
    await tester.pump();
    await tester.ensureVisible(find.textContaining('몰입형'));
    await tester.tap(find.textContaining('몰입형'));
    await tester.pump();
    await tester.tap(find.text('이 모습으로 시작'));
    final state = tester.state<GameScreenState>(find.byType(GameScreen));
    for (var i = 0; i < 80 && !state.started; i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(state.started, isTrue);
    expect(state.p.day, 1);
    expect(state.p.look.gender, 'f');
    expect(state.p.trait, 'focus');
    expect(state.art!.playerFrames, contains('walk0'));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('조이스틱으로 직접 걷고, 물건 앞에 가면 버튼이 뜬다', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1440, 720);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xff000000),
        pageRouteBuilder: <T>(s, b) => PageRouteBuilder<T>(settings: s, pageBuilder: (c, _, _) => b(c)),
        home: GameScreen(audio: false, persist: false, initial: Progress()),
      ),
    );
    for (var i = 0; i < 200 && find.text('새 게임').evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.tap(find.text('이어하기'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final gs = tester.state<GameScreenState>(find.byType(GameScreen));
    expect(find.byType(Joystick), findsOneWidget);
    final start = gs.world.player;
    final stick = tester.getCenter(find.byType(Joystick));
    final g = await tester.startGesture(stick);
    await g.moveBy(const Offset(0, 30)); // 아래로
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await g.up();
    await tester.pump(const Duration(milliseconds: 100));
    expect(gs.world.player.dy, greaterThan(start.dy + 20), reason: '아래로 걸었다');
    expect(RoomLayout.walkable(gs.world.player.dx, gs.world.player.dy), isTrue);

    // 책장 앞에 서면 '책장 보기' 버튼이 뜨고, 누르면 책장을 쓴다
    gs.world.player = hotspotById('shelf')!.stand + const Offset(6, 4);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('책장 보기'), findsOneWidget);
    await tester.tap(find.text('책장 보기'));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(gs.world.player, hotspotById('shelf')!.stand);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('가로형 게임: 세로로 들면 돌려 달라고 한다', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(720, 1440);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xff000000),
        pageRouteBuilder: <T>(s, b) => PageRouteBuilder<T>(settings: s, pageBuilder: (c, _, _) => b(c)),
        home: GameScreen(audio: false, persist: false, initial: Progress()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('폰을 가로로 돌려 주세요'), findsOneWidget);
    tester.view.physicalSize = const Size(1440, 720);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('폰을 가로로 돌려 주세요'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}

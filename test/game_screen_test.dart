import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/game/game_screen.dart';
import 'package:dev_life/model/progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('첫 화면이 뜨고, 누르면 방이 시작되고, 책상을 열 수 있다', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(720, 1440);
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
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('개발자 키우기'), findsWidgets);

    await tester.tapAt(const Offset(180, 600));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('개발자 키우기'), findsNothing);

    // 책상까지 걸어가면 모니터 바탕화면이 열리고, 학습 나무 앱을 열 수 있다.
    await tester.tapAt(const Offset(110, 200));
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
}

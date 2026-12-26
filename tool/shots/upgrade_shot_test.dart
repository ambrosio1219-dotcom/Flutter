// ignore_for_file: invalid_use_of_visible_for_testing_member
// 상점에서 산 장비·리모델링이 방에 보이는지 찍는 도구. flutter test tool/shots/upgrade_shot_test.dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/game/assets.dart';
import 'package:dev_life/game/game_screen.dart';
import 'package:dev_life/game/iso.dart';
import 'package:dev_life/game/layout.dart';
import 'package:dev_life/model/progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'shot_test.dart' show loadFonts, shoot;

void main() {
  for (final lv in [1, 2]) {
    testWidgets('room level $lv', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.runAsync(loadFonts);
      tester.view.physicalSize = const Size(1440, 720);
      tester.view.devicePixelRatio = 2;
      final key = GlobalKey();
      final p = Progress()
        ..seenIntro = true
        ..minute = 10 * 60
        ..roomLevel = lv
        ..owned.addAll(lv == 1 ? {'keyboard', 'beans'} : {'keyboard', 'beans', 'headphones', 'dualmonitor', 'treats'});
      await tester.runAsync(() async => (await GameArt.load()).prepareLevel(lv));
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

      await tester.tap(find.text('이어하기'));
      await wait(4);
      await shoot(tester, key, 'room_lv$lv');
      await tester.tapAt(state.world.cam.toScreen(hotspotById('desk')!.tap.center));
      for (var i = 0; i < 120 && state.world.povAlpha < .97; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await shoot(tester, key, 'pov_desk_lv$lv');
      state.closePanelForTest();
      await wait(3);
      await tester.tapAt(state.world.cam.toScreen(Iso.center(2, 4)));
      await wait(3);
      await tester.tapAt(state.world.cam.toScreen(hotspotById('cat')!.tap.center));
      for (var i = 0; i < 120 && state.world.povAlpha < .99; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await shoot(tester, key, 'pov_cat_lv$lv');
      await tester.pumpWidget(const SizedBox());
    });
  }
}

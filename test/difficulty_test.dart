import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hero_dash/core/models/run_models.dart';
import 'package:hero_dash/core/models/stage_info.dart';
import 'package:hero_dash/game/components/hazards.dart';
import 'package:hero_dash/game/config.dart';
import 'package:hero_dash/game/hero_dash_game.dart';

/// 간단한 자동 플레이어: 앞의 장애물을 보고 점프하거나 대시한다.
/// 이 봇이 대부분 깰 수 있으면 "사람이 깰 수 있는 배치"라고 본다.
void botStep(HeroDashGame g) {
  final hero = g.hero;
  final body = hero.hitbox;
  final ahead = g.world.children.whereType<Hazard>().where((h) => !h.dead && h.hitbox.right > body.left).toList()
    ..sort((a, b) => a.hitbox.left.compareTo(b.hitbox.left));
  if (ahead.isEmpty) return;
  final h = ahead.first;
  final v = g.speed + h.extraSpeed;
  final dx = h.hitbox.left - body.right;
  final isHighBat = h is Bat && h.hitbox.bottom < body.top - 4;

  if (hero.onGround) {
    if (isHighBat) return; // 서 있으면 지나간다
    if (dx < v * 0.09) g.onAction(); // 바로 앞에서 점프
  } else if (h.killable && hero.canDash && !hero.isDashing && dx < 50 && dx > -20) {
    g.onAction(); // 공중에서 대시로 처치
  }
}

Future<RunResult> playWithBot(WidgetTester tester, int stage, int seed) async {
  RunResult? got;
  final game = HeroDashGame(
    setup: RunSetup(stageNumber: stage, skinId: 'red'),
    seed: seed,
    onFinished: (r) => got = r,
  );
  await tester.pumpWidget(GameWidget(game: game));
  await tester.pump(const Duration(milliseconds: 100));
  for (var i = 0; i < 60 * 240 && got == null; i++) {
    botStep(game);
    game.update(1 / 60);
    // 효과(조각·글자)의 onLoad가 끝나도록 잠깐 비동기 작업을 흘려보낸다.
    await tester.pump(Duration.zero);
  }
  expect(got, isNotNull, reason: 'stage $stage seed $seed 가 끝나지 않음');
  return got!;
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher.views.first
      ..physicalSize = const Size(1280, 720)
      ..devicePixelRatio = 1;
  });

  for (final stage in StageInfo.all) {
    testWidgets('스테이지 ${stage.number}은 타이밍만 맞추면 깰 수 있다', (tester) async {
      var cleared = 0;
      final lines = <String>[];
      for (var seed = 1; seed <= 6; seed++) {
        final r = await playWithBot(tester, stage.number, seed);
        if (r.cleared) cleared++;
        lines.add('seed $seed: ${r.cleared ? "클리어" : "실패"} ${r.meters}m 점수 ${r.score} 처치 ${r.kills} 콤보 ${r.bestCombo}');
      }
      // ignore: avoid_print
      print('STAGE ${stage.number}: ${lines.join(" | ")}');
      expect(cleared, greaterThanOrEqualTo(5), reason: lines.join('\n'));
    });
  }

  testWidgets('연속으로 쓰러뜨리면 콤보 점수가 붙는다', (tester) async {
    final game = HeroDashGame(setup: const RunSetup(stageNumber: 1, skinId: 'red'), seed: 1);
    await tester.pumpWidget(GameWidget(game: game));
    await tester.pump(const Duration(milliseconds: 100));
    game.onAction(); // 점프
    game.update(0.1);
    game.onAction(); // 대시
    // 주인공 바로 앞, 같은 높이에 박쥐 두 마리를 둔다.
    final y = GameConfig.groundY - (game.hero.position.y - 30);
    game.world.add(Bat(game.hero.position.x + 30, y));
    game.world.add(Bat(game.hero.position.x + 60, y));
    game.update(1 / 60);
    game.update(1 / 60);
    expect(game.kills, 2);
    expect(game.bestCombo, 2);
    expect(game.killScore, GameConfig.killPoints * 3); // 25 + 50
    // 시간이 지나면 콤보가 끊긴다
    for (var i = 0; i < 60 * 3; i++) {
      game.hero.invulnerable = 1;
      game.update(1 / 60);
    }
    expect(game.combo.value, 0);
  });

  testWidgets('하트를 지키고 깨면 하트 보너스를 받는다', (tester) async {
    RunResult? got;
    final game = HeroDashGame(
      setup: const RunSetup(stageNumber: 1, skinId: 'red'),
      seed: 3,
      onFinished: (r) => got = r,
    );
    await tester.pumpWidget(GameWidget(game: game));
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 60 * 120 && got == null; i++) {
      game.hero.invulnerable = 1;
      game.update(1 / 60);
    }
    expect(got!.cleared, isTrue);
    expect(got!.heartBonus, GameConfig.startLives * GameConfig.heartBonusPoints);
    expect(got!.score, greaterThanOrEqualTo(got!.meters + got!.heartBonus));
  });
}

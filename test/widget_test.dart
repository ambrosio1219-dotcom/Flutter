import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hero_dash/core/controllers/feedback_controller.dart';
import 'package:hero_dash/core/controllers/progress_controller.dart';
import 'package:hero_dash/core/models/run_models.dart';
import 'package:hero_dash/core/services/feedback_service.dart';
import 'package:hero_dash/core/services/progress_service.dart';
import 'package:hero_dash/game/config.dart';
import 'package:hero_dash/game/hero_dash_game.dart';
import 'package:hero_dash/main.dart';
import 'package:hero_dash/play/pages/play_page.dart';

Future<ProgressController> _progress() async {
  final p = ProgressController(service: MemoryProgressService());
  await p.initialize();
  return p;
}

/// 화면 전환(0.18초)이 끝나도록 조금 흘려보낸다.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester tester, String key) async {
  // 화면 전환 중 아래에 깔린 화면의 같은 버튼은 빼고, 눌리는 것만 찾는다.
  await tester.tap(find.byKey(Key(key)).hitTestable());
  await _settle(tester);
}

Future<void> _pumpGame(WidgetTester tester, HeroDashGame game) async {
  await tester.pumpWidget(GameWidget(game: game));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUp(() {
    // 가로 화면 크기로 맞춘다.
    TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher.views.first
      ..physicalSize = const Size(1280, 720)
      ..devicePixelRatio = 1;
  });

  testWidgets('메인 → 홈 → 스테이지 → 캐릭터 → 방법 → 게임 → 결과 → 보상 → 성공 → 홈', (tester) async {
    final progress = await _progress();
    await tester.pumpWidget(HeroDashApp(progress: progress, playSeed: 1));
    await _settle(tester);

    // 1 메인
    expect(find.text('HERO DASH'), findsOneWidget);
    await _tap(tester, 'title-home');
    // 2 홈
    expect(find.byKey(const Key('home-start')), findsOneWidget);
    await _tap(tester, 'home-start');
    // 3 스테이지 (2부터는 잠김)
    expect(find.text('스테이지 선택'), findsOneWidget);
    await _tap(tester, 'stage-2');
    expect(find.text('스테이지 선택'), findsOneWidget);
    await _tap(tester, 'stage-1');
    // 4 캐릭터
    expect(find.text('캐릭터 선택'), findsOneWidget);
    await _tap(tester, 'character-next');
    // 5 게임 방법
    expect(find.text('게임 방법'), findsOneWidget);
    await _tap(tester, 'guide-go');
    // 6 게임
    expect(find.byType(PlayPage), findsOneWidget);
    final play = tester.state<PlayPageState>(find.byType(PlayPage));
    expect(play.controller.game.phase.value, GamePhase.playing);
    play.controller.debugFinish(cleared: true);
    await _settle(tester);
    // 7 결과
    expect(find.text('STAGE CLEAR!'), findsOneWidget);
    await _tap(tester, 'result-reward');
    // 8 보상
    final before = progress.state.coins;
    await _tap(tester, 'reward-claim');
    expect(progress.state.coins, greaterThanOrEqualTo(before + 20));
    expect(progress.state.unlockedStage, 2);
    expect(find.textContaining('새 스테이지 열림'), findsOneWidget);
    await _tap(tester, 'reward-next');
    // 9 성공
    expect(find.text('스테이지 성공!'), findsOneWidget);
    await _tap(tester, 'success-ok');
    // 다시 홈
    expect(find.byKey(const Key('home-start')), findsOneWidget);
    expect(find.byType(PlayPage), findsNothing);
  });

  testWidgets('실패하면 다시 도전하거나 동전만 받고 홈으로 간다', (tester) async {
    final progress = await _progress();
    await tester.pumpWidget(HeroDashApp(progress: progress, playSeed: 1));
    await _settle(tester);
    await _tap(tester, 'title-home');
    await _tap(tester, 'home-start');
    await _tap(tester, 'stage-1');
    await _tap(tester, 'character-next');
    await _tap(tester, 'guide-go');

    tester.state<PlayPageState>(find.byType(PlayPage)).controller.debugFinish(cleared: false);
    await _settle(tester);
    expect(find.text('GAME OVER'), findsOneWidget);

    // 다시 도전 → 새 게임
    await _tap(tester, 'result-retry');
    final again = tester.state<PlayPageState>(find.byType(PlayPage));
    expect(again.controller.game.phase.value, GamePhase.playing);
    again.controller.debugFinish(cleared: false);
    await _settle(tester);

    await _tap(tester, 'result-reward-fail');
    await _tap(tester, 'reward-claim');
    expect(progress.state.unlockedStage, 1);
    await _tap(tester, 'reward-next');
    expect(find.byKey(const Key('home-start')), findsOneWidget);
  });

  testWidgets('게임 중 일시정지 → 그만하고 홈으로', (tester) async {
    final progress = await _progress();
    await tester.pumpWidget(HeroDashApp(progress: progress, playSeed: 1));
    await _settle(tester);
    await _tap(tester, 'title-home');
    await _tap(tester, 'home-start');
    await _tap(tester, 'stage-1');
    await _tap(tester, 'character-next');
    await _tap(tester, 'guide-go');

    await _tap(tester, 'play-pause');
    expect(find.text('일시정지'), findsOneWidget);
    await _tap(tester, 'pause-quit');
    expect(find.byKey(const Key('home-start')), findsOneWidget);
  });

  testWidgets('홈에서 채팅·상점·기록·설정에 갔다가 홈 버튼으로 돌아온다', (tester) async {
    final progress = await _progress();
    await tester.pumpWidget(HeroDashApp(progress: progress, playSeed: 1));
    await _settle(tester);
    await _tap(tester, 'title-home');

    // 채팅
    await _tap(tester, 'home-chat');
    expect(find.text('채팅'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('chat-input')), '대시 어떻게 해?');
    await _tap(tester, 'chat-send');
    expect(find.textContaining('공중에서 한 번 더 누르면'), findsOneWidget);
    await _tap(tester, 'nav-home');
    expect(find.byKey(const Key('home-start')), findsOneWidget);

    // 상점: 동전이 모자라면 알려준다
    await _tap(tester, 'home-shop');
    await _tap(tester, 'shop-ninja');
    expect(find.textContaining('모자라요'), findsOneWidget);
    await _tap(tester, 'nav-home');

    // 기록
    await _tap(tester, 'home-ranking');
    expect(find.byKey(const Key('ranking-total')), findsOneWidget);
    await _tap(tester, 'nav-home');

    // 설정
    await _tap(tester, 'home-settings');
    await _tap(tester, 'settings-sound');
    expect(progress.state.soundOn, isFalse);
    await _tap(tester, 'nav-home');
    expect(find.byKey(const Key('home-start')), findsOneWidget);
  });

  testWidgets('동전이 있으면 상점에서 캐릭터를 사고 바로 입는다', (tester) async {
    final progress = await _progress();
    progress.claimReward(const RunResult(
      setup: RunSetup(stageNumber: 1, skinId: 'red'),
      cleared: true,
      score: 10,
      meters: 150,
      coins: 100,
      kills: 0,
    ));
    await tester.pumpWidget(HeroDashApp(progress: progress, playSeed: 1));
    await _settle(tester);
    await _tap(tester, 'title-home');
    await _tap(tester, 'home-shop');
    await _tap(tester, 'shop-ninja');
    expect(progress.ownsSkin('ninja'), isTrue);
    expect(progress.state.selectedSkin, 'ninja');
    expect(progress.state.coins, 20);
  });

  testWidgets('점프하면 떠오르고 다시 땅에 내려온다', (tester) async {
    final game = HeroDashGame(setup: const RunSetup(stageNumber: 1, skinId: 'red'), seed: 1);
    await _pumpGame(tester, game);

    game.onAction();
    game.update(0.1);
    expect(game.hero.onGround, isFalse);
    expect(game.hero.position.y, lessThan(GameConfig.groundY));
    for (var i = 0; i < 60; i++) {
      game.update(1 / 60);
    }
    expect(game.hero.onGround, isTrue);
  });

  testWidgets('공중에서 한 번 더 누르면 대시 공격이 나간다', (tester) async {
    final game = HeroDashGame(setup: const RunSetup(stageNumber: 1, skinId: 'red'), seed: 1);
    await _pumpGame(tester, game);
    game.onAction();
    game.update(0.1);
    game.onAction();
    expect(game.hero.isDashing, isTrue);
    expect(game.hero.canDash, isFalse);
  });

  testWidgets('가만히 있으면 게임오버, 결과가 넘어온다', (tester) async {
    RunResult? got;
    final game = HeroDashGame(
      setup: const RunSetup(stageNumber: 1, skinId: 'red'),
      seed: 3,
      onFinished: (r) => got = r,
    );
    await _pumpGame(tester, game);
    for (var i = 0; i < 60 * 120 && got == null; i++) {
      game.update(1 / 60);
    }
    expect(got, isNotNull);
    expect(got!.cleared, isFalse);
    expect(game.phase.value, GamePhase.gameOver);
  });

  testWidgets('다치지 않으면 깃발까지 가서 클리어한다', (tester) async {
    RunResult? got;
    final game = HeroDashGame(
      setup: const RunSetup(stageNumber: 1, skinId: 'red'),
      seed: 3,
      onFinished: (r) => got = r,
    );
    await _pumpGame(tester, game);
    for (var i = 0; i < 60 * 120 && got == null; i++) {
      game.hero.invulnerable = 1; // 무적으로 달리기
      game.update(1 / 60);
    }
    expect(got, isNotNull);
    expect(got!.cleared, isTrue);
    expect(got!.meters, game.stage.goalMeters);
  });

  Future<void> toPlay(WidgetTester tester) async {
    await _tap(tester, 'title-home');
    await _tap(tester, 'home-start');
    await _tap(tester, 'stage-1');
    await _tap(tester, 'character-next');
    await _tap(tester, 'guide-go');
  }

  testWidgets('흐름 화면의 뒤로 버튼은 한 단계씩 돌아가고, 잠긴 스테이지는 이유를 알려 준다', (tester) async {
    final progress = await _progress();
    await tester.pumpWidget(HeroDashApp(progress: progress, playSeed: 1));
    await _settle(tester);
    await _tap(tester, 'title-home');
    await _tap(tester, 'home-start');

    await _tap(tester, 'stage-3');
    expect(find.text('STAGE 2을 깨면 열려요'), findsOneWidget);

    await _tap(tester, 'stage-1');
    await _tap(tester, 'character-next');
    expect(find.text('게임 방법'), findsOneWidget);
    await _tap(tester, 'nav-back');
    expect(find.text('캐릭터 선택'), findsOneWidget);
    await _tap(tester, 'nav-back');
    expect(find.text('스테이지 선택'), findsOneWidget);
    await _tap(tester, 'nav-back');
    expect(find.byKey(const Key('home-start')), findsOneWidget);
  });

  testWidgets('게임 중 휴대폰 뒤로 가기는 일시정지, 처음부터를 누르면 새 판', (tester) async {
    final progress = await _progress();
    await tester.pumpWidget(HeroDashApp(progress: progress, playSeed: 1));
    await _settle(tester);
    await toPlay(tester);

    final first = tester.state<PlayPageState>(find.byType(PlayPage));
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(find.byType(PlayPage), findsOneWidget);
    expect(first.controller.game.phase.value, GamePhase.paused);
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(first.controller.game.phase.value, GamePhase.playing);

    await _tap(tester, 'play-pause');
    await _tap(tester, 'pause-restart');
    final second = tester.state<PlayPageState>(find.byType(PlayPage));
    expect(identical(first, second), isFalse);
    expect(second.controller.game.phase.value, GamePhase.playing);
  });

  testWidgets('결과·보상·성공 화면에서 뒤로 가기를 눌러도 보상을 놓치지 않고 홈으로 간다', (tester) async {
    final progress = await _progress();
    await tester.pumpWidget(HeroDashApp(progress: progress, playSeed: 1));
    await _settle(tester);
    await toPlay(tester);
    tester.state<PlayPageState>(find.byType(PlayPage)).controller.debugFinish(cleared: true);
    await _settle(tester);
    expect(find.text('STAGE CLEAR!'), findsOneWidget);
    expect(find.byKey(const Key('nav-home')), findsNothing); // 보상 전에는 홈 버튼이 없다

    await tester.binding.handlePopRoute(); // 결과 → 보상
    await _settle(tester);
    expect(find.byKey(const Key('reward-claim')), findsOneWidget);
    await tester.binding.handlePopRoute(); // 보상을 받고 → 성공
    await _settle(tester);
    expect(find.text('스테이지 성공!'), findsOneWidget);
    expect(progress.state.unlockedStage, 2);
    await tester.binding.handlePopRoute(); // 성공 → 홈
    await _settle(tester);
    expect(find.byKey(const Key('home-start')), findsOneWidget);
    expect(progress.state.bestByStage[1], isNotNull);
  });

  testWidgets('소리·진동은 설정에서 켠 것만 난다', (tester) async {
    final progress = await _progress();
    final sound = SilentSoundPlayer();
    final haptics = SilentHaptics();
    final fx = FeedbackController(progress: progress, sound: sound, haptics: haptics);
    await tester.pumpWidget(HeroDashApp(progress: progress, feedback: fx, playSeed: 1));
    await _settle(tester);

    await _tap(tester, 'title-home');
    expect(sound.played, contains(Sfx.tap)); // 버튼 소리

    // 게임 속 일: 점프는 소리, 다치면 소리 + 진동
    fx.onGameEvent(GameEvent.jump);
    fx.onGameEvent(GameEvent.hurt);
    expect(sound.played, containsAll([Sfx.jump, Sfx.hurt]));
    expect(haptics.buzzed, contains(Buzz.heavy));

    // 설정에서 둘 다 끈다
    await _tap(tester, 'home-settings');
    await _tap(tester, 'settings-sound');
    await _tap(tester, 'settings-vibration');
    sound.played.clear();
    haptics.buzzed.clear();
    await _tap(tester, 'nav-home');
    fx.onGameEvent(GameEvent.kill);
    fx.onGameEvent(GameEvent.gameOver);
    expect(sound.played, isEmpty);
    expect(haptics.buzzed, isEmpty);
  });

  testWidgets('게임에서 점프하면 점프 소리가 난다', (tester) async {
    final progress = await _progress();
    final sound = SilentSoundPlayer();
    final fx = FeedbackController(progress: progress, sound: sound, haptics: SilentHaptics());
    await tester.pumpWidget(HeroDashApp(progress: progress, feedback: fx, playSeed: 1));
    await _settle(tester);
    await toPlay(tester);
    sound.played.clear();
    tester.state<PlayPageState>(find.byType(PlayPage)).controller.game.onAction();
    expect(sound.played, [Sfx.jump]);
  });
}

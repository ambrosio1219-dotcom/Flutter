import 'package:flutter_test/flutter_test.dart';
import 'package:hero_dash/game/config.dart';
import 'package:hero_dash/game/hero_dash_game.dart';
import 'package:hero_dash/game/storage.dart';
import 'package:hero_dash/main.dart';

class _MemoryStorage extends ScoreStorage {
  int saved = 0;
  @override
  Future<int> loadBest() async => saved;
  @override
  Future<void> saveBest(int score) async => saved = score;
}

void main() {
  testWidgets('시작 화면이 뜨고, 탭하면 게임이 시작된다', (tester) async {
    final game = HeroDashGame(storage: _MemoryStorage(), seed: 1);
    await tester.pumpWidget(HeroDashApp(game: game));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('HERO DASH'), findsOneWidget);
    expect(game.phase.value, GamePhase.menu);

    await tester.tap(find.text('시작하기'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.phase.value, GamePhase.playing);
    expect(game.lives.value, GameConfig.startLives);
  });

  testWidgets('점프하면 떠오르고 다시 땅에 내려온다', (tester) async {
    final game = HeroDashGame(storage: _MemoryStorage(), seed: 1);
    await tester.pumpWidget(HeroDashApp(game: game));
    await tester.pump(const Duration(milliseconds: 100));
    game.startGame();

    game.onAction();
    game.update(0.1);
    expect(game.hero.onGround, isFalse);
    expect(game.hero.position.y, lessThan(GameConfig.groundY));

    for (var i = 0; i < 60; i++) {
      game.update(1 / 60);
    }
    expect(game.hero.onGround, isTrue);
  });

  testWidgets('공중에서 한 번 더 탭하면 대시 공격이 나간다', (tester) async {
    final game = HeroDashGame(storage: _MemoryStorage(), seed: 1);
    await tester.pumpWidget(HeroDashApp(game: game));
    await tester.pump(const Duration(milliseconds: 100));
    game.startGame();

    game.onAction();
    game.update(0.1);
    game.onAction();
    expect(game.hero.isDashing, isTrue);
    expect(game.hero.canDash, isFalse);
  });

  testWidgets('가만히 있으면 결국 게임오버가 되고 최고 점수가 저장된다', (tester) async {
    final storage = _MemoryStorage();
    final game = HeroDashGame(storage: storage, seed: 3);
    await tester.pumpWidget(HeroDashApp(game: game));
    await tester.pump(const Duration(milliseconds: 100));
    game.startGame();

    for (var i = 0; i < 60 * 120 && game.phase.value == GamePhase.playing; i++) {
      game.update(1 / 60);
    }
    expect(game.phase.value, GamePhase.gameOver);
    expect(game.meters, greaterThan(0));
    await tester.pump();
    expect(storage.saved, game.score.value);
    expect(find.text('GAME OVER'), findsOneWidget);
  });
}

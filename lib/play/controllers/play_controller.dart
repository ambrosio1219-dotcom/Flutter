import '../../core/models/run_models.dart';
import '../../game/hero_dash_game.dart';

/// 게임 한 판을 만들고, 끝나면 결과를 화면에 넘긴다.
class PlayController {
  PlayController({required this.setup, required this.onFinished, int? seed}) {
    game = HeroDashGame(setup: setup, seed: seed, onFinished: _finish);
  }

  final RunSetup setup;
  final void Function(RunResult result) onFinished;
  late final HeroDashGame game;
  bool _done = false;

  void _finish(RunResult r) {
    if (_done) return;
    _done = true;
    onFinished(r);
  }

  void pause() => game.pauseGame();
  void resume() => game.resumeGame();

  /// 바로 끝내기 (테스트와 개발 확인용).
  void debugFinish({required bool cleared}) {
    game.debugFinish(cleared: cleared);
    _finish(game.result!);
  }
}

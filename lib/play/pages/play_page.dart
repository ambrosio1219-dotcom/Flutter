import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/feedback_scope.dart';
import '../../core/models/run_models.dart';
import '../../core/routes.dart';
import '../../game/hero_dash_game.dart';
import '../controllers/play_controller.dart';
import '../widgets/play_hud.dart';

/// 6. 게임 화면. 끝나면 결과 화면으로 넘어간다.
class PlayPage extends StatefulWidget {
  const PlayPage({super.key, required this.setup, this.seed});
  final RunSetup setup;
  final int? seed;

  @override
  State<PlayPage> createState() => PlayPageState();
}

class PlayPageState extends State<PlayPage> {
  late final PlayController controller;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    controller = PlayController(
      setup: widget.setup,
      seed: widget.seed,
      onFinished: _toResult,
      onEvent: (e) {
        if (mounted) FeedbackScope.maybeOf(context)?.onGameEvent(e);
      },
    );
    // 전화가 오거나 다른 앱으로 가면 저절로 일시정지.
    _lifecycle = AppLifecycleListener(onHide: controller.pause, onInactive: controller.pause);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _restart() => Navigator.of(context).pushReplacementNamed(AppRoutes.play, arguments: widget.setup);

  void _toResult(RunResult r) {
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(AppRoutes.result, arguments: r);
  }

  @override
  Widget build(BuildContext context) {
    final game = controller.game;
    return PopScope(
      canPop: false,
      // 안드로이드 뒤로 가기: 게임을 나가지 않고 일시정지 창을 열고 닫는다.
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) controller.togglePause();
      },
      child: Scaffold(
        body: Stack(
          children: [
            GameWidget<HeroDashGame>(
              game: game,
              overlayBuilderMap: {'hud': (context, game) => PlayHud(game: game, onPause: controller.pause)},
              initialActiveOverlays: const ['hud'],
              loadingBuilder: (_) => const ColoredBox(color: Color(0xFF5EC8F2)),
            ),
            // 일시정지 창은 게임 바깥에 띄운다 (엔진이 멈춰도 그려지도록).
            ValueListenableBuilder<GamePhase>(
              valueListenable: game.phase,
              builder: (_, phase, _) => phase == GamePhase.paused
                  ? PauseMenu(onResume: controller.resume, onRestart: _restart, onQuit: () => AppRoutes.goHome(context))
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

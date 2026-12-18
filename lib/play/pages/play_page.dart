import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/controllers/feedback_controller.dart';
import '../../core/feedback_scope.dart';
import '../../core/models/pad_theme.dart';
import '../../core/models/run_models.dart';
import '../../core/models/song.dart';
import '../../core/progress_scope.dart';
import '../../core/routes.dart';
import '../../core/services/song_service.dart';
import '../controllers/play_controller.dart';
import '../widgets/highway_painter.dart';
import '../widgets/pause_menu.dart';

/// 연주 화면. 노래에 맞춰 내려오는 노트를 패드로 친다. 끝나면 결과 화면으로.
class PlayPage extends StatefulWidget {
  const PlayPage({super.key, required this.setup, this.songs});
  final RunSetup setup;

  /// 채보를 읽는 곳 (테스트에서 바꿀 수 있게).
  final SongService? songs;

  @override
  State<PlayPage> createState() => PlayPageState();
}

class PlayPageState extends State<PlayPage> with SingleTickerProviderStateMixin {
  PlayController? controller;
  late final Ticker _ticker;
  late final AppLifecycleListener _lifecycle;
  final _focus = FocusNode();
  Duration _last = Duration.zero;

  /// 컴퓨터 자판으로도 칠 수 있게 (웹 미리보기용).
  static final _keys = {
    LogicalKeyboardKey.keyS: Pad.hihat,
    LogicalKeyboardKey.keyD: Pad.snare,
    LogicalKeyboardKey.space: Pad.kick,
    LogicalKeyboardKey.keyF: Pad.kick,
    LogicalKeyboardKey.keyJ: Pad.tomHigh,
    LogicalKeyboardKey.keyK: Pad.tomLow,
    LogicalKeyboardKey.keyL: Pad.crash,
  };

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _lifecycle = AppLifecycleListener(onHide: () => controller?.pause(), onInactive: () => controller?.pause());
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    final fb = FeedbackScope.maybeOf(context) ?? FeedbackController.silent(ProgressScope.read(context));
    final chart = await (widget.songs ?? SongService.instance).chart(widget.setup.song);
    if (!mounted) return;
    final c = PlayController(
      setup: widget.setup,
      notes: chart.notesFor(widget.setup.difficulty),
      feedback: fb,
      onFinished: _toResult,
    );
    setState(() => controller = c);
    await c.load();
    if (!mounted) return;
    _last = Duration.zero;
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1000.0;
    _last = elapsed;
    controller?.tick(dt);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _lifecycle.dispose();
    _focus.dispose();
    controller?.dispose();
    super.dispose();
  }

  void _restart() {
    controller?.quit();
    Navigator.of(context).pushReplacementNamed(AppRoutes.play, arguments: widget.setup);
  }

  void _quit() {
    controller?.quit();
    AppRoutes.goHome(context);
  }

  void _toResult(RunResult r) {
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(AppRoutes.result, arguments: r);
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    if (e.logicalKey == LogicalKeyboardKey.escape || e.logicalKey == LogicalKeyboardKey.keyP) {
      controller?.togglePause();
      return KeyEventResult.handled;
    }
    final pad = _keys[e.logicalKey];
    if (pad == null) return KeyEventResult.ignored;
    controller?.hit(pad);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final theme = PadTheme.byId(ProgressScope.of(context).state.selectedTheme);
    const ratio = 0.3;
    return PopScope(
      canPop: false,
      // 안드로이드 뒤로 가기: 나가지 않고 일시정지 창을 열고 닫는다.
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) c?.togglePause();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0B1026),
        body: Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: c == null
              ? const SizedBox.expand()
              : LayoutBuilder(
                  builder: (context, box) {
                    final size = box.biggest;
                    final top = HighwayPainter.padTop(size, ratio);
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        Positioned.fill(
                          child: RepaintBoundary(child: CustomPaint(painter: HighwayPainter(c, theme, padHeightRatio: ratio))),
                        ),
                        // 패드: 여러 손가락으로 동시에 칠 수 있게 손가락이 닿는 순간 바로 친다.
                        Positioned(
                          left: 0,
                          right: 0,
                          top: top - size.height * 0.06,
                          bottom: 0,
                          child: Row(
                            children: [
                              for (final p in Pad.values)
                                Expanded(
                                  child: Listener(
                                    key: Key('pad-${p.name}'),
                                    behavior: HitTestBehavior.opaque,
                                    onPointerDown: (_) => c.hit(p),
                                    child: Semantics(button: true, label: p.label, child: const SizedBox.expand()),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Positioned(
                          left: 8,
                          top: 4,
                          child: SafeArea(
                            child: IconButton(
                              key: const Key('play-pause'),
                              tooltip: '일시정지',
                              onPressed: c.pause,
                              icon: const Icon(Icons.pause_circle_filled_rounded, color: Colors.white, size: 32),
                            ),
                          ),
                        ),
                        ListenableBuilder(
                          listenable: c,
                          builder: (_, _) => c.phase == PlayPhase.paused
                              ? PauseMenu(onResume: c.resume, onRestart: _restart, onQuit: _quit)
                              : const SizedBox.shrink(),
                        ),
                      ],
                    );
                  },
                ),
        ),
      ),
    );
  }
}

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/controllers/feedback_controller.dart';
import '../../core/feedback_scope.dart';
import '../../core/progress_scope.dart';
import '../../core/widgets/game_ui.dart';
import '../../play/logic/song_clock.dart';
import '../logic/calibration.dart';

/// 박자 맞추기: 메트로놈 소리에 맞춰 화면을 쳐서, 소리와 손의 차이를 잰다.
class CalibrationPage extends StatefulWidget {
  const CalibrationPage({super.key});

  @override
  State<CalibrationPage> createState() => _CalibrationPageState();
}

class _CalibrationPageState extends State<CalibrationPage> with SingleTickerProviderStateMixin {
  final _cal = Calibration();
  late final Ticker _ticker = createTicker(_onTick);
  SongClock? _clock;
  Duration _last = Duration.zero;
  bool _running = false;
  bool _done = false;
  FeedbackController? _fb;
  double _flash = -1e9;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _fb ??= FeedbackScope.maybeOf(context) ?? FeedbackController.silent(ProgressScope.read(context));
  }

  Future<void> _start() async {
    final fb = _fb!;
    _ticker.stop();
    fb.audio.stopSong();
    await fb.audio.loadSong('assets/songs/metronome.ogg');
    if (!mounted) return;
    _cal.reset();
    setState(() {
      _clock = SongClock();
      _running = true;
      _done = false;
    });
    fb.audio.startSong(volume: 1);
    _last = Duration.zero;
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    final c = _clock;
    if (c == null) return;
    final dt = (elapsed - _last).inMicroseconds / 1000.0;
    _last = elapsed;
    c.tick(dt.clamp(0, 100), audioMs: _fb!.audio.heardSongMs());
    if (c.nowMs >= Calibration.lengthMs) {
      _ticker.stop();
      _fb!.audio.stopSong();
      setState(() {
        _running = false;
        _done = true;
      });
    } else {
      setState(() {});
    }
  }

  void _tap() {
    final c = _clock;
    if (!_running || c == null) return;
    _cal.addTap(c.nowMs);
    _flash = c.nowMs;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _fb?.audio.stopSong();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = ProgressScope.of(context);
    final now = _clock?.nowMs ?? 0;
    final glow = (now - _flash) < 150 ? 1 - (now - _flash) / 150 : 0.0;
    final result = _cal.resultMs;
    return GameScreen(
      title: '박자 맞추기',
      onBack: () => Navigator.of(context).maybePop(),
      showCoins: false,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Listener(
                key: const Key('calibration-pad'),
                behavior: HitTestBehavior.opaque,
                onPointerDown: (_) => _tap(),
                child: Container(
                  decoration: BoxDecoration(
                    color: Color.lerp(const Color(0x33FFFFFF), const Color(0xCCF9A8D4), glow.toDouble()),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white70, width: 2),
                  ),
                  child: Center(
                    child: Text(
                      _running ? '소리에 맞춰 여기를 치세요\n${_cal.offsets.length}번' : '여기를 치는 곳이에요',
                      textAlign: TextAlign.center,
                      style: gameText(20),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 280,
              child: GamePanel(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('딱, 딱, 딱 소리에 맞춰 치세요. 화면 말고 소리만 들으세요. 15초쯤 걸려요.',
                          style: gameText(14, weight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Text('지금 보정: ${progress.state.latencyOffsetMs}ms', style: gameText(15)),
                      if (result != null)
                        Text('잰 값: ${result}ms (흔들림 ±${_cal.spreadMs.round()}ms)',
                            key: const Key('calibration-result'), style: gameText(15, color: const Color(0xFFFDE68A))),
                      if (_done && result == null)
                        Text('친 횟수가 모자라요. 다시 해 볼까요?', style: gameText(14, color: const Color(0xFFFF8A80))),
                      const SizedBox(height: 10),
                      GameButton(
                        key: const Key('calibration-start'),
                        label: _running ? '재는 중…' : (_done ? '다시 재기' : '시작'),
                        icon: Icons.timer_rounded,
                        width: 220,
                        onTap: _running ? null : _start,
                      ),
                      const SizedBox(height: 8),
                      GameButton(
                        key: const Key('calibration-apply'),
                        label: '이 값으로 맞추기',
                        icon: Icons.check_rounded,
                        width: 220,
                        color: const Color(0xFF2E9D6B),
                        onTap: (_done && result != null)
                            ? () {
                                progress.setLatencyOffset(result);
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(SnackBar(content: Text('박자 보정을 ${result}ms로 맞췄어요')));
                              }
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

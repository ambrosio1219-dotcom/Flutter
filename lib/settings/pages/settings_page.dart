import 'package:material_ui/material_ui.dart';

import '../../core/feedback_scope.dart';
import '../../core/models/song.dart';
import '../../core/progress_scope.dart';
import '../../core/routes.dart';
import '../../core/services/feedback_service.dart';
import '../../core/services/game_audio.dart';
import '../../core/widgets/game_ui.dart';
import '../controllers/settings_controller.dart';

/// 설정.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _confirmReset(BuildContext context, SettingsController c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('기록을 모두 지울까요?'),
        content: const Text('동전, 패드 색, 열린 곡, 최고 기록, 설정이 처음으로 돌아가요.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
          TextButton(
            key: const Key('settings-reset-ok'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('지우기'),
          ),
        ],
      ),
    );
    if (ok == true) await c.reset();
  }

  @override
  Widget build(BuildContext context) {
    final c = SettingsController(ProgressScope.of(context));
    final fx = FeedbackScope.maybeOf(context);
    final nav = Navigator.of(context);
    return GameScreen(
      title: '설정',
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            GamePanel(
              child: SizedBox(
                width: 340,
                child: Column(
                  children: [
                    _Toggle(
                      keyName: 'settings-sound',
                      label: '효과음 (버튼)',
                      value: c.soundOn,
                      onChanged: (v) {
                        c.setSound(v);
                        fx?.sfx(Sfx.coin); // 켰을 때 미리 들려준다
                      },
                    ),
                    _Toggle(
                      keyName: 'settings-vibration',
                      label: '진동',
                      value: c.vibrationOn,
                      onChanged: (v) {
                        c.setVibration(v);
                        fx?.buzz(Buzz.medium); // 켰을 때 미리 떨어 본다
                      },
                    ),
                    _SliderRow(
                      keyName: 'settings-music',
                      label: '노래 크기',
                      value: c.musicVolume,
                      onChanged: c.setMusicVolume,
                    ),
                    _SliderRow(
                      keyName: 'settings-drum',
                      label: '드럼 크기',
                      value: c.drumVolume,
                      onChanged: c.setDrumVolume,
                      onChangeEnd: (_) => fx?.pad(Pad.snare),
                    ),
                    _SliderRow(
                      keyName: 'settings-speed',
                      label: '노트 속도 ${c.noteSpeed.toStringAsFixed(1)}',
                      value: c.noteSpeed,
                      min: 0.6,
                      max: 2.0,
                      divisions: 14,
                      onChanged: c.setNoteSpeed,
                    ),
                  ],
                ),
              ),
            ),
            GamePanel(
              child: SizedBox(
                width: 300,
                child: Column(
                  children: [
                    Text('박자 보정', style: gameText(18)),
                    Text('노트가 소리보다 빠르거나 늦게 느껴지면 맞춰요', style: gameText(12, weight: FontWeight.w500)),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        RoundIconButton(
                          key: const Key('settings-latency-minus'),
                          icon: Icons.remove_rounded,
                          tooltip: '10ms 빠르게',
                          onTap: () => c.nudgeLatency(-10),
                        ),
                        SizedBox(
                          width: 110,
                          child: Text('${c.latencyOffsetMs}ms',
                              key: const Key('settings-latency'), textAlign: TextAlign.center, style: gameText(22)),
                        ),
                        RoundIconButton(
                          key: const Key('settings-latency-plus'),
                          icon: Icons.add_rounded,
                          tooltip: '10ms 늦게',
                          onTap: () => c.nudgeLatency(10),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    GameButton(
                      key: const Key('settings-calibrate'),
                      label: '박자 맞추기',
                      icon: Icons.timer_rounded,
                      width: 220,
                      onTap: () => nav.pushNamed(AppRoutes.calibration),
                    ),
                    const SizedBox(height: 8),
                    GameButton(
                      key: const Key('settings-credits'),
                      label: '음악·소리 출처',
                      icon: Icons.library_music_rounded,
                      width: 220,
                      color: kSecondary,
                      onTap: () => nav.pushNamed(AppRoutes.credits),
                    ),
                    const SizedBox(height: 8),
                    GameButton(
                      key: const Key('settings-reset'),
                      label: '기록 지우기',
                      icon: Icons.delete_outline_rounded,
                      color: const Color(0xFFB3261E),
                      width: 220,
                      onTap: () => _confirmReset(context, c),
                    ),
                    const SizedBox(height: 6),
                    Text('Drum Wave v0.4', style: gameText(12, weight: FontWeight.w500)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.keyName, required this.label, required this.value, required this.onChanged});
  final String keyName;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: Text(label, style: gameText(17))),
          Switch(key: Key(keyName), value: value, onChanged: onChanged),
        ],
      );
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.keyName,
    required this.label,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    this.min = 0,
    this.max = 1,
    this.divisions,
  });
  final String keyName;
  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;
  final double min;
  final double max;
  final int? divisions;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          SizedBox(width: 120, child: Text(label, style: gameText(15))),
          Expanded(
            child: Slider(
              key: Key(keyName),
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: divisions,
              onChanged: onChanged,
              onChangeEnd: onChangeEnd,
            ),
          ),
        ],
      );
}

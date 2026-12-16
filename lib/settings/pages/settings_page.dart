import 'package:material_ui/material_ui.dart';

import '../../core/progress_scope.dart';
import '../../core/widgets/game_ui.dart';
import '../controllers/settings_controller.dart';

/// 12. 설정.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _confirmReset(BuildContext context, SettingsController c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('기록을 모두 지울까요?'),
        content: const Text('동전, 캐릭터, 열린 스테이지, 최고 점수가 처음으로 돌아가요.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
          TextButton(key: const Key('settings-reset-ok'), onPressed: () => Navigator.pop(ctx, true), child: const Text('지우기')),
        ],
      ),
    );
    if (ok == true) await c.reset();
  }

  @override
  Widget build(BuildContext context) {
    final c = SettingsController(ProgressScope.of(context));
    return GameScreen(
      title: '설정',
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: GamePanel(
            child: SizedBox(
              width: 360,
              child: Column(
                children: [
                  _Toggle(keyName: 'settings-sound', label: '소리', value: c.soundOn, onChanged: c.setSound),
                  _Toggle(keyName: 'settings-vibration', label: '진동', value: c.vibrationOn, onChanged: c.setVibration),
                  Text('소리와 진동은 다음 단계에서 붙일 예정이에요', style: gameText(12, weight: FontWeight.w500)),
                  const SizedBox(height: 12),
                  GameButton(
                    key: const Key('settings-reset'),
                    label: '기록 지우기',
                    icon: Icons.delete_outline_rounded,
                    color: const Color(0xFFD32F2F),
                    width: 200,
                    onTap: () => _confirmReset(context, c),
                  ),
                  const SizedBox(height: 8),
                  Text('Hero Dash v0.2', style: gameText(12, weight: FontWeight.w500)),
                ],
              ),
            ),
          ),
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
          Expanded(child: Text(label, style: gameText(18))),
          Switch(key: Key(keyName), value: value, onChanged: onChanged),
        ],
      );
}

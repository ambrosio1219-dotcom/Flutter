import 'package:material_ui/material_ui.dart';

import '../../core/widgets/game_ui.dart';

/// 일시정지 창.
class PauseMenu extends StatelessWidget {
  const PauseMenu({super.key, required this.onResume, required this.onRestart, required this.onQuit});
  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onQuit;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0x99000000),
      child: Center(
        child: GamePanel(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('일시정지', style: gameText(30)),
              const SizedBox(height: 12),
              GameButton(
                key: const Key('pause-resume'),
                label: '계속하기',
                icon: Icons.play_arrow_rounded,
                onTap: onResume,
              ),
              const SizedBox(height: 8),
              GameButton(
                key: const Key('pause-restart'),
                label: '처음부터',
                icon: Icons.replay_rounded,
                color: const Color(0xFFF9A825),
                onTap: onRestart,
              ),
              const SizedBox(height: 8),
              GameButton(
                key: const Key('pause-quit'),
                label: '그만하고 홈으로',
                icon: Icons.home_rounded,
                color: const Color(0xFF607D8B),
                onTap: onQuit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

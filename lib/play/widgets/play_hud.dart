import 'package:material_ui/material_ui.dart';

import '../../core/widgets/game_ui.dart';
import '../../game/config.dart';
import '../../game/hero_dash_game.dart';

/// 게임 화면 위의 하트·점수·진행 막대·일시정지 버튼.
class PlayHud extends StatelessWidget {
  const PlayHud({super.key, required this.game, required this.onPause});
  final HeroDashGame game;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ValueListenableBuilder<int>(
                  valueListenable: game.lives,
                  builder: (_, lives, _) => Row(
                    children: [
                      for (var i = 0; i < GameConfig.startLives; i++)
                        Icon(
                          Icons.favorite,
                          size: 26,
                          color: i < lives ? const Color(0xFFFF3D57) : const Color(0x66FFFFFF),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        'STAGE ${game.stage.number} · ${game.stage.name}',
                        style: gameText(13, weight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      ValueListenableBuilder<double>(
                        valueListenable: game.progress,
                        builder: (_, p, _) => ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            key: const Key('play-progress'),
                            value: p,
                            minHeight: 10,
                            backgroundColor: const Color(0x55000000),
                            color: const Color(0xFFFFEB3B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    ValueListenableBuilder<int>(
                      valueListenable: game.score,
                      builder: (_, s, _) => Text('$s', key: const Key('play-score'), style: gameText(24)),
                    ),
                    ValueListenableBuilder<int>(
                      valueListenable: game.combo,
                      builder: (_, c, _) => c < 2
                          ? const SizedBox.shrink()
                          : Text(
                              '콤보 x${c.clamp(2, GameConfig.maxComboMultiplier)}',
                              key: const Key('play-combo'),
                              style: gameText(15, color: const Color(0xFFFFEB3B)),
                            ),
                    ),
                  ],
                ),
                const SizedBox(width: 8),
                RoundIconButton(
                  key: const Key('play-pause'),
                  icon: Icons.pause_rounded,
                  tooltip: '일시정지',
                  onTap: onPause,
                ),
              ],
            ),
          ),
          ValueListenableBuilder<String?>(
            valueListenable: game.banner,
            builder: (_, text, _) => text == null
                ? const SizedBox.shrink()
                : Center(
                    child: Text(text, style: gameText(40, color: const Color(0xFFFFEB3B))),
                  ),
          ),
        ],
      ),
    );
  }
}

/// 일시정지 창: 계속하기 / 그만하고 홈으로.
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

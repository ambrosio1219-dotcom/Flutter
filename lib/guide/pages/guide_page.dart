import 'package:material_ui/material_ui.dart';

import '../../core/models/run_models.dart';
import '../../core/models/stage_info.dart';
import '../../core/routes.dart';
import '../../core/widgets/game_ui.dart';

/// 5. 게임 방법. [출발!]을 누르면 게임이 시작된다.
class GuidePage extends StatelessWidget {
  const GuidePage({super.key, required this.setup});
  final RunSetup setup;

  @override
  Widget build(BuildContext context) {
    final stage = StageInfo.byNumber(setup.stageNumber);
    return GameScreen(
      title: '게임 방법',
      step: '3/6',
      onBack: () => Navigator.of(context).maybePop(),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('STAGE ${stage.number} · ${stage.name}', style: gameText(20, color: const Color(0xFFFFEB3B))),
              Text('${stage.goalMeters}m 앞의 깃발까지 달리면 클리어!', style: gameText(15, weight: FontWeight.w700)),
              const SizedBox(height: 10),
              const GamePanel(
                child: SizedBox(
                  width: 420,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Tip(icon: Icons.touch_app_rounded, text: '땅에서 화면을 누르면 점프'),
                      _Tip(icon: Icons.flash_on_rounded, text: '공중에서 한 번 더 누르면 대시 공격 (슬라임·박쥐 처치)'),
                      _Tip(icon: Icons.arrow_downward_rounded, text: '적 머리를 밟아도 처치'),
                      _Tip(icon: Icons.favorite_rounded, text: '하트 3개. 바위·가시는 피해야 해요. 남은 하트는 클리어 보너스'),
                      _Tip(icon: Icons.bolt_rounded, text: '적을 연달아 쓰러뜨리면 콤보! 점수가 최대 5배'),
                      _Tip(icon: Icons.monetization_on_rounded, text: '동전을 모아 상점에서 새 캐릭터를 사요'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GameButton(
                key: const Key('guide-go'),
                label: '출발!',
                icon: Icons.directions_run_rounded,
                color: const Color(0xFF43A047),
                onTap: () => Navigator.of(context).pushReplacementNamed(AppRoutes.play, arguments: setup),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Icon(icon, color: const Color(0xFFFFEB3B), size: 22),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: gameText(14, weight: FontWeight.w700)),
        ),
      ],
    ),
  );
}

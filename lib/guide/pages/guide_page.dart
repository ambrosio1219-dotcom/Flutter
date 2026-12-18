import 'package:material_ui/material_ui.dart';

import '../../core/models/run_models.dart';
import '../../core/routes.dart';
import '../../core/widgets/game_ui.dart';

/// 4. 게임 방법. [시작!]을 누르면 연주가 시작된다.
class GuidePage extends StatelessWidget {
  const GuidePage({super.key, required this.setup});
  final RunSetup setup;

  @override
  Widget build(BuildContext context) {
    return GameScreen(
      title: '게임 방법',
      step: '2/6',
      onBack: () => Navigator.of(context).maybePop(),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${setup.song.title} · ${setup.difficulty.label}', style: gameText(20, color: const Color(0xFFFDE68A))),
              Text('정확도 60% 이상이면 클리어!', style: gameText(15, weight: FontWeight.w700)),
              const SizedBox(height: 10),
              const GamePanel(
                child: SizedBox(
                  width: 420,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Tip(icon: Icons.music_note_rounded, text: '노래에 맞춰 노트가 위에서 내려와요'),
                      _Tip(icon: Icons.touch_app_rounded, text: '노트가 하얀 선에 닿을 때 아래 패드를 치세요 (여러 손가락 OK)'),
                      _Tip(icon: Icons.grid_view_rounded, text: '패드: 하이햇 · 스네어 · 킥 · 하이탐 · 로우탐 · 심벌'),
                      _Tip(icon: Icons.star_rounded, text: '딱 맞으면 PERFECT, 조금 어긋나면 GOOD, 놓치면 MISS'),
                      _Tip(icon: Icons.bolt_rounded, text: '연달아 맞히면 콤보! 25콤보마다 점수가 커져요 (최대 2배)'),
                      _Tip(icon: Icons.tune_rounded, text: '박자가 어긋나게 느껴지면 설정 > 박자 맞추기'),
                      _Tip(icon: Icons.keyboard_rounded, text: '컴퓨터: S D F(스페이스) J K L, 일시정지 Esc'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GameButton(
                key: const Key('guide-go'),
                label: '시작!',
                icon: Icons.play_arrow_rounded,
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
        Icon(icon, color: const Color(0xFFFDE68A), size: 22),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: gameText(14, weight: FontWeight.w700)),
        ),
      ],
    ),
  );
}

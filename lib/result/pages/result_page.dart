import 'package:material_ui/material_ui.dart';

import '../../core/models/run_models.dart';
import '../../core/progress_scope.dart';
import '../../core/routes.dart';
import '../../core/widgets/game_ui.dart';
import '../controllers/result_controller.dart';

/// 7. 결과: 클리어면 [보상 받기], 실패면 [다시 도전]/[홈].
class ResultPage extends StatefulWidget {
  const ResultPage({super.key, required this.result});
  final RunResult result;

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  ResultController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller ??= ResultController(ProgressScope.read(context), widget.result)..initialize();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller!;
    final r = c.result;
    final nav = Navigator.of(context);
    return GameScreen(
      title: '결과',
      step: '4/6',
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                r.cleared ? 'STAGE CLEAR!' : 'GAME OVER',
                key: const Key('result-title'),
                style: gameText(40, color: r.cleared ? const Color(0xFFFFEB3B) : const Color(0xFFFF5252)),
              ),
              if (c.isNewBest) Text('새 최고 기록!', style: gameText(18, color: const Color(0xFFFFEB3B))),
              const SizedBox(height: 8),
              GamePanel(
                child: SizedBox(
                  width: 300,
                  child: Column(
                    children: [
                      _Row('점수', '${r.score}'),
                      _Row('달린 거리', '${r.meters}m / ${c.stage.goalMeters}m'),
                      _Row('모은 동전', '${r.coins}'),
                      _Row('쓰러뜨린 적', '${r.kills}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (r.cleared)
                GameButton(
                  key: const Key('result-reward'),
                  label: '보상 받기',
                  icon: Icons.card_giftcard_rounded,
                  color: const Color(0xFF43A047),
                  onTap: () => nav.pushReplacementNamed(AppRoutes.reward, arguments: r),
                )
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    GameButton(
                      key: const Key('result-retry'),
                      label: '다시 도전',
                      icon: Icons.replay_rounded,
                      width: 180,
                      onTap: () => nav.pushReplacementNamed(AppRoutes.play, arguments: r.setup),
                    ),
                    GameButton(
                      key: const Key('result-reward-fail'),
                      label: '동전만 받기',
                      icon: Icons.monetization_on_rounded,
                      width: 180,
                      color: const Color(0xFF607D8B),
                      onTap: () => nav.pushReplacementNamed(AppRoutes.reward, arguments: r),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(child: Text(label, style: gameText(16, weight: FontWeight.w700))),
            Text(value, style: gameText(16)),
          ],
        ),
      );
}

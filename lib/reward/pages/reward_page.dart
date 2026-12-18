import 'package:material_ui/material_ui.dart';

import '../../core/models/run_models.dart';
import '../../core/feedback_scope.dart';
import '../../core/services/game_audio.dart';
import '../../core/progress_scope.dart';
import '../../core/routes.dart';
import '../../core/widgets/game_ui.dart';
import '../controllers/reward_controller.dart';

/// 6. 보상 받기. 클리어했으면 다음은 성공 화면.
class RewardPage extends StatefulWidget {
  const RewardPage({super.key, required this.result});
  final RunResult result;

  @override
  State<RewardPage> createState() => _RewardPageState();
}

class _RewardPageState extends State<RewardPage> {
  RewardController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller ??= RewardController(ProgressScope.read(context), widget.result);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _next() {
    final c = _controller!;
    if (c.result.cleared) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.success, arguments: c.openedSong != null);
    } else {
      AppRoutes.goHome(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller!;
    // 안드로이드 뒤로 가기: 아직 안 받았으면 받고 다음으로 넘어간다.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        c.claim();
        _next();
      },
      child: GameScreen(
        title: '보상',
        step: '5/6',
        showHome: false,
        child: ListenableBuilder(
          listenable: c,
          builder: (context, _) => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.card_giftcard_rounded, size: 64, color: Color(0xFFFFEB3B)),
                  GamePanel(
                    child: SizedBox(
                      width: 300,
                      child: Column(
                        children: [
                          _Line('점수 동전', '+${c.result.coins}'),
                          if (c.bonus > 0) _Line('클리어 보너스', '+${c.bonus}'),
                          const Divider(color: Colors.white54),
                          _Line('합계', '+${c.total}'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (c.claimed && c.openedSong != null)
                    Text('새 곡이 열렸어요!', key: const Key('reward-opened'), style: gameText(16, color: const Color(0xFFFDE68A))),
                  const SizedBox(height: 10),
                  if (!c.claimed)
                    GameButton(
                      key: const Key('reward-claim'),
                      label: '받기',
                      icon: Icons.monetization_on_rounded,
                      color: const Color(0xFFF9A825),
                      onTap: () {
                        c.claim();
                        FeedbackScope.maybeOf(context)?.sfx(Sfx.coin);
                      },
                    )
                  else
                    GameButton(
                      key: const Key('reward-next'),
                      label: c.result.cleared ? '다음' : '홈으로',
                      icon: c.result.cleared ? Icons.arrow_forward_rounded : Icons.home_rounded,
                      onTap: _next,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(label, style: gameText(17, weight: FontWeight.w700)),
      ),
      Text(value, style: gameText(17, color: const Color(0xFFFFEB3B))),
    ],
  );
}

import 'package:material_ui/material_ui.dart';

import '../../core/routes.dart';
import '../../core/widgets/game_ui.dart';

/// 9. 성공! [성공]을 누르면 홈으로 돌아간다.
class SuccessPage extends StatelessWidget {
  const SuccessPage({super.key, this.openedStage});
  final int? openedStage;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) AppRoutes.goHome(context);
      },
      child: GameScreen(
        title: '',
        step: '6/6',
        showHome: false,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.emoji_events_rounded, size: 90, color: Color(0xFFFFEB3B)),
              Text('스테이지 성공!', style: gameText(40, color: const Color(0xFFFFEB3B))),
              if (openedStage != null) Text('다음 스테이지에 도전해 보세요', style: gameText(16, weight: FontWeight.w700)),
              const SizedBox(height: 16),
              GameButton(
                key: const Key('success-ok'),
                label: '성공',
                icon: Icons.check_circle_rounded,
                color: const Color(0xFF43A047),
                onTap: () => AppRoutes.goHome(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

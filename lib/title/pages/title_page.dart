import 'package:material_ui/material_ui.dart';

import '../../core/models/pad_theme.dart';
import '../../core/routes.dart';
import '../../core/widgets/game_ui.dart';

/// 1. 메인(첫 화면): 로고와 [홈] 버튼.
class TitlePage extends StatelessWidget {
  const TitlePage({super.key});

  @override
  Widget build(BuildContext context) {
    return GameScreen(
      title: '',
      showHome: false,
      showCoins: false,
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('DRUM WAVE', style: gameText(54, color: const Color(0xFFFDE68A))),
              Text('노래에 맞춰 치는 드럼 리듬 게임', style: gameText(18, weight: FontWeight.w700)),
              const SizedBox(height: 14),
              const PadRowPreview(theme: PadTheme.defaultTheme),
              const SizedBox(height: 18),
              GameButton(
                key: const Key('title-home'),
                label: '홈',
                icon: Icons.home_rounded,
                onTap: () => Navigator.of(context).pushReplacementNamed(AppRoutes.home),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../core/models/skin.dart';
import '../../core/routes.dart';
import '../../core/widgets/game_ui.dart';
import '../../core/widgets/hero_preview.dart';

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
              Text('HERO DASH', style: gameText(54, color: const Color(0xFFFFEB3B))),
              Text('히어로 대시', style: gameText(22)),
              const SizedBox(height: 8),
              const HeroPreview(skin: Skin.defaultSkin, size: 90),
              const SizedBox(height: 14),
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

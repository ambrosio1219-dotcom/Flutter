import 'package:material_ui/material_ui.dart';

import '../../core/models/skin.dart';
import '../../core/progress_scope.dart';
import '../../core/routes.dart';
import '../../core/widgets/game_ui.dart';
import '../../core/widgets/hero_preview.dart';
import '../controllers/home_controller.dart';

/// 2. 홈: 게임 시작과 다른 화면으로 가는 버튼들.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  HomeController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller ??= HomeController(ProgressScope.read(context))..initialize();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _go(String route) => Navigator.of(context).pushNamed(route);

  @override
  Widget build(BuildContext context) {
    final c = _controller!;
    return GameScreen(
      title: '홈',
      showHome: false,
      child: ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final s = c.state;
          final skin = Skin.byId(ProgressScope.read(context).state.selectedSkin);
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 24,
                runSpacing: 16,
                children: [
                  GamePanel(
                    child: SizedBox(
                      width: 200,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          HeroPreview(skin: skin, size: 70),
                          Text(s.skinName, style: gameText(16)),
                          const SizedBox(height: 6),
                          Text('최고 점수 ${s.bestScore}', style: gameText(14, weight: FontWeight.w700)),
                          Text('스테이지 ${s.unlockedStage}/${s.totalStages} 열림',
                              style: gameText(14, weight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GameButton(
                        key: const Key('home-start'),
                        label: '게임 시작',
                        icon: Icons.play_arrow_rounded,
                        onTap: () => _go(AppRoutes.stage),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _SmallButton(keyName: 'home-shop', label: '상점', icon: Icons.storefront_rounded,
                              onTap: () => _go(AppRoutes.shop)),
                          _SmallButton(keyName: 'home-ranking', label: '기록', icon: Icons.emoji_events_rounded,
                              onTap: () => _go(AppRoutes.ranking)),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _SmallButton(keyName: 'home-chat', label: '채팅', icon: Icons.chat_bubble_rounded,
                              onTap: () => _go(AppRoutes.chat)),
                          _SmallButton(keyName: 'home-settings', label: '설정', icon: Icons.settings_rounded,
                              onTap: () => _go(AppRoutes.settings)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SmallButton extends StatelessWidget {
  const _SmallButton({required this.keyName, required this.label, required this.icon, required this.onTap});
  final String keyName;
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(4),
        child: GameButton(
          key: Key(keyName),
          label: label,
          icon: icon,
          width: 132,
          color: const Color(0xFF3F51B5),
          onTap: onTap,
        ),
      );
}

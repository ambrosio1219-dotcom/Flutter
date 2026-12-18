import 'package:material_ui/material_ui.dart';

import '../../core/models/pad_theme.dart';
import '../../core/progress_scope.dart';
import '../../core/routes.dart';
import '../../core/widgets/game_ui.dart';

/// 2. 홈: 연주 시작과 다른 화면으로 가는 버튼들.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = ProgressScope.of(context).state;
    void go(String route) => Navigator.of(context).pushNamed(route);
    return GameScreen(
      title: '홈',
      showHome: false,
      child: Center(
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
                  width: 230,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PadRowPreview(theme: PadTheme.byId(p.selectedTheme), size: 26),
                      const SizedBox(height: 6),
                      Text(PadTheme.byId(p.selectedTheme).name, style: gameText(16)),
                      const SizedBox(height: 6),
                      Text('최고 점수 ${p.bestOverall}', style: gameText(14, weight: FontWeight.w700)),
                      Text('열린 곡 ${p.unlockedSongs}곡', style: gameText(14, weight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GameButton(
                    key: const Key('home-start'),
                    label: '연주하기',
                    icon: Icons.play_arrow_rounded,
                    onTap: () => go(AppRoutes.songs),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _SmallButton(keyName: 'home-shop', label: '상점', icon: Icons.storefront_rounded,
                          onTap: () => go(AppRoutes.shop)),
                      _SmallButton(keyName: 'home-ranking', label: '기록', icon: Icons.emoji_events_rounded,
                          onTap: () => go(AppRoutes.ranking)),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _SmallButton(keyName: 'home-chat', label: '채팅', icon: Icons.chat_bubble_rounded,
                          onTap: () => go(AppRoutes.chat)),
                      _SmallButton(keyName: 'home-settings', label: '설정', icon: Icons.settings_rounded,
                          onTap: () => go(AppRoutes.settings)),
                    ],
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

class _SmallButton extends StatelessWidget {
  const _SmallButton({required this.keyName, required this.label, required this.icon, required this.onTap});
  final String keyName;
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(4),
        child: GameButton(key: Key(keyName), label: label, icon: icon, width: 132, color: kSecondary, onTap: onTap),
      );
}

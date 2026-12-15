import 'package:material_ui/material_ui.dart';

import '../game/hero_dash_game.dart';

const _shadow = [Shadow(color: Color(0xAA000000), offset: Offset(2, 2), blurRadius: 2)];

TextStyle _txt(double size, {Color color = Colors.white, FontWeight weight = FontWeight.w900}) =>
    TextStyle(color: color, fontSize: size, fontWeight: weight, shadows: _shadow);

/// 플레이 중 위에 뜨는 점수·하트·스테이지·일시정지 버튼.
class HudOverlay extends StatelessWidget {
  const HudOverlay({super.key, required this.game});
  final HeroDashGame game;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<GamePhase>(
      valueListenable: game.phase,
      builder: (context, phase, _) {
        final show = phase == GamePhase.playing || phase == GamePhase.paused;
        return IgnorePointer(
          ignoring: !show,
          child: AnimatedOpacity(
            opacity: show ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: SafeArea(
              child: Stack(
                children: [
                  Positioned(
                    left: 16,
                    top: 10,
                    child: ValueListenableBuilder<int>(
                      valueListenable: game.lives,
                      builder: (_, lives, _) => Row(
                        children: List.generate(
                          3,
                          (i) => Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Icon(
                              i < lives ? Icons.favorite : Icons.favorite_border,
                              color: const Color(0xFFFF5252),
                              size: 28,
                              shadows: _shadow,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: ValueListenableBuilder<int>(
                        valueListenable: game.score,
                        builder: (_, s, _) => Text('$s', style: _txt(34)),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 70,
                    top: 16,
                    child: ValueListenableBuilder<int>(
                      valueListenable: game.stage,
                      builder: (_, s, _) => Text('STAGE $s', style: _txt(18)),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    top: 6,
                    child: _RoundButton(
                      icon: Icons.pause,
                      onTap: game.pauseGame,
                    ),
                  ),
                  ValueListenableBuilder<String?>(
                    valueListenable: game.banner,
                    builder: (_, text, _) => text == null
                        ? const SizedBox.shrink()
                        : Align(
                            alignment: const Alignment(0, -0.35),
                            child: Text(text, style: _txt(44, color: const Color(0xFFFFEB3B))),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 시작 화면, 일시정지, 게임오버 화면.
class ScreensOverlay extends StatelessWidget {
  const ScreensOverlay({super.key, required this.game});
  final HeroDashGame game;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<GamePhase>(
      valueListenable: game.phase,
      builder: (context, phase, _) {
        switch (phase) {
          case GamePhase.playing:
            return const SizedBox.shrink();
          case GamePhase.menu:
            return _Panel(
              onTapAnywhere: game.startGame,
              children: [
                Text('HERO DASH', style: _txt(52, color: const Color(0xFFFFEB3B))),
                const SizedBox(height: 6),
                Text('탭: 점프   ·   공중에서 한 번 더 탭: 대시 공격', style: _txt(16, weight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('적은 밟거나 대시로 쓰러뜨리고, 바위와 가시는 뛰어넘어요', style: _txt(14, weight: FontWeight.w600)),
                const SizedBox(height: 18),
                _BigButton(label: '시작하기', onTap: game.startGame),
                const SizedBox(height: 12),
                ValueListenableBuilder<int>(
                  valueListenable: game.best,
                  builder: (_, b, _) => Text('최고 점수 $b', style: _txt(16, weight: FontWeight.w700)),
                ),
              ],
            );
          case GamePhase.paused:
            return _Panel(
              children: [
                Text('일시정지', style: _txt(40)),
                const SizedBox(height: 18),
                _BigButton(label: '계속하기', onTap: game.resumeGame),
                const SizedBox(height: 10),
                _BigButton(label: '처음부터', onTap: game.startGame, secondary: true),
              ],
            );
          case GamePhase.gameOver:
            return _Panel(
              children: [
                Text('GAME OVER', style: _txt(46, color: const Color(0xFFFF5252))),
                const SizedBox(height: 8),
                Text('점수 ${game.score.value}', style: _txt(30)),
                if (game.newBest)
                  Text('새 최고 기록!', style: _txt(18, color: const Color(0xFFFFEB3B)))
                else
                  Text('최고 점수 ${game.best.value}', style: _txt(16, weight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  '${game.meters}m · 동전 ${game.coins} · 처치 ${game.kills}',
                  style: _txt(15, weight: FontWeight.w600),
                ),
                const SizedBox(height: 18),
                _BigButton(label: '다시 하기', onTap: game.startGame),
              ],
            );
        }
      },
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.children, this.onTapAnywhere});
  final List<Widget> children;
  final VoidCallback? onTapAnywhere;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTapAnywhere,
      child: Container(
        color: const Color(0x88000000),
        alignment: Alignment.center,
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(mainAxisSize: MainAxisSize.min, children: children),
          ),
        ),
      ),
    );
  }
}

class _BigButton extends StatelessWidget {
  const _BigButton({required this.label, required this.onTap, this.secondary = false});
  final String label;
  final VoidCallback onTap;
  final bool secondary;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 200,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: secondary ? const Color(0xFF455A64) : const Color(0xFFE53935),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [BoxShadow(color: Color(0x66000000), offset: Offset(0, 4))],
        ),
        alignment: Alignment.center,
        child: Text(label, style: _txt(22)),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: const BoxDecoration(color: Color(0x55000000), shape: BoxShape.circle),
        child: Icon(icon, color: Colors.white, size: 28),
      ),
    );
  }
}

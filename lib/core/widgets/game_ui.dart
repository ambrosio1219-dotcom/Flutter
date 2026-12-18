import 'package:material_ui/material_ui.dart';

import '../feedback_scope.dart';
import '../models/pad_theme.dart';
import '../models/song.dart';
import '../progress_scope.dart';
import '../routes.dart';

/// 기본 버튼 색 (분홍빛 노을).
const kAccent = Color(0xFFD9467A);

/// 보조 버튼 색.
const kSecondary = Color(0xFF4C4C9D);

const kShadow = [Shadow(color: Color(0xAA000000), offset: Offset(2, 2), blurRadius: 2)];

TextStyle gameText(double size, {Color color = Colors.white, FontWeight weight = FontWeight.w900}) =>
    TextStyle(color: color, fontSize: size, fontWeight: weight, shadows: kShadow);

/// 모든 메뉴 화면의 공통 틀: 새벽 하늘 배경, 위쪽 제목줄(홈 버튼·동전).
class GameScreen extends StatelessWidget {
  const GameScreen({
    super.key,
    required this.title,
    required this.child,
    this.showHome = true,
    this.showCoins = true,
    this.step,
    this.onBack,
  });

  final String title;

  /// 있으면 홈 버튼 앞에 뒤로 가기 버튼을 둔다 (게임 흐름 화면).
  final VoidCallback? onBack;
  final Widget child;
  final bool showHome;
  final bool showCoins;

  /// 게임 흐름 안에서의 단계 표시 (예: '1/7').
  final String? step;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0B1026), Color(0xFF2A2463), Color(0xFF6B3F7A), Color(0xFFE08E79)],
            stops: [0, 0.45, 0.8, 1],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: Row(
                  children: [
                    if (onBack != null) ...[
                      RoundIconButton(
                        key: const Key('nav-back'),
                        icon: Icons.arrow_back_rounded,
                        tooltip: '뒤로',
                        onTap: onBack!,
                      ),
                      const SizedBox(width: 10),
                    ],
                    if (showHome)
                      RoundIconButton(
                        key: const Key('nav-home'),
                        icon: Icons.home_rounded,
                        tooltip: '홈',
                        onTap: () => AppRoutes.goHome(context),
                      ),
                    if (showHome) const SizedBox(width: 10),
                    Expanded(
                      child: Text(title, style: gameText(24), overflow: TextOverflow.ellipsis),
                    ),
                    if (step != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Text(step!, style: gameText(14, weight: FontWeight.w700)),
                      ),
                    if (showCoins) const CoinChip(),
                  ],
                ),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class CoinChip extends StatelessWidget {
  const CoinChip({super.key});

  @override
  Widget build(BuildContext context) {
    final coins = ProgressScope.of(context).state.coins;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: const Color(0x66000000), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.monetization_on, color: Color(0xFFFFC107), size: 20),
          const SizedBox(width: 4),
          Text('$coins', style: gameText(16)),
        ],
      ),
    );
  }
}

/// 큰 게임 버튼.
class GameButton extends StatelessWidget {
  const GameButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.color = kAccent,
    this.width = 220,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap == null
            ? null
            : () {
                FeedbackScope.maybeOf(context)?.tap();
                onTap!();
              },
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: Container(
            width: width,
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [BoxShadow(color: Color(0x66000000), offset: Offset(0, 4))],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[Icon(icon, color: Colors.white, size: 22), const SizedBox(width: 6)],
                Flexible(
                  child: Text(label, style: gameText(20), overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RoundIconButton extends StatelessWidget {
  const RoundIconButton({super.key, required this.icon, required this.onTap, this.tooltip});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: GestureDetector(
        onTap: () {
          FeedbackScope.maybeOf(context)?.tap();
          onTap();
        },
        child: Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(color: Color(0x55000000), shape: BoxShape.circle),
          child: Icon(icon, color: Colors.white, size: 26),
        ),
      ),
    );
  }
}

/// 반투명 카드.
class GamePanel extends StatelessWidget {
  const GamePanel({super.key, required this.child, this.padding = const EdgeInsets.all(14)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: const Color(0x55000000),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x66FFFFFF), width: 2),
      ),
      child: child,
    );
  }
}

/// 패드 6개를 작게 보여 준다 (메인·상점).
class PadRowPreview extends StatelessWidget {
  const PadRowPreview({super.key, required this.theme, this.size = 34});
  final PadTheme theme;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final p in Pad.values)
          Container(
            width: size,
            height: size,
            margin: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: theme.colorOf(p).withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(size * 0.3),
              border: Border.all(color: Colors.white70, width: 1.5),
            ),
          ),
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../core/progress_scope.dart';
import '../../core/widgets/game_ui.dart';
import '../../core/widgets/hero_preview.dart';
import '../controllers/shop_controller.dart';

/// 10. 상점: 동전으로 캐릭터 사기.
class ShopPage extends StatefulWidget {
  const ShopPage({super.key});

  @override
  State<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends State<ShopPage> {
  ShopController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller ??= ShopController(ProgressScope.read(context))..initialize();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller!;
    return GameScreen(
      title: '상점',
      child: ListenableBuilder(
        listenable: c,
        builder: (context, _) => Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final s in c.skins)
                      GamePanel(
                        padding: const EdgeInsets.all(8),
                        child: SizedBox(
                          width: 130,
                          child: Column(
                            children: [
                              HeroPreview(skin: s, size: 60, animate: false),
                              Text(s.name, style: gameText(14, weight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              GameButton(
                                key: Key('shop-${s.id}'),
                                label: c.isSelected(s)
                                    ? '사용 중'
                                    : c.owns(s)
                                        ? '사용하기'
                                        : '${s.price}',
                                icon: c.owns(s) ? null : Icons.monetization_on_rounded,
                                width: 120,
                                color: c.owns(s) ? const Color(0xFF43A047) : const Color(0xFFF9A825),
                                onTap: c.isSelected(s) ? null : () => c.tap(s),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                if (c.message != null) ...[
                  const SizedBox(height: 10),
                  Text(c.message!, key: const Key('shop-message'), style: gameText(16)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

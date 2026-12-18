import 'package:material_ui/material_ui.dart';

import '../../core/progress_scope.dart';
import '../../core/routes.dart';
import '../../core/widgets/game_ui.dart';
import '../../core/widgets/hero_preview.dart';
import '../controllers/character_controller.dart';

/// 4. 캐릭터 고르기. 더 많은 옷은 상점에서.
class CharacterPage extends StatefulWidget {
  const CharacterPage({super.key, required this.stageNumber});
  final int stageNumber;

  @override
  State<CharacterPage> createState() => _CharacterPageState();
}

class _CharacterPageState extends State<CharacterPage> {
  CharacterController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller ??= CharacterController(ProgressScope.read(context), widget.stageNumber)..initialize();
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
      title: '캐릭터 선택',
      step: '2/6',
      onBack: () => Navigator.of(context).maybePop(),
      child: ListenableBuilder(
        listenable: c,
        builder: (context, _) => Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final s in c.owned)
                      Semantics(
                        button: true,
                        selected: s.id == c.selected,
                        label: s.name,
                        child: GestureDetector(
                          key: Key('skin-${s.id}'),
                          onTap: () => c.select(s),
                          child: Container(
                            width: 120,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0x33000000),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: s.id == c.selected ? const Color(0xFFFFEB3B) : Colors.white54,
                                width: s.id == c.selected ? 4 : 2,
                              ),
                            ),
                            child: Column(
                              children: [
                                HeroPreview(skin: s, size: 64, animate: s.id == c.selected),
                                Text(s.name, style: gameText(14, weight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                GameButton(
                  key: const Key('character-next'),
                  label: '다음',
                  icon: Icons.arrow_forward_rounded,
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.guide, arguments: c.setup),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

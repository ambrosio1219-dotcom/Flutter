import 'package:material_ui/material_ui.dart';

import '../../core/progress_scope.dart';
import '../../core/widgets/game_ui.dart';
import '../controllers/ranking_controller.dart';

/// 11. 기록: 스테이지별 최고 점수.
class RankingPage extends StatelessWidget {
  const RankingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = RankingController(ProgressScope.of(context));
    return GameScreen(
      title: '기록',
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: GamePanel(
            child: SizedBox(
              width: 360,
              child: Column(
                children: [
                  for (final (stage, best) in c.rows)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          SizedBox(width: 70, child: Text('STAGE ${stage.number}', style: gameText(14))),
                          Expanded(child: Text(stage.name, style: gameText(15, weight: FontWeight.w700))),
                          Text(best == null ? '-' : '$best점', style: gameText(16, color: const Color(0xFFFFEB3B))),
                        ],
                      ),
                    ),
                  const Divider(color: Colors.white54),
                  Row(
                    children: [
                      Expanded(child: Text('합계', style: gameText(16))),
                      Text('${c.total}점', key: const Key('ranking-total'), style: gameText(18, color: const Color(0xFFFFEB3B))),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('온라인 순위표는 나중에 붙일 예정이에요', style: gameText(12, weight: FontWeight.w500)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

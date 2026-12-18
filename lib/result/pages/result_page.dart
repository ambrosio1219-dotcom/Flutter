import 'package:material_ui/material_ui.dart';

import '../../core/feedback_scope.dart';
import '../../core/models/run_models.dart';
import '../../core/progress_scope.dart';
import '../../core/routes.dart';
import '../../core/services/game_audio.dart';
import '../../core/widgets/game_ui.dart';

/// 5. 결과: 클리어면 [보상 받기], 아니면 [다시 도전]/[동전만 받기].
class ResultPage extends StatefulWidget {
  const ResultPage({super.key, required this.result});
  final RunResult result;

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  bool _isNewBest = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final progress = ProgressScope.read(context);
    final r = widget.result;
    final before = progress.bestOf(r.setup.recordKey);
    _isNewBest = before == null || r.score > before.score;
    final fb = FeedbackScope.maybeOf(context);
    // 화면이 다 그려진 뒤에 기록을 남긴다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      progress.recordBest(r);
      fb?.sfx(r.cleared ? Sfx.clear : Sfx.gameOver);
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final nav = Navigator.of(context);
    void toReward() => nav.pushReplacementNamed(AppRoutes.reward, arguments: r);
    // 보상(동전·다음 곡)을 놓치지 않도록 홈 버튼 대신 보상 화면을 거친다.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) toReward();
      },
      child: GameScreen(
        title: '결과',
        step: '4/6',
        showHome: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 24,
              runSpacing: 10,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      r.cleared ? 'CLEAR!' : 'FAILED',
                      key: const Key('result-title'),
                      style: gameText(34, color: r.cleared ? const Color(0xFFFDE68A) : const Color(0xFFFF8A80)),
                    ),
                    Text(r.rank, key: const Key('result-rank'), style: gameText(80, color: _rankColor(r.rank))),
                    if (r.fullCombo) Text('FULL COMBO', style: gameText(18, color: const Color(0xFF80DEEA))),
                    if (_isNewBest && r.total > 0) Text('새 최고 기록!', style: gameText(16, color: const Color(0xFFFDE68A))),
                  ],
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GamePanel(
                      child: SizedBox(
                        width: 280,
                        child: Column(
                          children: [
                            Text('${r.setup.song.title} · ${r.setup.difficulty.label}', style: gameText(15)),
                            const Divider(color: Colors.white38),
                            _Row('점수', '${r.score}'),
                            _Row('정확도', '${(r.accuracy * 100).toStringAsFixed(1)}%'),
                            _Row('PERFECT', '${r.perfect}'),
                            _Row('GOOD', '${r.good}'),
                            _Row('MISS', '${r.miss}'),
                            _Row('최고 콤보', '${r.maxCombo}'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (r.cleared)
                      GameButton(
                        key: const Key('result-reward'),
                        label: '보상 받기',
                        icon: Icons.card_giftcard_rounded,
                        color: const Color(0xFF2E9D6B),
                        onTap: toReward,
                      )
                    else
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: [
                          GameButton(
                            key: const Key('result-retry'),
                            label: '다시 도전',
                            icon: Icons.replay_rounded,
                            width: 170,
                            onTap: () => nav.pushReplacementNamed(AppRoutes.play, arguments: r.setup),
                          ),
                          GameButton(
                            key: const Key('result-reward-fail'),
                            label: '동전만 받기',
                            icon: Icons.monetization_on_rounded,
                            width: 170,
                            color: kSecondary,
                            onTap: toReward,
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Color _rankColor(String rank) => switch (rank) {
        'S' => const Color(0xFFFDE68A),
        'A' => const Color(0xFFF9A8D4),
        'B' => const Color(0xFF7DD3FC),
        'C' || 'D' => const Color(0xFFA7F3D0),
        _ => const Color(0xFFFF8A80),
      };
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: Row(
          children: [
            Expanded(child: Text(label, style: gameText(15, weight: FontWeight.w700))),
            Text(value, style: gameText(15)),
          ],
        ),
      );
}

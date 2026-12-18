import 'package:material_ui/material_ui.dart';

import '../../core/models/song.dart';
import '../../core/progress_scope.dart';
import '../../core/services/song_service.dart';
import '../../core/widgets/game_ui.dart';
import '../controllers/ranking_controller.dart';

/// 기록: 곡·난이도별 최고 점수와 등급.
class RankingPage extends StatefulWidget {
  const RankingPage({super.key});

  @override
  State<RankingPage> createState() => _RankingPageState();
}

class _RankingPageState extends State<RankingPage> {
  late final Future<List<Song>> _songs = SongService.instance.songs();

  @override
  Widget build(BuildContext context) {
    final c = RankingController(ProgressScope.of(context));
    return GameScreen(
      title: '기록',
      child: FutureBuilder<List<Song>>(
        future: _songs,
        builder: (context, snap) {
          final songs = snap.data ?? const <Song>[];
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: GamePanel(
                child: SizedBox(
                  width: 520,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text('곡', style: gameText(14))),
                          for (final d in Difficulty.values)
                            SizedBox(width: 96, child: Text(d.label, textAlign: TextAlign.center, style: gameText(14))),
                        ],
                      ),
                      const Divider(color: Colors.white38),
                      for (final s in songs)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(s.title, style: gameText(14, weight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                              ),
                              for (final d in Difficulty.values)
                                SizedBox(
                                  width: 96,
                                  child: Text(
                                    switch (c.best(s, d)) {
                                      null => '-',
                                      final b => '${b.rank} ${b.score}',
                                    },
                                    textAlign: TextAlign.center,
                                    style: gameText(14, color: const Color(0xFFFDE68A)),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      const Divider(color: Colors.white38),
                      Row(
                        children: [
                          Expanded(child: Text('합계', style: gameText(16))),
                          Text('${c.total}점', key: const Key('ranking-total'), style: gameText(18, color: const Color(0xFFFDE68A))),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('온라인 순위표는 나중에 붙일 예정이에요', style: gameText(12, weight: FontWeight.w500)),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

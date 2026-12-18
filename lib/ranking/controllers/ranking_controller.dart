import '../../core/controllers/progress_controller.dart';
import '../../core/models/progress.dart';
import '../../core/models/song.dart';

/// 기록: 이 기기에서 세운 곡·난이도별 최고 기록 (온라인 순위표는 나중에).
class RankingController {
  RankingController(this._progress);
  final ProgressController _progress;

  BestRecord? best(Song s, Difficulty d) => _progress.bestOf('${s.id}/${d.name}');

  int get total => _progress.state.best.values.fold(0, (a, b) => a + b.score);
}

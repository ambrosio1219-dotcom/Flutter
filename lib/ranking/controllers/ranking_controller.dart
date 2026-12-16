import '../../core/controllers/progress_controller.dart';
import '../../core/models/stage_info.dart';

/// 기록: 이 기기에서 세운 스테이지별 최고 점수 (온라인 순위표는 나중에).
class RankingController {
  RankingController(this._progress);
  final ProgressController _progress;

  List<(StageInfo, int?)> get rows => [
        for (final s in StageInfo.all) (s, _progress.state.bestByStage[s.number]),
      ];

  int get total => _progress.state.bestByStage.values.fold(0, (a, b) => a + b);
}

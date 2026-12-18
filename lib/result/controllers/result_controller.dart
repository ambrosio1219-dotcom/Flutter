import '../../core/controllers/progress_controller.dart';
import '../../core/models/run_models.dart';
import '../../core/models/stage_info.dart';

/// 결과: 기록을 남기고, 새 최고 점수인지 알려준다.
class ResultController {
  ResultController(this._progress, this.result);
  final ProgressController _progress;
  final RunResult result;
  bool isNewBest = false;

  StageInfo get stage => StageInfo.byNumber(result.setup.stageNumber);

  /// 새 기록인지 먼저 계산만 한다 (화면을 그리는 중에는 저장하지 않는다).
  void initialize() {
    final before = _progress.state.bestByStage[stage.number] ?? 0;
    isNewBest = result.score > before;
  }

  /// 화면이 다 그려진 뒤에 기록을 남긴다.
  void saveBest() => _progress.recordBest(result);
}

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

  void initialize() {
    final before = _progress.state.bestByStage[stage.number] ?? 0;
    isNewBest = result.score > before;
    _progress.recordBest(result);
  }
}

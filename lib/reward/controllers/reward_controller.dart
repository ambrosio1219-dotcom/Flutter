import 'package:flutter/foundation.dart';

import '../../core/controllers/progress_controller.dart';
import '../../core/models/run_models.dart';
import '../../core/models/stage_info.dart';

/// 보상: 모은 동전 + 클리어 보너스를 한 번만 받는다.
class RewardController extends ChangeNotifier {
  RewardController(this._progress, this.result);
  final ProgressController _progress;
  final RunResult result;

  bool claimed = false;
  int? openedStage;

  StageInfo get stage => StageInfo.byNumber(result.setup.stageNumber);
  int get bonus => result.cleared ? stage.clearBonus : 0;
  int get total => result.coins + bonus;

  void claim() {
    if (claimed) return;
    openedStage = _progress.claimReward(result);
    claimed = true;
    notifyListeners();
  }
}

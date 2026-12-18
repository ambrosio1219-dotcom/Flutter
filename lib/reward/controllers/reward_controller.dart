import 'package:flutter/foundation.dart';

import '../../core/controllers/progress_controller.dart';
import '../../core/models/run_models.dart';

/// 보상: 점수 동전 + 클리어 보너스를 한 번만 받는다.
class RewardController extends ChangeNotifier {
  RewardController(this._progress, this.result);
  final ProgressController _progress;
  final RunResult result;

  bool claimed = false;

  /// 새로 열린 곡의 자리(0부터).
  int? openedSong;

  int get bonus => result.clearBonus;
  int get total => result.coins + bonus;

  void claim() {
    if (claimed) return;
    openedSong = _progress.claimReward(result, songIndex: result.setup.songIndex, songCount: result.setup.songCount);
    claimed = true;
    notifyListeners();
  }
}

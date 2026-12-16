import 'package:flutter/foundation.dart';

import '../../core/controllers/progress_controller.dart';
import '../../core/models/stage_info.dart';

/// 스테이지 고르기: 어떤 스테이지가 열렸는지와 최고 점수.
class StageController extends ChangeNotifier {
  StageController(this._progress);
  final ProgressController _progress;

  List<StageInfo> get stages => StageInfo.all;
  bool isOpen(StageInfo s) => _progress.isStageOpen(s.number);
  int best(StageInfo s) => _progress.state.bestByStage[s.number] ?? 0;

  void initialize() => _progress.addListener(notifyListeners);

  @override
  void dispose() {
    _progress.removeListener(notifyListeners);
    super.dispose();
  }
}

import '../../core/models/progress.dart';
import '../../core/models/skin.dart';
import '../../core/models/stage_info.dart';
import '../models/home_model.dart';

/// 진행 상황을 홈 화면용 요약으로 바꾼다.
class HomeService {
  HomeModel summarize(Progress p) => HomeModel(
        coins: p.coins,
        bestScore: p.bestOverall,
        unlockedStage: p.unlockedStage,
        totalStages: StageInfo.all.length,
        skinName: Skin.byId(p.selectedSkin).name,
      );
}

import 'package:flutter/foundation.dart';

import '../models/progress.dart';
import '../models/run_models.dart';
import '../models/skin.dart';
import '../models/stage_info.dart';
import '../services/progress_service.dart';

/// 모든 화면이 함께 쓰는 진행 상황 (동전, 캐릭터, 열린 스테이지, 기록, 설정).
class ProgressController extends ChangeNotifier {
  ProgressController({ProgressService? service}) : _service = service ?? ProgressService();

  final ProgressService _service;
  Progress _state = const Progress();
  bool _loaded = false;

  Progress get state => _state;
  bool get isLoaded => _loaded;

  Future<void> initialize() async {
    _state = await _service.load();
    _loaded = true;
    notifyListeners();
  }

  void _set(Progress p) {
    _state = p;
    notifyListeners();
    _service.save(p);
  }

  bool isStageOpen(int n) => n <= _state.unlockedStage;
  bool ownsSkin(String id) => _state.ownedSkins.contains(id);

  void selectSkin(String id) {
    if (ownsSkin(id)) _set(_state.copyWith(selectedSkin: id));
  }

  /// 동전이 모자라면 false.
  bool buySkin(Skin skin) {
    if (ownsSkin(skin.id) || _state.coins < skin.price) return false;
    _set(_state.copyWith(
      coins: _state.coins - skin.price,
      ownedSkins: {..._state.ownedSkins, skin.id},
      selectedSkin: skin.id,
    ));
    return true;
  }

  /// 결과 화면에서 기록만 남긴다 (보상은 보상 화면에서).
  void recordBest(RunResult r) {
    final best = _state.bestByStage[r.setup.stageNumber] ?? 0;
    if (r.score > best) {
      _set(_state.copyWith(bestByStage: {..._state.bestByStage, r.setup.stageNumber: r.score}));
    }
  }

  /// 보상 받기: 동전을 더하고 다음 스테이지를 연다. 새로 열린 스테이지 번호를 돌려준다.
  int? claimReward(RunResult r) {
    final stage = StageInfo.byNumber(r.setup.stageNumber);
    final gained = r.coins + (r.cleared ? stage.clearBonus : 0);
    int? opened;
    var unlocked = _state.unlockedStage;
    if (r.cleared && stage.number == unlocked && unlocked < StageInfo.all.length) {
      unlocked += 1;
      opened = unlocked;
    }
    _set(_state.copyWith(coins: _state.coins + gained, unlockedStage: unlocked));
    return opened;
  }

  void setSound(bool on) => _set(_state.copyWith(soundOn: on));
  void setVibration(bool on) => _set(_state.copyWith(vibrationOn: on));

  Future<void> resetAll() async {
    await _service.clear();
    _state = const Progress();
    notifyListeners();
  }
}

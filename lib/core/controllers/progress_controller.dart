import 'package:flutter/foundation.dart';

import '../models/pad_theme.dart';
import '../models/progress.dart';
import '../models/run_models.dart';
import '../services/progress_service.dart';

/// 모든 화면이 함께 쓰는 진행 상황 (동전, 패드 색, 열린 곡, 기록, 설정).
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

  /// 곡 목록에서 [index]번째(0부터) 곡을 할 수 있는지.
  bool isSongOpen(int index) => index < _state.unlockedSongs;
  bool ownsTheme(String id) => _state.ownedThemes.contains(id);
  BestRecord? bestOf(String recordKey) => _state.best[recordKey];

  void selectTheme(String id) {
    if (ownsTheme(id)) _set(_state.copyWith(selectedTheme: id));
  }

  /// 동전이 모자라면 false.
  bool buyTheme(PadTheme theme) {
    if (ownsTheme(theme.id) || _state.coins < theme.price) return false;
    _set(_state.copyWith(
      coins: _state.coins - theme.price,
      ownedThemes: {..._state.ownedThemes, theme.id},
      selectedTheme: theme.id,
    ));
    return true;
  }

  /// 결과 화면에서 기록만 남긴다 (보상은 보상 화면에서).
  void recordBest(RunResult r) {
    if (r.quit) return;
    final key = r.setup.recordKey;
    final old = _state.best[key];
    if (old == null || r.score > old.score) {
      _set(_state.copyWith(best: {
        ..._state.best,
        key: BestRecord(
          score: r.score,
          accuracy: r.accuracy,
          rank: r.rank,
          fullCombo: r.fullCombo || (old?.fullCombo ?? false),
        ),
      }));
    } else if (r.fullCombo && !old.fullCombo) {
      _set(_state.copyWith(best: {
        ..._state.best,
        key: BestRecord(score: old.score, accuracy: old.accuracy, rank: old.rank, fullCombo: true),
      }));
    }
  }

  /// 보상 받기: 동전을 더하고, 클리어했으면 다음 곡을 하나 연다.
  /// [songIndex]는 곡 목록에서의 자리, [songCount]는 전체 곡 수.
  /// 새로 열린 곡의 자리(0부터)를 돌려준다.
  int? claimReward(RunResult r, {required int songIndex, required int songCount}) {
    int? opened;
    var unlocked = _state.unlockedSongs;
    if (r.cleared && songIndex >= unlocked - 1 && unlocked < songCount) {
      opened = unlocked;
      unlocked += 1;
    }
    _set(_state.copyWith(coins: _state.coins + r.coins + r.clearBonus, unlockedSongs: unlocked));
    return opened;
  }

  void setSound(bool on) => _set(_state.copyWith(soundOn: on));
  void setVibration(bool on) => _set(_state.copyWith(vibrationOn: on));
  void setLatencyOffset(int ms) => _set(_state.copyWith(latencyOffsetMs: ms.clamp(-300, 400)));
  void setNoteSpeed(double v) => _set(_state.copyWith(noteSpeed: v.clamp(0.6, 2.0)));
  void setMusicVolume(double v) => _set(_state.copyWith(musicVolume: v.clamp(0.0, 1.0)));
  void setDrumVolume(double v) => _set(_state.copyWith(drumVolume: v.clamp(0.0, 1.0)));

  Future<void> resetAll() async {
    await _service.clear();
    _state = const Progress();
    notifyListeners();
  }
}

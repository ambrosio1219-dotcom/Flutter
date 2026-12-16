import '../../core/controllers/progress_controller.dart';

/// 설정: 소리·진동 켜고 끄기, 기록 지우기.
class SettingsController {
  SettingsController(this._progress);
  final ProgressController _progress;

  bool get soundOn => _progress.state.soundOn;
  bool get vibrationOn => _progress.state.vibrationOn;
  void setSound(bool v) => _progress.setSound(v);
  void setVibration(bool v) => _progress.setVibration(v);
  Future<void> reset() => _progress.resetAll();
}

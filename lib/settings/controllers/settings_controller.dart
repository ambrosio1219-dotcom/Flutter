import '../../core/controllers/progress_controller.dart';

/// 설정: 소리·진동, 크기, 노트 속도, 박자 보정, 기록 지우기.
class SettingsController {
  SettingsController(this._progress);
  final ProgressController _progress;

  bool get soundOn => _progress.state.soundOn;
  bool get vibrationOn => _progress.state.vibrationOn;
  double get musicVolume => _progress.state.musicVolume;
  double get drumVolume => _progress.state.drumVolume;
  double get noteSpeed => _progress.state.noteSpeed;
  int get latencyOffsetMs => _progress.state.latencyOffsetMs;

  void setSound(bool v) => _progress.setSound(v);
  void setVibration(bool v) => _progress.setVibration(v);
  void setMusicVolume(double v) => _progress.setMusicVolume(v);
  void setDrumVolume(double v) => _progress.setDrumVolume(v);
  void setNoteSpeed(double v) => _progress.setNoteSpeed((v * 10).round() / 10);
  void nudgeLatency(int deltaMs) => _progress.setLatencyOffset(latencyOffsetMs + deltaMs);
  Future<void> reset() => _progress.resetAll();
}

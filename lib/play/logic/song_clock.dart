/// 곡 시계: 화면 프레임마다 흐른 시간으로 부드럽게 가고,
/// 엔진이 알려 주는 실제 재생 위치에 조금씩 맞춘다.
class SongClock {
  SongClock({double startMs = 0}) : _ms = startMs;

  double _ms;
  bool paused = false;

  /// 이만큼 넘게 어긋나면 바로 맞춘다 (ms).
  static const snapMs = 60.0;

  /// 조금 어긋났을 때 한 프레임에 줄이는 비율.
  static const blend = 0.08;

  double get nowMs => _ms;

  /// [dtMs]: 지난 프레임부터 흐른 시간. [audioMs]: 엔진이 알려 준 들리는 위치 (모르면 null).
  void tick(double dtMs, {double? audioMs}) {
    if (paused) return;
    _ms += dtMs;
    if (audioMs == null) return;
    final diff = audioMs - _ms;
    if (diff.abs() > snapMs) {
      _ms = audioMs;
    } else {
      _ms += diff * blend;
    }
  }

  void jumpTo(double ms) => _ms = ms;
}

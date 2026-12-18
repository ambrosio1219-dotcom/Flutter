import '../models/song.dart';
import '../services/feedback_service.dart';
import '../services/game_audio.dart';
import 'progress_controller.dart';

/// 소리·진동: 설정에서 켜 둔 것만 낸다.
class FeedbackController {
  FeedbackController({required this.progress, required this.audio, required this.haptics});

  /// 소리도 진동도 실제로 내지 않는다 (테스트용).
  FeedbackController.silent(ProgressController progress)
    : this(progress: progress, audio: SilentGameAudio(), haptics: SilentHaptics());

  final ProgressController progress;
  final GameAudio audio;
  final Haptics haptics;

  bool get soundOn => progress.state.soundOn;
  bool get vibrationOn => progress.state.vibrationOn;

  Future<void> initialize() => audio.init();

  /// 버튼·결과 효과음 (설정의 '효과음'을 따른다).
  void sfx(Sfx s) {
    if (soundOn) audio.sfx(s);
  }

  void buzz(Buzz b) {
    if (vibrationOn) haptics.buzz(b);
  }

  /// 드럼 패드: 악기 소리이므로 '드럼 크기'만 따른다.
  void pad(Pad p) => audio.pad(p, volume: progress.state.drumVolume);

  /// 버튼을 눌렀을 때.
  void tap() => sfx(Sfx.tap);
}

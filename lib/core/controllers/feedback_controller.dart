import '../models/game_event.dart';
import '../services/feedback_service.dart';
import 'progress_controller.dart';

/// 소리·진동: 설정에서 켜 둔 것만 낸다.
class FeedbackController {
  FeedbackController({required this.progress, required this.sound, required this.haptics});

  /// 소리도 진동도 실제로 내지 않는다 (테스트용).
  FeedbackController.silent(ProgressController progress)
    : this(progress: progress, sound: SilentSoundPlayer(), haptics: SilentHaptics());

  final ProgressController progress;
  final SoundPlayer sound;
  final Haptics haptics;

  bool get soundOn => progress.state.soundOn;
  bool get vibrationOn => progress.state.vibrationOn;

  Future<void> initialize() => sound.preload();

  void sfx(Sfx s) {
    if (soundOn) sound.play(s);
  }

  void buzz(Buzz b) {
    if (vibrationOn) haptics.buzz(b);
  }

  /// 버튼을 눌렀을 때.
  void tap() => sfx(Sfx.tap);

  /// 게임 안에서 일어난 일에 맞는 소리와 진동.
  void onGameEvent(GameEvent e) {
    switch (e) {
      case GameEvent.jump:
        sfx(Sfx.jump);
      case GameEvent.dash:
        sfx(Sfx.dash);
        buzz(Buzz.light);
      case GameEvent.coin:
        sfx(Sfx.coin);
      case GameEvent.kill:
        sfx(Sfx.kill);
        buzz(Buzz.light);
      case GameEvent.hurt:
        sfx(Sfx.hurt);
        buzz(Buzz.heavy);
      case GameEvent.clear:
        sfx(Sfx.clear);
        buzz(Buzz.medium);
      case GameEvent.gameOver:
        sfx(Sfx.gameOver);
        buzz(Buzz.heavy);
    }
  }
}

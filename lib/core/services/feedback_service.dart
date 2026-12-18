import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/services.dart';

/// 효과음 종류. 파일은 assets/audio/<이름>.wav.
enum Sfx { tap, jump, dash, coin, kill, hurt, clear, gameOver }

/// 진동 세기.
enum Buzz { light, medium, heavy }

/// 효과음을 내는 쪽. 테스트에서는 [SilentSoundPlayer]로 바꾼다.
abstract class SoundPlayer {
  Future<void> preload();
  void play(Sfx sfx);
}

/// 진동을 내는 쪽.
abstract class Haptics {
  void buzz(Buzz strength);
}

/// flame_audio로 짧은 효과음을 낸다.
class FlameSoundPlayer implements SoundPlayer {
  static String fileOf(Sfx s) => s == Sfx.gameOver ? 'gameover.wav' : '${s.name}.wav';

  static const _volume = {Sfx.tap: 0.5, Sfx.coin: 0.45, Sfx.jump: 0.55};

  @override
  Future<void> preload() async {
    try {
      await FlameAudio.audioCache.loadAll(Sfx.values.map(fileOf).toList());
    } catch (_) {
      // 소리를 못 불러와도 게임은 계속된다.
    }
  }

  @override
  void play(Sfx sfx) {
    unawaited(FlameAudio.play(fileOf(sfx), volume: _volume[sfx] ?? 0.7).then((_) {}, onError: (Object _) {}));
  }
}

/// 휴대폰의 기본 진동(햅틱). 웹에서는 아무 일도 없다.
class SystemHaptics implements Haptics {
  @override
  void buzz(Buzz strength) {
    switch (strength) {
      case Buzz.light:
        HapticFeedback.lightImpact();
      case Buzz.medium:
        HapticFeedback.mediumImpact();
      case Buzz.heavy:
        HapticFeedback.heavyImpact();
    }
  }
}

class SilentSoundPlayer implements SoundPlayer {
  final List<Sfx> played = [];
  @override
  Future<void> preload() async {}
  @override
  void play(Sfx sfx) => played.add(sfx);
}

class SilentHaptics implements Haptics {
  final List<Buzz> buzzed = [];
  @override
  void buzz(Buzz strength) => buzzed.add(strength);
}

import 'package:flutter/services.dart';

/// 진동 세기.
enum Buzz { tick, light, medium, heavy }

/// 진동을 내는 쪽. 테스트에서는 [SilentHaptics]로 바꾼다.
abstract class Haptics {
  void buzz(Buzz strength);
}

/// 휴대폰의 기본 진동(햅틱). 웹에서는 아무 일도 없다.
class SystemHaptics implements Haptics {
  @override
  void buzz(Buzz strength) {
    switch (strength) {
      case Buzz.tick:
        HapticFeedback.selectionClick();
      case Buzz.light:
        HapticFeedback.lightImpact();
      case Buzz.medium:
        HapticFeedback.mediumImpact();
      case Buzz.heavy:
        HapticFeedback.heavyImpact();
    }
  }
}

class SilentHaptics implements Haptics {
  final List<Buzz> buzzed = [];
  @override
  void buzz(Buzz strength) => buzzed.add(strength);
}

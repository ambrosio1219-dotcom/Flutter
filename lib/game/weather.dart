import 'dart:math';

/// 날씨. 날마다 정해져서 같은 날은 늘 같다. 비는 사흘에 한 번쯤, 몇 시간만 온다.
class Weather {
  /// 그날 그 시각의 비 세기 (0 맑음 ~ 1 굵은 비).
  static double rainAt(int day, double minute) {
    final r = Random(day * 7919 + 13);
    if (r.nextDouble() >= .33) return 0;
    final start = 7 * 60 + r.nextInt(13 * 60);
    final len = 90 + r.nextInt(300);
    final peak = .35 + r.nextDouble() * .5;
    final m = minute;
    if (m < start || m > start + len) return 0;
    // 20분 동안 서서히 오고 서서히 그친다
    final fade = min(1.0, min(m - start, start + len - m) / 20);
    return peak * fade;
  }
}

/// 지금 비 세기 (화면이 쓴다). 게임 시계가 바뀔 때 고친다.
double rainNow = 0;

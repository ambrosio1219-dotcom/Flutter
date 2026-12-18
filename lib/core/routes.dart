import 'package:flutter/widgets.dart';

/// 화면 주소 모음. 동선:
/// 메인 → 홈 → 곡 선택 → 게임 방법 → 연주 → 결과 → 보상 → 성공 → 홈
/// 홈에서 따로: 상점, 기록, 설정(박자 맞추기·크레딧), 채팅 (각 화면에서 홈으로 돌아옴)
class AppRoutes {
  static const title = '/';
  static const home = '/home';
  static const songs = '/songs';
  static const guide = '/guide';
  static const play = '/play';
  static const result = '/result';
  static const reward = '/reward';
  static const success = '/success';
  static const shop = '/shop';
  static const ranking = '/ranking';
  static const settings = '/settings';
  static const calibration = '/calibration';
  static const credits = '/credits';
  static const chat = '/chat';

  /// 쌓인 화면을 닫고 홈으로 돌아간다.
  static void goHome(BuildContext context) {
    final nav = Navigator.of(context);
    var foundHome = false;
    nav.popUntil((route) {
      if (route.settings.name == home) foundHome = true;
      return route.settings.name == home || route.isFirst;
    });
    if (!foundHome) nav.pushReplacementNamed(home);
  }
}

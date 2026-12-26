import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// 게임 설정. 진행 상황과 따로 저장해서, 처음부터 다시 해도 남는다.
class Settings {
  /// 효과음 크기 0~1.
  double sfx = .7;

  /// 배경 음악을 틀지.
  bool music = true;

  /// 빗소리 크기 0~1.
  double rain = .5;

  /// 물건에 다가가면 시점이 그쪽으로 다가가는지.
  bool closeUp = true;

  /// 물건 위 화살표: true면 늘 은은하게, false면 걸을 때와 가까이 갔을 때만.
  bool arrowsAlways = true;

  /// 하루가 흐르는 빠르기 배율 (0.6 느리게, 1 보통, 1.5 빠르게).
  double daySpeed = 1;

  /// 새 게임 초반 알림 가이드를 보일지.
  bool guide = true;

  Map<String, Object> toJson() => {
    'sfx': sfx,
    'music': music,
    'rain': rain,
    'closeUp': closeUp,
    'arrowsAlways': arrowsAlways,
    'daySpeed': daySpeed,
    'guide': guide,
  };

  static Settings fromJson(Map<String, dynamic> j) {
    final s = Settings();
    double d(String k, double def, double lo, double hi) {
      final v = j[k];
      return v is num ? v.toDouble().clamp(lo, hi) : def;
    }

    bool b(String k, bool def) => j[k] is bool ? j[k] as bool : def;
    s.sfx = d('sfx', s.sfx, 0, 1);
    s.rain = d('rain', s.rain, 0, 1);
    s.daySpeed = d('daySpeed', s.daySpeed, .5, 2);
    s.music = b('music', s.music);
    s.closeUp = b('closeUp', s.closeUp);
    s.arrowsAlways = b('arrowsAlways', s.arrowsAlways);
    s.guide = b('guide', s.guide);
    return s;
  }

  String encode() => jsonEncode(toJson());

  static Settings decode(String? raw) {
    if (raw == null || raw.isEmpty) return Settings();
    try {
      final j = jsonDecode(raw);
      if (j is Map<String, dynamic>) return fromJson(j);
    } catch (_) {}
    return Settings();
  }
}

class SettingsStore {
  static const _key = 'dev_life_settings_v1';

  static Future<Settings> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return Settings.decode(prefs.getString(_key));
    } catch (_) {
      return Settings();
    }
  }

  static Future<void> save(Settings s) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, s.encode());
    } catch (_) {}
  }
}

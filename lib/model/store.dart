import 'package:shared_preferences/shared_preferences.dart';

import 'progress.dart';

class ProgressStore {
  static const _key = 'dev_life_progress_v1';

  static Future<Progress> load() async {
    final prefs = await SharedPreferences.getInstance();
    return Progress.decode(prefs.getString(_key));
  }

  /// 저장된 게임이 있는지.
  static Future<bool> exists() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getString(_key) ?? '').isNotEmpty;
  }

  static Future<void> save(Progress p) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, p.encode());
  }
}

import 'package:shared_preferences/shared_preferences.dart';

/// 최고 점수를 기기에 저장한다 (웹에서는 브라우저 저장소).
class ScoreStorage {
  static const _bestKey = 'hero_dash_best_score';

  Future<int> loadBest() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_bestKey) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> saveBest(int score) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_bestKey, score);
    } catch (_) {
      // 저장에 실패해도 게임은 계속된다.
    }
  }
}

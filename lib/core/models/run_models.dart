import 'song.dart';

/// 한 판을 시작할 때 고른 것.
class RunSetup {
  const RunSetup({required this.song, required this.difficulty, this.songIndex = 0, this.songCount = 1});
  final Song song;
  final Difficulty difficulty;

  /// 곡 목록에서의 자리(0부터)와 전체 곡 수: 클리어하면 다음 곡을 연다.
  final int songIndex;
  final int songCount;

  String get recordKey => '${song.id}/${difficulty.name}';
}

/// 판정.
enum Judgement { perfect, good, miss }

/// 한 판이 끝났을 때의 결과.
class RunResult {
  const RunResult({
    required this.setup,
    required this.score,
    required this.perfect,
    required this.good,
    required this.miss,
    required this.maxCombo,
    this.quit = false,
  });

  final RunSetup setup;
  final int score;
  final int perfect;
  final int good;
  final int miss;
  final int maxCombo;

  /// 중간에 그만둔 판.
  final bool quit;

  int get total => perfect + good + miss;

  /// 정확도 0~1 (퍼펙트 1, 굿 0.5).
  double get accuracy => total == 0 ? 0 : (perfect + good * 0.5) / total;

  /// 정확도 60% 이상이면 클리어.
  bool get cleared => !quit && accuracy >= 0.6;

  bool get fullCombo => miss == 0 && total > 0;

  String get rank {
    final a = accuracy;
    if (a >= 0.95) return 'S';
    if (a >= 0.9) return 'A';
    if (a >= 0.8) return 'B';
    if (a >= 0.7) return 'C';
    if (a >= 0.6) return 'D';
    return 'F';
  }

  /// 받는 동전: 점수 1000점마다 1개 + 클리어 보너스.
  int get coins => score ~/ 1000;
  int get clearBonus => cleared ? 20 + (setup.difficulty.index * 15) + (fullCombo ? 30 : 0) : 0;
}

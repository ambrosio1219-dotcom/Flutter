/// 한 판을 시작할 때 고른 것.
class RunSetup {
  const RunSetup({required this.stageNumber, required this.skinId});
  final int stageNumber;
  final String skinId;
}

/// 한 판이 끝났을 때의 결과.
class RunResult {
  const RunResult({
    required this.setup,
    required this.cleared,
    required this.score,
    required this.meters,
    required this.coins,
    required this.kills,
    this.heartBonus = 0,
    this.bestCombo = 0,
  });

  final RunSetup setup;
  final bool cleared;
  final int score;
  final int meters;
  final int coins;
  final int kills;

  /// 클리어할 때 남은 하트로 받은 점수 (score에 이미 들어 있다).
  final int heartBonus;

  /// 한 판에서 가장 길게 이어 간 연속 처치 수.
  final int bestCombo;
}

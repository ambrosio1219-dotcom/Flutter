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
  });

  final RunSetup setup;
  final bool cleared;
  final int score;
  final int meters;
  final int coins;
  final int kills;
}

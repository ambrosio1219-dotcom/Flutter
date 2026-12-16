/// 홈 화면에 보이는 요약.
class HomeModel {
  const HomeModel({
    this.coins = 0,
    this.bestScore = 0,
    this.unlockedStage = 1,
    this.totalStages = 5,
    this.skinName = '',
  });

  final int coins;
  final int bestScore;
  final int unlockedStage;
  final int totalStages;
  final String skinName;
}

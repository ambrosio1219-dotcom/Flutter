/// 히어로 대시의 조정 값을 한곳에 모아 둔 파일.
/// 난이도를 바꿀 때는 여기 숫자만 고치면 된다.
class GameConfig {
  /// 화면 세로를 이 높이(게임 좌표)로 맞춘다.
  static const double worldHeight = 405;

  /// 가로가 이보다 좁으면 위아래에 여백을 두고 이 폭을 보장한다.
  static const double minWorldWidth = 640;

  /// 땅의 윗면 y 좌표.
  static const double groundY = 340;

  /// 주인공의 x 좌표(화면 왼쪽에서의 거리).
  static const double heroX = 140;

  static const double gravity = 2300;
  static const double jumpVelocity = -840;
  static const double stompBounce = -620;

  /// 공중 대시 공격이 이어지는 시간(초).
  static const double dashDuration = 0.28;

  /// 피격 뒤 무적 시간(초).
  static const double hurtInvulnerability = 1.2;

  static const int startLives = 3;

  /// 시작 속도와 스테이지마다 늘어나는 속도(게임 좌표/초).
  static const double startSpeed = 330;
  static const double speedPerStage = 45;
  static const double maxSpeed = 720;

  /// 게임 좌표 40을 1m로 센다.
  static const double unitsPerMeter = 40;

  /// 스테이지 하나의 길이(m).
  static const int stageLengthMeters = 250;

  static const int coinPoints = 10;
  static const int killPoints = 25;

  /// 연속 처치: 이 시간(초) 안에 다음 적을 쓰러뜨리면 콤보가 이어진다.
  static const double comboWindow = 2.5;

  /// 콤보 배수의 최대값 (처치 점수 × 콤보).
  static const int maxComboMultiplier = 5;

  /// 클리어할 때 남은 하트 하나당 점수.
  static const int heartBonusPoints = 100;

  /// 박쥐 높이(땅에서 박쥐 가운데까지). 낮은 박쥐는 서 있으면 언제나 부딪힌다.
  static const double lowBatHeight = 40;
  static const double highBatHeight = 150;

  /// 스테이지별 장애물 비율: 바위, 가시, 슬라임, 박쥐, 동전 줄.
  /// 뒤 스테이지일수록 가시와 박쥐가 늘어난다.
  static const Map<int, SpawnMix> spawnMix = {
    1: SpawnMix(rock: 30, spikes: 0, slime: 34, bat: 8, coins: 28, doubleSlime: 0, highBat: 0),
    2: SpawnMix(rock: 28, spikes: 10, slime: 28, bat: 12, coins: 22, doubleSlime: 0.15, highBat: 0.3),
    3: SpawnMix(rock: 20, spikes: 10, slime: 28, bat: 22, coins: 20, doubleSlime: 0.35, highBat: 0.5),
    4: SpawnMix(rock: 18, spikes: 20, slime: 24, bat: 18, coins: 20, doubleSlime: 0.4, highBat: 0.5),
    5: SpawnMix(rock: 18, spikes: 18, slime: 24, bat: 22, coins: 18, doubleSlime: 0.5, highBat: 0.5),
  };
}

/// 한 스테이지에서 무엇이 얼마나 자주 나오는지.
class SpawnMix {
  const SpawnMix({
    required this.rock,
    required this.spikes,
    required this.slime,
    required this.bat,
    required this.coins,
    required this.doubleSlime,
    required this.highBat,
  });

  /// 상대 비율 (합이 100일 필요는 없다).
  final int rock, spikes, slime, bat, coins;

  /// 슬라임이 둘 붙어 나올 확률, 박쥐가 높이 날 확률.
  final double doubleSlime, highBat;

  int get total => rock + spikes + slime + bat + coins;
}

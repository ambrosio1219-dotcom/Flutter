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
}

/// 스테이지 하나의 정보.
class StageInfo {
  const StageInfo({
    required this.number,
    required this.name,
    required this.goalMeters,
    required this.startSpeed,
    required this.clearBonus,
  });

  final int number;
  final String name;

  /// 이 거리까지 달리면 클리어.
  final int goalMeters;

  /// 시작 속도(게임 좌표/초). 달리는 동안 조금씩 빨라진다.
  final double startSpeed;

  /// 클리어했을 때 받는 추가 동전.
  final int clearBonus;

  static const all = [
    StageInfo(number: 1, name: '초록 들판', goalMeters: 150, startSpeed: 320, clearBonus: 20),
    StageInfo(number: 2, name: '바위 언덕', goalMeters: 220, startSpeed: 360, clearBonus: 30),
    StageInfo(number: 3, name: '박쥐 동굴', goalMeters: 300, startSpeed: 400, clearBonus: 40),
    StageInfo(number: 4, name: '가시 협곡', goalMeters: 380, startSpeed: 450, clearBonus: 55),
    StageInfo(number: 5, name: '마왕의 성', goalMeters: 480, startSpeed: 500, clearBonus: 80),
  ];

  static StageInfo byNumber(int n) => all[(n - 1).clamp(0, all.length - 1)];
}

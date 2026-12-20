/// 진행 중인 팀 프로젝트. 저장 파일에 들어간다.
class TeamProject {
  TeamProject({
    required this.kind,
    required this.startDay,
    required this.myRole,
    required this.members,
    this.points = 0,
    this.quality = 0,
    this.meetings = 0,
    List<String>? notes,
  }) : notes = notes ?? [];

  /// 프로젝트 종류 id (people.dart 의 teamKinds).
  final String kind;
  final int startDay;

  /// 내가 맡은 역할 (Role 이름).
  final String myRole;

  /// 함께하는 동기 id → 맡은 역할 이름.
  final Map<String, String> members;

  /// 쌓인 진행 점수와 완성도.
  int points;
  int quality;
  int meetings;

  /// 최근 진행 기록 (최근 8줄).
  final List<String> notes;

  void note(String s) {
    notes.insert(0, s);
    while (notes.length > 8) {
      notes.removeLast();
    }
  }

  Map<String, dynamic> toJson() => {
    'kind': kind,
    'start': startDay,
    'me': myRole,
    'members': members,
    'points': points,
    'quality': quality,
    'meetings': meetings,
    'notes': notes,
  };

  static TeamProject? fromJson(Object? j) {
    if (j is! Map) return null;
    final kind = j['kind'];
    final me = j['me'];
    if (kind is! String || me is! String) return null;
    final m = <String, String>{};
    final raw = j['members'];
    if (raw is Map) {
      for (final e in raw.entries) {
        if (e.value is String) m['${e.key}'] = e.value as String;
      }
    }
    int n(String k) => (j[k] as num?)?.toInt() ?? 0;
    return TeamProject(
      kind: kind,
      startDay: n('start'),
      myRole: me,
      members: m,
      points: n('points'),
      quality: n('quality'),
      meetings: n('meetings'),
      notes: ((j['notes'] as List?) ?? const []).whereType<String>().toList(),
    );
  }
}

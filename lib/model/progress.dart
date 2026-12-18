import 'dart:convert';
import 'dart:math';
import 'dart:ui' show Offset;

/// 능력치 네 가지.
enum Stat { front, back, algo, team }

const statNames = {
  Stat.front: '프론트엔드',
  Stat.back: '백엔드',
  Stat.algo: '알고리즘',
  Stat.team: '협업',
};

/// 커리어 단계.
class Career {
  const Career(this.title, this.need);
  final String title;
  final int need; // 능력치 합계
}

const careers = [
  Career('컴공 학생', 0),
  Career('인턴', 12),
  Career('신입 개발자', 30),
  Career('주니어 개발자', 60),
  Career('시니어 개발자', 110),
  Career('테크 리드', 180),
];

/// 하루 시계. 08:00 에 일어나 24:00 에 하루가 끝난다.
class DayClock {
  static const int startMinute = 8 * 60;
  static const int endMinute = 24 * 60;

  /// 실제 1초에 흐르는 게임 분. 16시간 = 약 3분 20초.
  static const double minutesPerSecond = 4.8;

  static String format(int minute) {
    final h = (minute ~/ 60) % 24;
    final m = minute % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  /// 0 = 한밤, 1 = 한낮. 하늘색과 방 밝기에 쓴다.
  static double daylight(int minute) {
    final h = minute / 60.0;
    if (h < 6 || h >= 21) return 0;
    if (h < 9) return (h - 6) / 3;
    if (h < 17) return 1;
    return 1 - (h - 17) / 4;
  }
}

/// 저장되는 진행 상황.
class Progress {
  Progress();

  int day = 1;
  int minute = DayClock.startMinute;
  int money = 0;
  int condition = 80; // 0~100
  final Map<Stat, int> stats = {for (final s in Stat.values) s: 0};
  final Set<String> solved = {};
  final Set<String> learned = {};
  final Map<String, int> wrong = {}; // 오답 노트: 문제 id -> 틀린 횟수
  int petCount = 0;
  int coffeeCount = 0;
  int guitarCount = 0;
  int lastSeenMs = 0;
  bool seenIntro = false;
  int sideProject = 0; // 사이드 프로젝트 레벨
  int inspire = 1; // 쉬면 생기는 영감. 힌트를 공짜로 볼 수 있다.
  int todaySolved = 0;
  int todayRest = 0;
  final Map<Stat, int> todayStats = {};

  /// 산 소품과 놓인 자리 (발밑 가운데).
  final Map<String, Offset> decor = {};

  int get statTotal => stats.values.fold(0, (a, b) => a + b);

  Career get career {
    var c = careers.first;
    for (final k in careers) {
      if (statTotal >= k.need) c = k;
    }
    return c;
  }

  Career? get nextCareer {
    for (final k in careers) {
      if (statTotal < k.need) return k;
    }
    return null;
  }

  void addStat(Stat s, int v) {
    stats[s] = (stats[s] ?? 0) + v;
    todayStats[s] = (todayStats[s] ?? 0) + v;
  }

  void gainInspire() => inspire = min(3, inspire + 1);

  /// 새 하루. 컨디션은 잔 만큼 돌아온다.
  void newDay({required bool slept}) {
    day++;
    minute = DayClock.startMinute;
    condition = slept ? max(condition, 70) + 10 : max(condition, 45);
    condition = condition.clamp(0, 100);
    todaySolved = 0;
    todayRest = 0;
    todayStats.clear();
  }

  void changeCondition(int d) => condition = (condition + d).clamp(0, 100);

  /// 앱을 닫아 둔 동안 사이드 프로젝트가 번 돈. 최대 8시간치.
  int idleIncome(int nowMs) {
    if (lastSeenMs == 0 || sideProject == 0) return 0;
    final hours = min(8.0, max(0, nowMs - lastSeenMs) / 3600000.0);
    return (hours * 6 * sideProject).floor();
  }

  /// 컨디션이 좋을수록 공부 보상이 크다.
  double get focusBonus => condition >= 70 ? 1.5 : (condition >= 35 ? 1.0 : 0.5);

  Map<String, dynamic> toJson() => {
        'day': day,
        'minute': minute,
        'money': money,
        'condition': condition,
        'stats': {for (final e in stats.entries) e.key.name: e.value},
        'solved': solved.toList(),
        'learned': learned.toList(),
        'wrong': wrong,
        'pet': petCount,
        'coffee': coffeeCount,
        'guitar': guitarCount,
        'lastSeen': lastSeenMs,
        'intro': seenIntro,
        'side': sideProject,
        'inspire': inspire,
        'decor': {for (final e in decor.entries) e.key: [e.value.dx.round(), e.value.dy.round()]},
      };

  static Progress fromJson(Map<String, dynamic> j) {
    final p = Progress();
    p.day = (j['day'] as num?)?.toInt() ?? 1;
    p.minute = (j['minute'] as num?)?.toInt() ?? DayClock.startMinute;
    p.money = (j['money'] as num?)?.toInt() ?? 0;
    p.condition = (j['condition'] as num?)?.toInt() ?? 80;
    final st = j['stats'];
    if (st is Map) {
      for (final s in Stat.values) {
        p.stats[s] = (st[s.name] as num?)?.toInt() ?? 0;
      }
    }
    p.solved.addAll(((j['solved'] as List?) ?? const []).cast<String>());
    p.learned.addAll(((j['learned'] as List?) ?? const []).cast<String>());
    final w = j['wrong'];
    if (w is Map) {
      for (final e in w.entries) {
        p.wrong[e.key as String] = (e.value as num).toInt();
      }
    }
    p.petCount = (j['pet'] as num?)?.toInt() ?? 0;
    p.coffeeCount = (j['coffee'] as num?)?.toInt() ?? 0;
    p.guitarCount = (j['guitar'] as num?)?.toInt() ?? 0;
    p.lastSeenMs = (j['lastSeen'] as num?)?.toInt() ?? 0;
    p.seenIntro = j['intro'] == true;
    p.sideProject = (j['side'] as num?)?.toInt() ?? 0;
    p.inspire = (j['inspire'] as num?)?.toInt() ?? 1;
    final d = j['decor'];
    if (d is Map) {
      for (final e in d.entries) {
        final v = e.value;
        if (v is List && v.length == 2) {
          p.decor[e.key as String] = Offset((v[0] as num).toDouble(), (v[1] as num).toDouble());
        }
      }
    }
    return p;
  }

  String encode() => jsonEncode(toJson());

  static Progress decode(String? s) {
    if (s == null || s.isEmpty) return Progress();
    try {
      return fromJson(jsonDecode(s) as Map<String, dynamic>);
    } catch (_) {
      return Progress();
    }
  }
}

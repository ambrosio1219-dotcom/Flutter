import 'dart:convert';
import 'dart:math';
import 'dart:ui' show Offset;

import 'look.dart';
import 'my_app.dart';
import 'team.dart';

/// 능력치 네 가지.
enum Stat { front, back, algo, team }

const statNames = {Stat.front: '프론트엔드', Stat.back: '백엔드', Stat.algo: '알고리즘', Stat.team: '협업'};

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

  /// 초반 알림 가이드 단계. -1이면 가이드 없음 (예전 저장, 끈 경우), 끝나면 guideSteps.length.
  int guideStep = -1;

  /// 오늘 한 일을 남길 때 부르는 곳 (가이드가 듣는다). 저장하지 않는다.
  void Function(String kind, String what)? onLog;
  int sideProject = 0; // 사이드 프로젝트 레벨
  int inspire = 1; // 쉬면 생기는 영감. 힌트를 공짜로 볼 수 있다.
  int todaySolved = 0;
  int todayRest = 0;
  final Map<Stat, int> todayStats = {};

  /// 산 소품과 놓인 자리 (발밑 가운데).
  final Map<String, Offset> decor = {};

  /// 비스듬한 방의 가구 배치 (가구 id → [gx, gy, 돌림]). 없으면 처음 배치.
  Object? furni;

  // ───── 보완 5: 생존 ─────

  /// 배부름 0~100 (100이 배부름). 시간이 지나면 준다.
  double hunger = 80;

  /// 깨끗함 0~100.
  double hygiene = 80;

  /// 피로 0~100 (100이면 쓰러진다). 깨어 있으면 쌓이고 자면 풀린다.
  double fatigue = 10;

  /// 아픈 날이 며칠 남았는지 (0이면 건강).
  int sickDays = 0;

  /// 냉장고에 있는 끼니 수와 약 개수.
  int food = 3;
  int medicine = 0;

  /// 가난하게 시작한 새 게임인지. 예전 저장은 가구를 다 가진 채로 이어 간다.
  bool poorStart = false;

  bool get sick => sickDays > 0;

  /// 기타 연습 경험치 (guitar.dart 의 단계).
  int guitarXp = 0;

  /// 지금 드는 기타 (guitar.dart 의 GuitarModel id). 비면 첫 기타.
  String guitar = '';

  /// 써 본 기타 테크닉.
  final Set<String> techniques = {};

  // ───── 보완 3: 상점·업적·모니터 앱 ─────

  /// 상점에서 산 것 중 방에 놓는 소품이 아닌 것 (장비, 고양이 용품, 리모델링).
  final Set<String> owned = {};

  /// 이룬 업적 id.
  final Set<String> achievements = {};

  /// 지금까지 번 코인 합계 (업적용).
  int totalEarned = 0;
  int jobsDone = 0;
  int reviewsDone = 0;
  int bestReview = 0; // 0~100
  int interviewsDone = 0;
  int bestInterview = 0; // 0~100
  int doodles = 0;
  int buys = 0;

  /// 방 단계 0: 원룸, 1: 새 벽지, 2: 아늑한 작업실.
  int roomLevel = 0;

  /// 진로 (career_path.dart 의 DevPath 이름, 아직 안 골랐으면 '').
  String path = '';

  /// 멘탈 (0~100). 컨디션이 몸이라면 멘탈은 마음. 15 이하면 번아웃.
  int mental = 70;

  /// 번아웃에 빠진 횟수.
  int burnouts = 0;

  /// 밤샌 횟수.
  int allNighters = 0;

  /// 오늘 밤샘 중인지.
  bool allNightTonight = false;

  /// 행사·사건의 결과 표시 (예: 'hackathon_win', 'job_big').
  final Set<String> flags = {};

  /// 본 엔딩들 ('1:backend_big' 처럼 '해:엔딩id').
  final List<String> endings = [];

  /// 지난 사건들 (같은 사건이 너무 자주 나오지 않게).
  final List<String> pastEvents = [];

  bool get burnedOut => mental <= 15;

  void changeMental(int d) {
    // 강철 멘탈은 잃는 멘탈이 절반.
    if (d < 0 && trait == 'steel') d = -((-d + 1) ~/ 2);
    mental = (mental + d).clamp(0, 100);
  }

  /// 캐릭터 겉모습과 특성 (옛 저장 파일은 기본 모습).
  Look look = Look();

  String get trait => look.trait;

  // ───── 3단계: 사람과 바깥 ─────

  /// 만난 사람과 친한 정도 (사람 id → 0~100). 키가 있으면 만난 사이.
  final Map<String, int> bonds = {};

  /// 사람마다 마지막으로 이야기 나눈 날 (하루 한 번만 더 친해진다).
  final Map<String, int> talkedDay = {};

  /// 본 이야기 ('junho:2' 처럼 '사람:단계').
  final Set<String> stories = {};

  /// 진행 중인 팀 프로젝트.
  TeamProject? team;

  /// 끝낸 팀 프로젝트 ('종류:등급').
  final List<String> teamResults = [];

  /// 장소에서 한 일 횟수 (예: 'lecture', 'office', 'cafe').
  final Map<String, int> counts = {};

  void count(String k, [int by = 1]) => counts[k] = (counts[k] ?? 0) + by;

  /// 내가 만든 앱들. 마지막이 지금 손대는 앱.
  final List<MyApp> apps = [];

  /// 오늘 한 일 (일기에 쓰인다). "종류|내용" 꼴.
  final List<String> todayLog = [];

  /// 지난 일기 (날 → 글).
  final Map<int, String> diary = {};

  /// 선배 메신저 대화 (최근 60개). [누가, 말] — 누가는 'me' 또는 'minji'.
  final List<List<String>> chat = [];

  /// 선배가 기억하는 것: 주제별로 물어본 횟수, 마지막으로 이야기한 날 등.
  final Map<String, int> mentorMem = {};

  /// 오늘의 외주 의뢰 (의뢰 번호들)와 그 의뢰를 만든 날. 끝낸 의뢰 번호.
  final List<int> jobs = [];
  int jobsDay = 0;
  final Set<int> jobsFinished = {};

  /// 오늘 한 일을 남긴다.
  void log(String kind, [String what = '']) {
    todayLog.add('$kind|$what');
    if (todayLog.length > 80) todayLog.removeAt(0);
    onLog?.call(kind, what);
  }

  /// 코인을 번다 (합계도 센다).
  void earn(int coins) {
    money += coins;
    totalEarned += coins;
  }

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
    final wasBurned = burnedOut;
    if (allNightTonight) {
      // 밤샘: 일은 많이 했지만 몸과 마음이 다 지친다.
      allNighters++;
      condition = min(condition, 40);
      changeMental(trait == 'owl' ? -6 : (trait == 'morning' ? -18 : -12));
      allNightTonight = false;
    } else {
      changeMental(slept ? 6 : -6);
    }
    if (!wasBurned && burnedOut) burnouts++;
    if (trait == 'morning') condition += 8;
    condition = condition.clamp(0, 100);
    todaySolved = 0;
    todayRest = 0;
    todayStats.clear();
    todayLog.clear();
  }

  void changeCondition(int d) => condition = (condition + d).clamp(0, 100);

  /// 앱을 닫아 둔 동안 사이드 프로젝트가 번 돈. 최대 8시간치.
  int idleIncome(int nowMs) {
    if (lastSeenMs == 0 || sideProject == 0) return 0;
    final hours = min(8.0, max(0, nowMs - lastSeenMs) / 3600000.0);
    return (hours * 6 * sideProject).floor();
  }

  /// 컨디션이 좋을수록 공부 보상이 크다.
  double get focusBonus => (condition >= 70 ? 1.5 : (condition >= 35 ? 1.0 : 0.5)) * (burnedOut ? .5 : 1) * needsFactor;

  /// 배고픔·피로·아픔·더러움이 공부와 일에 주는 배수.
  double get needsFactor {
    var e = 1.0;
    if (hunger < 20) e *= .7;
    if (fatigue > 80) e *= .6;
    if (sick) e *= .5;
    if (hygiene < 15) e *= .9;
    return e;
  }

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
    'guide': guideStep,
    'side': sideProject,
    'inspire': inspire,
    if (furni != null) 'furni': furni,
    'gxp': guitarXp,
    'gtr': guitar,
    'tech': techniques.toList(),
    'needs': [hunger.round(), hygiene.round(), fatigue.round(), sickDays, food, medicine, poorStart ? 1 : 0],
    'decor': {
      for (final e in decor.entries) e.key: [e.value.dx.round(), e.value.dy.round()],
    },
    'owned': owned.toList(),
    'ach': achievements.toList(),
    'earned': totalEarned,
    'jobsDone': jobsDone,
    'reviews': reviewsDone,
    'bestReview': bestReview,
    'interviews': interviewsDone,
    'bestInterview': bestInterview,
    'doodles': doodles,
    'buys': buys,
    'room': roomLevel,
    'todayLog': todayLog,
    'diary': {for (final e in diary.entries) '${e.key}': e.value},
    'chat': chat,
    'mentor': mentorMem,
    'jobs': jobs,
    'path': path,
    'mental': mental,
    'burnouts': burnouts,
    'allNighters': allNighters,
    'allNight': allNightTonight,
    'flags': flags.toList(),
    'endings': endings,
    'pastEvents': pastEvents,
    'apps': [for (final a in apps) a.toJson()],
    'bonds': bonds,
    'talked': talkedDay,
    'stories': stories.toList(),
    if (team != null) 'team': team!.toJson(),
    'teamResults': teamResults,
    'counts': counts,
    'look': look.toJson(),
    'jobsDay': jobsDay,
    'jobsFinished': jobsFinished.toList(),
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
    p.guideStep = (j['guide'] as num?)?.toInt() ?? -1;
    p.sideProject = (j['side'] as num?)?.toInt() ?? 0;
    p.inspire = (j['inspire'] as num?)?.toInt() ?? 1;
    p.furni = j['furni'];
    p.guitarXp = ((j['gxp'] as num?)?.toInt() ?? 0).clamp(0, 99999);
    p.guitar = j['gtr'] as String? ?? '';
    final tech = j['tech'];
    if (tech is List) p.techniques.addAll(tech.whereType<String>());
    final nd = j['needs'];
    if (nd is List && nd.length >= 7) {
      double d(int i) => ((nd[i] as num?)?.toDouble() ?? 50).clamp(0, 100);
      p.hunger = d(0);
      p.hygiene = d(1);
      p.fatigue = d(2);
      p.sickDays = ((nd[3] as num?)?.toInt() ?? 0).clamp(0, 9);
      p.food = ((nd[4] as num?)?.toInt() ?? 0).clamp(0, 99);
      p.medicine = ((nd[5] as num?)?.toInt() ?? 0).clamp(0, 99);
      p.poorStart = nd[6] == 1;
    }
    final d = j['decor'];
    if (d is Map) {
      for (final e in d.entries) {
        final v = e.value;
        if (v is List && v.length == 2) {
          p.decor[e.key as String] = Offset((v[0] as num).toDouble(), (v[1] as num).toDouble());
        }
      }
    }
    int n(String k) => (j[k] as num?)?.toInt() ?? 0;
    p.owned.addAll(((j['owned'] as List?) ?? const []).whereType<String>());
    p.achievements.addAll(((j['ach'] as List?) ?? const []).whereType<String>());
    p.totalEarned = n('earned');
    p.jobsDone = n('jobsDone');
    p.reviewsDone = n('reviews');
    p.bestReview = n('bestReview');
    p.interviewsDone = n('interviews');
    p.bestInterview = n('bestInterview');
    p.doodles = n('doodles');
    p.buys = n('buys');
    p.roomLevel = n('room').clamp(0, 2);
    p.todayLog.addAll(((j['todayLog'] as List?) ?? const []).whereType<String>());
    final di = j['diary'];
    if (di is Map) {
      for (final e in di.entries) {
        final k = int.tryParse('${e.key}');
        if (k != null && e.value is String) p.diary[k] = e.value as String;
      }
    }
    for (final m in ((j['chat'] as List?) ?? const [])) {
      if (m is List && m.length == 2 && m[0] is String && m[1] is String) p.chat.add([m[0] as String, m[1] as String]);
    }
    final mm = j['mentor'];
    if (mm is Map) {
      for (final e in mm.entries) {
        if (e.value is num) p.mentorMem['${e.key}'] = (e.value as num).toInt();
      }
    }
    p.jobs.addAll(((j['jobs'] as List?) ?? const []).whereType<num>().map((e) => e.toInt()));
    p.jobsDay = n('jobsDay');
    p.path = (j['path'] as String?) ?? '';
    p.mental = ((j['mental'] as num?)?.toInt() ?? 70).clamp(0, 100);
    p.burnouts = (j['burnouts'] as num?)?.toInt() ?? 0;
    p.allNighters = (j['allNighters'] as num?)?.toInt() ?? 0;
    p.allNightTonight = j['allNight'] == true;
    p.flags.addAll(((j['flags'] as List?) ?? const []).whereType<String>());
    p.endings.addAll(((j['endings'] as List?) ?? const []).whereType<String>());
    p.pastEvents.addAll(((j['pastEvents'] as List?) ?? const []).whereType<String>());
    final apps = j['apps'];
    if (apps is List) {
      for (final a in apps) {
        final m = MyApp.fromJson(a);
        if (m != null) p.apps.add(m);
      }
    }
    Map<String, int> intMap(Object? o) => {
      if (o is Map)
        for (final e in o.entries)
          if (e.value is num) '${e.key}': (e.value as num).toInt(),
    };
    p.bonds.addAll(intMap(j['bonds']).map((k, v) => MapEntry(k, v.clamp(0, 100))));
    p.talkedDay.addAll(intMap(j['talked']));
    p.stories.addAll(((j['stories'] as List?) ?? const []).whereType<String>());
    p.team = TeamProject.fromJson(j['team']);
    p.teamResults.addAll(((j['teamResults'] as List?) ?? const []).whereType<String>());
    p.counts.addAll(intMap(j['counts']));
    p.look = Look.fromJson(j['look']);
    p.jobsFinished.addAll(((j['jobsFinished'] as List?) ?? const []).whereType<num>().map((e) => e.toInt()));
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

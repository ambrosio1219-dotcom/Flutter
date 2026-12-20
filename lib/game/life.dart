import 'dart:math';

import '../model/progress.dart';
import 'career_path.dart';
import 'economy.dart';
import 'my_app_sim.dart';
import 'people.dart';

// ───────────────── 인생 달력 ─────────────────

/// 게임 속 1년은 48일: 1학기·여름방학·2학기·겨울방학이 12일씩.
const int daysPerYear = 48;

int yearOf(int day) => (day - 1) ~/ daysPerYear + 1;
int dayInYear(int day) => (day - 1) % daysPerYear + 1;

const seasons = ['1학기', '여름방학', '2학기', '겨울방학'];
String seasonOf(int day) => seasons[(dayInYear(day) - 1) ~/ 12];

/// 학기 중에는 해마다 같은 날 행사가 있다.
class CalendarDay {
  const CalendarDay(this.dayInYear, this.eventId, this.title);
  final int dayInYear;
  final String eventId;
  final String title;
}

const calendar = <CalendarDay>[
  CalendarDay(6, 'midterm', '1학기 중간고사'),
  CalendarDay(11, 'final', '1학기 기말고사'),
  CalendarDay(17, 'hackathon', '여름 해커톤'),
  CalendarDay(22, 'intern_apply', '인턴 지원 마감'),
  CalendarDay(29, 'midterm', '2학기 중간고사'),
  CalendarDay(32, 'conference', '개발자 컨퍼런스'),
  CalendarDay(35, 'final', '2학기 기말고사'),
  CalendarDay(40, 'jobfair', '공채 면접'),
  CalendarDay(46, 'demo', '졸업 작품 발표'),
];

/// 오늘의 달력 행사 (없으면 null).
CalendarDay? calendarToday(int day) {
  final d = dayInYear(day);
  for (final c in calendar) {
    if (c.dayInYear == d) return c;
  }
  return null;
}

/// 다가오는 행사들 (오늘 포함).
List<(CalendarDay, int)> upcoming(int day, {int count = 4}) {
  final d = dayInYear(day);
  final out = <(CalendarDay, int)>[];
  for (var k = 0; k < daysPerYear && out.length < count; k++) {
    final dd = (d - 1 + k) % daysPerYear + 1;
    for (final c in calendar) {
      if (c.dayInYear == dd) out.add((c, k));
    }
  }
  return out;
}

// ───────────────── 사건 ─────────────────

/// 사건의 선택지. [apply] 는 결과 문장과 걸린 시간(분)을 돌려준다.
class EventChoice {
  const EventChoice(this.label, this.hint, this.apply);
  final String label;
  final String hint;
  final (String, int) Function(Progress p, Random r) apply;
}

class LifeEvent {
  const LifeEvent(this.id, this.title, this.body, this.choices, {this.when, this.scheduled = false});
  final String id;
  final String title;
  final String Function(Progress p) body;
  final List<EventChoice> choices;
  final bool Function(Progress p)? when;
  final bool scheduled;
}

int _sum(Progress p) => p.stats.values.fold(0, (s, v) => s + v);
int _stat(Progress p, Stat s) => p.stats[s] ?? 0;

/// 능력치 합과 컨디션·멘탈로 시험·행사 점수(0~100)를 낸다.
int _score(Progress p, Random r, {int bonus = 0}) {
  final base = 30 + _sum(p) * 1.2 + (p.condition - 50) / 5 + (p.mental - 50) / 5 + bonus + r.nextInt(20) - 10;
  return base.round().clamp(0, 100);
}

String _grade(int s) => s >= 85 ? 'A+' : (s >= 70 ? 'A' : (s >= 55 ? 'B' : (s >= 40 ? 'C' : 'D')));

(String, int) _exam(Progress p, Random r, {required bool cram}) {
  final s = _score(p, r, bonus: cram ? 10 : 0);
  if (cram) {
    p.changeCondition(-15);
    p.changeMental(-6);
  }
  final g = _grade(s);
  p.log('exam', g);
  if (s >= 70) {
    p.earn(30);
    p.changeMental(8);
    p.flags.add('good_grades');
    return ('성적 $g! 장학금 30코인을 받았어요.', 180);
  }
  if (s >= 40) {
    p.changeMental(2);
    return ('성적 $g. 무난하게 넘겼어요.', 180);
  }
  p.changeMental(-10);
  return ('성적 $g… 다음엔 더 준비해야겠어요.', 180);
}

String _bestAppName(Progress p) {
  final rel = p.apps.where((a) => a.released).toList()..sort((a, b) => b.users.compareTo(a.users));
  return rel.isEmpty ? '' : rel.first.name;
}

int _bestAppUsers(Progress p) => p.apps.where((a) => a.released).fold(0, (m, a) => max(m, a.users));

final lifeEvents = <LifeEvent>[
  // ── 달력 행사 ──
  LifeEvent('midterm', '오늘은 시험 날', (p) => '${seasonOf(p.day)} 시험이에요. 어젯밤 공부한 만큼 보일 거예요.', [
    EventChoice('평소대로 보기', '지금 실력 그대로', (p, r) => _exam(p, r, cram: false)),
    EventChoice('아침까지 벼락치기', '점수 조금 더, 컨디션·멘탈 깎임', (p, r) => _exam(p, r, cram: true)),
  ], scheduled: true),
  LifeEvent('final', '기말고사', (p) => '이번 학기 마지막 시험. 끝나면 방학이에요.', [
    EventChoice('평소대로 보기', '지금 실력 그대로', (p, r) => _exam(p, r, cram: false)),
    EventChoice('아침까지 벼락치기', '점수 조금 더, 컨디션·멘탈 깎임', (p, r) => _exam(p, r, cram: true)),
  ], scheduled: true),
  LifeEvent('hackathon', '여름 해커톤', (p) => '24시간 동안 서비스를 만드는 해커톤이 열렸어요. 상금도 있대요.', [
    EventChoice('참가하기', '하루 종일, 컨디션 많이 씀', (p, r) {
      final s = _score(p, r, bonus: _stat(p, Stat.team) + (p.path.isNotEmpty ? 5 : 0));
      p.changeCondition(-30);
      if (s >= 75) {
        p.earn(80);
        p.flags.add('hackathon_win');
        p.changeMental(15);
        p.addStat(Stat.team, 2);
        p.log('event', '해커톤 대상');
        return ('대상! 상금 80코인과 협업 +2. 심사위원이 명함을 줬어요.', 600);
      }
      if (s >= 50) {
        p.earn(30);
        p.addStat(Stat.team, 1);
        p.changeMental(5);
        p.log('event', '해커톤 입상');
        return ('장려상으로 30코인. 팀원들과 연락처를 나눴어요.', 600);
      }
      p.addStat(Stat.team, 1);
      p.changeMental(-5);
      p.log('event', '해커톤 참가');
      return ('상은 못 받았지만 밤새 같이 만든 경험이 남았어요. 협업 +1', 600);
    }),
    EventChoice('이번엔 쉬기', '멘탈 조금 회복', (p, r) {
      p.changeMental(5);
      return ('방에서 빗소리를 들으며 쉬었어요.', 0);
    }),
  ], scheduled: true),
  LifeEvent('intern_apply', '인턴 지원 마감', (p) => '방학 인턴 지원서 마감일이에요. 모의 면접 최고 점수 ${p.bestInterview}점.', [
    EventChoice('지원서 내기', '두 시간, 면접 점수와 실력으로 결과', (p, r) {
      final s = _score(p, r, bonus: p.bestInterview ~/ 5);
      if (s >= 60) {
        p.flags.add('intern_offer');
        p.earn(40);
        p.changeMental(10);
        p.log('event', '인턴 합격');
        return ('인턴 합격! 첫 월급으로 40코인. 회사 경험이 엔딩에 남아요.', 120);
      }
      p.changeMental(-8);
      p.log('event', '인턴 불합격');
      return ('이번엔 떨어졌어요. 모의 면접으로 더 연습해 봐요.', 120);
    }),
    EventChoice('내년에 하기', '', (p, r) => ('지원하지 않았어요.', 0)),
  ], scheduled: true),
  LifeEvent('conference', '개발자 컨퍼런스', (p) => '유명한 개발자들이 발표하는 컨퍼런스. 입장권은 30코인이에요.', [
    EventChoice('다녀오기 (30코인)', '네 시간, 협업 +2, 멘탈 회복', (p, r) {
      if (p.money < 30) return ('돈이 모자라서 온라인 중계로 봤어요. 그래도 배운 게 있어요.', 120);
      p.money -= 30;
      p.addStat(Stat.team, 2);
      p.changeMental(10);
      p.flags.add('conference');
      p.log('event', '컨퍼런스');
      return ('발표를 듣고 질문도 했어요. 협업 +2, 마음이 뜨거워졌어요.', 240);
    }),
    EventChoice('온라인으로 보기', '두 시간, 무료', (p, r) {
      p.addStat(pathInfo(p)?.stat ?? Stat.algo, 1);
      return ('방에서 발표 영상을 봤어요. 능력치 +1', 120);
    }),
  ], scheduled: true),
  LifeEvent('jobfair', '공채 면접', (p) => '가고 싶던 회사의 면접 날. 진로·실력·면접 연습이 모두 보여요.', [
    EventChoice('면접 보러 가기', '반나절, 결과는 엔딩에 남아요', (p, r) {
      final info = pathInfo(p);
      final s = _score(
        p,
        r,
        bonus:
            p.bestInterview ~/ 4 +
            (info == null ? -10 : _stat(p, info.stat) ~/ 2) +
            (p.flags.contains('intern_offer') ? 10 : 0),
      );
      if (s >= 80) {
        p.flags.add('job_big');
        p.changeMental(15);
        p.log('event', '큰 회사 합격');
        return ('합격! 모두가 아는 회사에서 연락이 왔어요.', 300);
      }
      if (s >= 55) {
        p.flags.add('job_small');
        p.changeMental(8);
        p.log('event', '스타트업 합격');
        return ('작지만 단단한 회사에 합격했어요.', 300);
      }
      p.changeMental(-10);
      p.log('event', '면접 탈락');
      return ('이번엔 아쉽게 떨어졌어요. 그래도 내 길은 계속돼요.', 300);
    }),
    EventChoice('가지 않기', '내 앱이나 창업에 집중', (p, r) {
      p.flags.add('skip_jobfair');
      return ('면접 대신 내 일에 집중하기로 했어요.', 0);
    }),
  ], scheduled: true),
  LifeEvent(
    'demo',
    '졸업 작품 발표',
    (p) => _bestAppName(p).isEmpty
        ? '한 해 동안 만든 걸 발표하는 날. 아직 출시한 앱이 없어요.'
        : '한 해 동안 만든 "${_bestAppName(p)}"을(를) 발표하는 날이에요.',
    [
      EventChoice('발표하기', '반나절', (p, r) {
        final users = _bestAppUsers(p);
        final s = _score(p, r, bonus: min(30, users ~/ 30));
        if (s >= 75 && users > 0) {
          p.flags.add('demo_great');
          p.earn(50);
          p.changeMental(12);
          p.log('event', '발표 최우수');
          return ('최우수 작품! 50코인과 박수를 받았어요.', 240);
        }
        p.changeMental(4);
        p.log('event', '졸업 작품 발표');
        return ('떨렸지만 끝까지 발표했어요. 교수님이 고개를 끄덕였어요.', 240);
      }),
    ],
    scheduled: true,
  ),

  // ── 랜덤 사건 ──
  LifeEvent('server_down', '서버가 멈췄어요!', (p) => '새벽에 "${_bestAppName(p)}" 서버가 멈췄다는 제보가 쏟아져요.', [
    EventChoice('지금 바로 고치기', '컨디션 -20, 평점 지킴', (p, r) {
      p.changeCondition(-20);
      p.changeMental(-4);
      for (final a in p.apps.where((a) => a.released)) {
        a.rating = min(5.0, a.rating + .1);
      }
      p.log('event', '서버 장애 복구');
      return ('두 시간 만에 복구! 사용자들이 고맙다고 했어요.', 120);
    }),
    EventChoice('공지만 올리기', '평점·사용자 조금 떨어짐', (p, r) {
      for (final a in p.apps.where((a) => a.released)) {
        a.rating = max(1.0, a.rating - .3);
        a.users = (a.users * .92).round();
      }
      return ('공지를 올리고 잤어요. 아침에 보니 별점이 떨어져 있어요.', 0);
    }),
  ], when: (p) => p.apps.any((a) => a.stage == 1 && a.users >= 30)),
  LifeEvent('laptop', '노트북이 안 켜져요', (p) => '전원 버튼을 눌러도 반응이 없어요. 오늘 할 일이 많은데…', [
    EventChoice('수리 맡기기 (40코인)', '확실하지만 돈이 듦', (p, r) {
      p.money = max(0, p.money - 40);
      return ('수리점에서 고쳐 왔어요. 40코인이 나갔어요.', 90);
    }),
    EventChoice('직접 열어 보기', '반반 확률', (p, r) {
      if (r.nextBool()) {
        p.addStat(Stat.front, 1);
        p.changeMental(6);
        return ('배터리 연결이 빠져 있었어요! 직접 고쳤어요. 능력치 +1', 60);
      }
      p.money = max(0, p.money - 60);
      p.changeMental(-10);
      return ('더 망가졌어요… 결국 수리비 60코인.', 120);
    }),
  ], when: (p) => p.day > 3),
  LifeEvent('big_offer', '갑작스런 큰 외주', (p) => '예전 의뢰인이 급한 큰일을 맡기고 싶대요. 오늘 하루를 다 써야 해요.', [
    EventChoice('맡기 (+60코인)', '하루 종일, 컨디션·멘탈 깎임', (p, r) {
      p.earn(60);
      p.changeCondition(-30);
      p.changeMental(-10);
      p.jobsDone++;
      p.log('job', '급한 큰 외주');
      return ('밤까지 붙잡고 끝냈어요. 60코인!', 480);
    }),
    EventChoice('정중히 거절', '멘탈 지킴', (p, r) {
      p.changeMental(3);
      return ('오늘은 내 페이스대로 하기로 했어요.', 0);
    }),
  ], when: (p) => p.jobsDone >= 2),
  LifeEvent('friend_bday', '친구 생일', (p) => '고등학교 친구 생일 모임에 오라는 연락이 왔어요.', [
    EventChoice('다녀오기', '세 시간, 멘탈 크게 회복', (p, r) {
      p.changeMental(15);
      p.changeCondition(-5);
      p.log('event', '친구 생일');
      return ('오랜만에 실컷 웃었어요. 마음이 가벼워졌어요.', 180);
    }),
    EventChoice('못 간다고 하기', '멘탈 조금 깎임', (p, r) {
      p.changeMental(-5);
      return ('축하 메시지만 보냈어요. 조금 아쉬워요.', 0);
    }),
  ]),
  LifeEvent('cat_sick', '고양이가 밥을 안 먹어요', (p) => '고양이가 아침부터 웅크린 채 밥그릇을 그대로 두었어요.', [
    EventChoice('병원 가기 (30코인)', '두 시간', (p, r) {
      p.money = max(0, p.money - 30);
      p.changeMental(5);
      return ('가벼운 배탈이래요. 약을 먹고 금세 기운을 차렸어요.', 120);
    }),
    EventChoice('하루 지켜보기', '반반 확률', (p, r) {
      if (r.nextBool()) return ('저녁에 슬쩍 밥을 먹었어요. 휴…', 0);
      p.changeMental(-15);
      return ('밤새 걱정하느라 잠을 설쳤어요.', 0);
    }),
  ], when: (p) => p.day > 2),
  LifeEvent('senior_coffee', '민지 선배의 커피', (p) => '민지 선배가 근처에 왔다며 커피 한잔하재요.', [
    EventChoice('나가기', '한 시간, 협업 +1, 멘탈 회복', (p, r) {
      p.addStat(Stat.team, 1);
      p.changeMental(10);
      p.log('chat', '');
      return ('선배가 회사 이야기를 해 줬어요. "${pathInfo(p)?.mentorLine ?? '천천히 가도 괜찮아.'}"', 60);
    }),
    EventChoice('다음에요', '', (p, r) => ('다음에 꼭 보자고 했어요.', 0)),
  ]),
  LifeEvent('scholarship', '장학금 공고', (p) => '열심히 공부한 학생에게 주는 장학금 공고가 떴어요.', [
    EventChoice('신청서 쓰기', '두 시간, +50코인', (p, r) {
      p.earn(50);
      p.log('event', '장학금');
      return ('장학금 50코인을 받았어요!', 120);
    }),
    EventChoice('넘기기', '', (p, r) => ('다른 친구에게 양보했어요.', 0)),
  ], when: (p) => p.solved.length >= 15 && !p.pastEvents.contains('scholarship')),
  LifeEvent('troll_storm', '악플이 몰려왔어요', (p) => '"${_bestAppName(p)}"에 이유 없는 별점 테러가 몰렸어요.', [
    EventChoice('정중한 공지', '멘탈 조금 깎임, 평점 지킴', (p, r) {
      p.changeMental(-5);
      for (final a in p.apps.where((a) => a.stage == 1)) {
        a.rating = min(5.0, a.rating + .1);
      }
      return ('차분한 공지에 오히려 응원 리뷰가 달렸어요.', 30);
    }),
    EventChoice('무시하기', '멘탈 깎임', (p, r) {
      p.changeMental(-10);
      return ('신경 쓰지 않으려 했지만 자꾸 생각나요.', 0);
    }),
    EventChoice('앱 잠시 닫기', '사용자 줄고 마음은 편함', (p, r) {
      for (final a in p.apps.where((a) => a.stage == 1)) {
        a.users = (a.users * .8).round();
      }
      p.changeMental(5);
      return ('하루 쉬고 다시 열었어요.', 0);
    }),
  ], when: (p) => p.apps.any((a) => a.stage == 1 && a.users >= 80)),
  LifeEvent('noise', '윗집 공사 소리', (p) => '아침부터 윗집에서 드릴 소리가 울려요.', [
    EventChoice('이야기하러 가기', '협업 +1', (p, r) {
      p.addStat(Stat.team, 1);
      p.changeMental(3);
      return ('윗집 아저씨가 미안하다며 귤을 주셨어요. 협업 +1', 20);
    }),
    EventChoice('헤드폰 끼고 참기', '컨디션 조금', (p, r) {
      p.changeCondition(owns(p, 'headphones') ? 0 : -8);
      return (owns(p, 'headphones') ? '포근한 헤드폰 덕분에 하나도 안 들려요.' : '머리가 조금 아파요.', 0);
    }),
  ]),
  LifeEvent('opensource', '오픈소스 질문', (p) => '자주 쓰는 오픈소스에 내가 답할 수 있는 질문이 올라왔어요.', [
    EventChoice('답해 주기', '두 시간, 백엔드·협업 +1', (p, r) {
      p.addStat(Stat.back, 1);
      p.addStat(Stat.team, 1);
      p.flags.add('opensource');
      p.log('event', '오픈소스 기여');
      return ('메인테이너가 고맙다며 기여자 목록에 이름을 넣어 줬어요.', 120);
    }),
    EventChoice('넘기기', '', (p, r) => ('누군가 답하겠죠.', 0)),
  ], when: (p) => _sum(p) >= 20),
  LifeEvent('sunny', '비가 그쳤어요', (p) => '창밖으로 오랜만에 해가 났어요. 공기가 맑아요.', [
    EventChoice('한 바퀴 걷기', '한 시간, 멘탈 회복', (p, r) {
      p.changeMental(10);
      p.changeCondition(5);
      p.log('walk', '');
      return ('젖은 길에 햇빛이 반짝였어요. 마음이 맑아졌어요.', 60);
    }),
    EventChoice('창문만 열기', '', (p, r) {
      p.changeMental(3);
      return ('바람이 들어와요.', 0);
    }),
  ]),
  LifeEvent('worry', '민지 선배의 걱정', (p) => '선배가 메신저로 물었어요. "요즘 너무 무리하는 거 아니야?"', [
    EventChoice('오늘은 쉬기', '여덟 시간, 멘탈·컨디션 크게 회복', (p, r) {
      p.changeMental(25);
      p.changeCondition(15);
      return ('하루를 통째로 쉬었어요. 고양이 옆에서 낮잠도 잤어요.', 480);
    }),
    EventChoice('괜찮아요', '멘탈 조금 깎임', (p, r) {
      p.changeMental(-5);
      return ('"괜찮아요"라고 했지만, 사실 조금 지쳤어요.', 0);
    }),
  ], when: (p) => p.mental < 35),
];

LifeEvent? eventById(String id) {
  for (final e in lifeEvents) {
    if (e.id == id) return e;
  }
  return null;
}

/// 오늘 아침의 사건. 달력 행사가 먼저, 아니면 가끔 랜덤 사건.
LifeEvent? morningEvent(Progress p, Random r) {
  final cal = calendarToday(p.day);
  if (cal != null) return eventById(cal.eventId);
  if (p.day < 3) return null;
  // 멘탈이 많이 낮으면 선배가 먼저 걱정해 준다.
  if (p.mental < 35 && !p.pastEvents.take(2).contains('worry')) return eventById('worry');
  if (r.nextInt(100) >= 35) return null;
  final recent = p.pastEvents.take(4).toSet();
  final pool = lifeEvents
      .where((e) => !e.scheduled && e.id != 'worry' && !recent.contains(e.id) && (e.when?.call(p) ?? true))
      .toList();
  if (pool.isEmpty) return null;
  return pool[r.nextInt(pool.length)];
}

void rememberEvent(Progress p, String id) {
  p.pastEvents.insert(0, id);
  while (p.pastEvents.length > 12) {
    p.pastEvents.removeLast();
  }
}

// ───────────────── 엔딩 ─────────────────

class Ending {
  const Ending(this.id, this.title, this.text);
  final String id;
  final String title;
  final String text;
}

/// 한 해가 끝날 때의 엔딩. 진로·실력·행사 결과·내 앱·멘탈로 정해진다.
Ending endingFor(Progress p) {
  final path = pathOf(p);
  final users = _bestAppUsers(p);
  final app = _bestAppName(p);
  final f = p.flags;
  if (p.burnouts >= 3 && p.mental < 40) {
    return const Ending(
      'rest',
      '쉼표',
      '한 해 동안 정말 많이 달렸다. 몸도 마음도 바닥이 나서 잠시 쉬어 가기로 했다.\n고양이와 빗소리만 있는 겨울. 쉬는 것도 실력이라던 선배 말이 이제야 들린다.',
    );
  }
  // 사람과 쌓은 이야기가 길을 바꾸기도 한다.
  final close = peers.where((x) => bondOf(p, x.id) >= 60).length;
  if (path == DevPath.startup && close >= 2 && p.teamResults.length >= 2) {
    return const Ending(
      'friends_company',
      '동기들과 차린 회사',
      '팀플을 함께하던 동기들과 진짜 회사를 차렸다.\n서버는 준호, 화면은 서연, 아이디어는 태민, 테스트는 하나. 각자 잘하는 걸 하니 하루가 빠르다.',
    );
  }
  if (f.contains('minji_promise') && path != DevPath.none && path != DevPath.startup && careerIndex(p) >= 2) {
    return const Ending(
      'minji_team',
      '선배의 팀으로',
      '민지 선배가 꾸린 새 팀에 첫 번째 팀원으로 들어갔다.\n"그때 카페에서 한 약속, 기억하지?" 선배가 웃으며 내 자리에 고양이 스티커를 붙여 줬다.',
    );
  }
  switch (path) {
    case DevPath.startup:
      if (users >= 1500) {
        return Ending(
          'startup_win',
          '창업 성공',
          '"$app"이(가) 입소문을 타고 투자를 받았다.\n원룸 책상에서 시작한 서비스가 이제 작은 사무실을 얻었다. 고양이도 함께 출근한다.',
        );
      }
      if (users >= 300) {
        return Ending(
          'startup_small',
          '작은 회사의 대표',
          '"$app"을(를) 쓰는 사람들이 꾸준히 늘고 있다.\n크진 않지만 내 손으로 만든 회사. 내년엔 동료를 한 명 뽑아 볼 생각이다.',
        );
      }
      return const Ending(
        'startup_learn',
        '실패해도 괜찮아',
        '첫 창업은 생각보다 어려웠다. 사용자는 적었지만 배운 건 많았다.\n다음 아이디어 노트를 펼치며 다시 커피를 내린다.',
      );
    case DevPath.backend:
      if (f.contains('job_big')) {
        return const Ending(
          'backend_big',
          '큰 회사의 백엔드 개발자',
          '모두가 아는 서비스의 서버를 맡게 되었다.\n수백만 명이 쓰는 데이터 뒤에서, 오늘도 쿼리 하나를 꼼꼼히 들여다본다.',
        );
      }
      if (f.contains('job_small')) {
        return const Ending(
          'backend_small',
          '스타트업 백엔드 개발자',
          '작은 팀의 첫 백엔드 개발자가 되었다.\n서버도, 배포도, 장애 대응도 내 몫. 바쁘지만 하루하루가 자란다.',
        );
      }
      if (p.jobsDone >= 10) {
        return const Ending('freelance', '프리랜서 개발자', '외주로 쌓은 신뢰가 일거리를 불러온다.\n원하는 시간에 일하고, 비 오는 날엔 쉬는 프리랜서의 삶.');
      }
    case DevPath.game:
      if (users >= 800 && app.isNotEmpty) {
        return Ending('indie_game', '인디 게임 개발자', '"$app"이(가) 게임 커뮤니티에서 화제가 되었다.\n다음 작품을 기다리는 사람들이 생겼다. 밤마다 새 레벨을 그린다.');
      }
      if (f.contains('job_big') || f.contains('job_small')) {
        return const Ending('game_company', '게임 회사 입사', '어릴 때 하던 게임을 만든 회사에 들어갔다.\n버그 하나 고칠 때마다 누군가의 즐거움을 지키는 기분이다.');
      }
      return const Ending('game_jam', '게임 잼의 단골', '아직 회사는 없지만 게임 잼마다 얼굴을 비춘다.\n48시간 동안 만든 작은 게임들이 하나둘 쌓여 간다.');
    case DevPath.ai:
      if (f.contains('hackathon_win') || _stat(p, Stat.algo) >= 40) {
        return const Ending('ai_lab', '연구실의 막내', '교수님의 제안으로 대학원 연구실에 들어갔다.\n데이터 사이에서 아직 아무도 모르는 답을 찾는 중이다.');
      }
      if (f.contains('job_big') || f.contains('job_small')) {
        return const Ending(
          'ai_startup',
          'AI 스타트업 개발자',
          '데이터를 다루는 스타트업에 합격했다.\n매일 실험하고, 틀리고, 다시 고친다. 숫자가 조금씩 말을 걸어 온다.',
        );
      }
    case DevPath.none:
      break;
  }
  if (path == DevPath.none && close >= 3) {
    return const Ending(
      'good_people',
      '좋은 사람들',
      '진로는 아직 모르겠다. 그래도 곁에 좋은 사람들이 생겼다.\n동기들과 떡볶이를 먹으며 내년 이야기를 한다. 어디로 가든 혼자는 아니다.',
    );
  }
  if (path == DevPath.none) {
    return const Ending('wander', '아직 길을 찾는 중', '진로는 정하지 못했지만, 매일 조금씩 코드를 만졌다.\n급할 것 없다. 내년의 나는 조금 더 알고 있을 테니까.');
  }
  return const Ending('one_more', '한 해 더 공부', '올해는 기초를 다진 해였다.\n아쉬움보다 설렘이 크다. 내년엔 더 멀리 갈 수 있을 것 같다.');
}

/// 한 해의 마지막 날 밤인지.
bool yearEndsTonight(Progress p) => dayInYear(p.day) == daysPerYear;

/// 엔딩을 기록한다.
Ending recordEnding(Progress p) {
  final e = endingFor(p);
  p.endings.add('${yearOf(p.day)}:${e.id}');
  p.log('ending', e.title);
  return e;
}

/// 공부·개발할 때 멘탈이 깎이는 정도.
int studyMentalCost(Progress p) => p.condition < 30 ? 3 : 1;

int totalUsersOf(Progress p) => totalUsers(p);

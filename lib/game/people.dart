import 'dart:math';

import 'economy.dart';
import 'guitar.dart';

import '../model/progress.dart';
import '../model/team.dart';

// ───────────────── 사람들 ─────────────────

/// 팀 프로젝트에서 맡는 역할.
enum Role { plan, design, dev, test }

const roleNames = {Role.plan: '기획', Role.design: '디자인', Role.dev: '개발', Role.test: '테스트'};

Role roleOf(String name) => Role.values.firstWhere((r) => r.name == name, orElse: () => Role.dev);

/// 성격. 팀 프로젝트 결과에 영향을 준다.
enum Trait { steady, careful, bold }

const traitNames = {Trait.steady: '성실', Trait.careful: '꼼꼼', Trait.bold: '즉흥'};
const traitHints = {
  Trait.steady: '매일 비슷하게 꾸준히 해요.',
  Trait.careful: '느리지만 완성도를 높여요.',
  Trait.bold: '날마다 들쭉날쭉. 대박도 사고도 쳐요.',
};

class Person {
  const Person(
    this.id,
    this.name,
    this.who,
    this.trait,
    this.skill,
    this.hair,
    this.shirt,
    this.longHair,
    this.glasses,
  );
  final String id;
  final String name;
  final String who;
  final Trait trait;
  final Map<Role, int> skill; // 1~5
  final int hair;
  final int shirt;
  final bool longHair;
  final bool glasses;
}

const minji = Person(
  'minji',
  '민지 선배',
  '회사 다니는 3년 차 선배. 고양이 사진이 휴대폰에 가득해요.',
  Trait.steady,
  {Role.plan: 4, Role.design: 3, Role.dev: 5, Role.test: 4},
  0xff4a3448,
  0xffc9a0d6,
  true,
  true,
);

/// 학교에서 만나는 동기들 (만나는 순서대로).
const peers = <Person>[
  Person(
    'junho',
    '준호',
    '말수는 적지만 서버 이야기만 나오면 눈이 반짝이는 동기.',
    Trait.steady,
    {Role.plan: 2, Role.design: 1, Role.dev: 5, Role.test: 3},
    0xff2a2133,
    0xff6f8f74,
    false,
    false,
  ),
  Person(
    'seoyeon',
    '서연',
    '화면을 예쁘게 다듬는 게 취미인 동기. 픽셀 하나도 그냥 안 넘겨요.',
    Trait.careful,
    {Role.plan: 3, Role.design: 5, Role.dev: 2, Role.test: 4},
    0xff6b4a36,
    0xfff2a3a0,
    true,
    false,
  ),
  Person(
    'taemin',
    '태민',
    '아이디어가 넘치는 게임 덕후. 마감 전날 밤에 제일 신나요.',
    Trait.bold,
    {Role.plan: 5, Role.design: 3, Role.dev: 3, Role.test: 1},
    0xffd99a4e,
    0xff5d8fc4,
    false,
    false,
  ),
  Person(
    'hana',
    '하나',
    '버그를 귀신같이 찾는 복학생. 오답 노트가 두 권이에요.',
    Trait.careful,
    {Role.plan: 2, Role.design: 2, Role.dev: 3, Role.test: 5},
    0xff3b2f45,
    0xffe0c66a,
    true,
    true,
  ),
];

const people = <Person>[minji, ...peers];

/// 받침에 따라 조사를 붙인다. jo('서연', '과', '와') → '서연과'.
String jo(String word, String withFinal, String withoutFinal) {
  if (word.isEmpty) return word + withoutFinal;
  final c = word.codeUnitAt(word.length - 1);
  final has = c >= 0xAC00 && c <= 0xD7A3 && (c - 0xAC00) % 28 != 0;
  return word + (has ? withFinal : withoutFinal);
}

Person personById(String id) => people.firstWhere((x) => x.id == id, orElse: () => minji);

bool hasMet(Progress p, String id) => id == 'minji' || p.bonds.containsKey(id);

List<Person> metPeers(Progress p) => peers.where((x) => p.bonds.containsKey(x.id)).toList();

int bondOf(Progress p, String id) => p.bonds[id] ?? (id == 'minji' ? 12 : 0);

/// 친해지는 단계 문턱. 넘을 때마다 그 사람의 이야기가 하나씩 열린다.
const bondSteps = [15, 35, 60, 85];

int bondLevel(Progress p, String id) => bondSteps.where((s) => bondOf(p, id) >= s).length;

const bondLabels = ['처음 본 사이', '아는 사이', '친한 사이', '단짝', '둘도 없는 사이'];

String bondLabel(Progress p, String id) => bondLabels[bondLevel(p, id)];

// ───────────────── 이어지는 이야기 ─────────────────

class StoryBeat {
  const StoryBeat(this.person, this.step, this.title, this.text, this.gift, this.apply);
  final String person;
  final int step; // 1~4
  final String title;
  final String text;

  /// 결과로 보여 줄 한 줄.
  final String gift;
  final void Function(Progress p) apply;

  String get key => '$person:$step';
}

final storyBeats = <StoryBeat>[
  // 민지 선배
  StoryBeat(
    'minji',
    1,
    '선배의 첫 회사',
    '민지 선배가 처음 회사에 들어간 날 이야기를 해 줬어요. "첫 주에 서버를 내렸어. 다들 웃으면서 같이 고쳐 줬지."',
    '실수해도 괜찮다는 걸 배웠어요. 멘탈 +6',
    (p) => p.changeMental(6),
  ),
  StoryBeat(
    'minji',
    2,
    '고양이 사진 백 장',
    '선배가 고양이 사진을 끝없이 보여 줘요. 우리 고양이랑 닮았다며 한참 웃었어요.',
    '마음이 말랑해졌어요. 멘탈 +8',
    (p) => p.changeMental(8),
  ),
  StoryBeat(
    'minji',
    3,
    '추천서',
    '"우리 회사 인턴 자리 났어. 내가 추천서 써 줄게." 선배가 사원증 출입 링크를 보내 줬어요.',
    '이제 회사에 들를 수 있어요.',
    (p) => p.flags.add('referral'),
  ),
  StoryBeat(
    'minji',
    4,
    '선배의 꿈',
    '"사실 나, 내 팀을 꾸리고 싶어. 그때 너랑 같이 일하면 좋겠다." 비 오는 카페에서 선배가 조용히 말했어요.',
    '선배와의 약속이 생겼어요. 협업 +2',
    (p) {
      p.flags.add('minji_promise');
      p.addStat(Stat.team, 2);
    },
  ),
  // 준호
  StoryBeat(
    'junho',
    1,
    '백엔드 스터디',
    '준호가 쭈뼛거리며 스터디 단톡방 링크를 내밀었어요. "같이 할래? 사람이 없어서..."',
    '백엔드 +1',
    (p) => p.addStat(Stat.back, 1),
  ),
  StoryBeat('junho', 2, '새벽 두 시의 서버', '과제 서버가 터진 밤, 준호와 통화하면서 같이 로그를 읽었어요. 해 뜰 때쯤 고쳤어요.', '백엔드 +1, 협업 +1', (p) {
    p.addStat(Stat.back, 1);
    p.addStat(Stat.team, 1);
  }),
  StoryBeat(
    'junho',
    3,
    '준호의 고민',
    '"취업할까, 대학원 갈까." 준호가 처음으로 속 이야기를 했어요. 둘이 편의점 앞에서 한참 앉아 있었어요.',
    '서로 기대는 사이가 됐어요. 멘탈 +6',
    (p) => p.changeMental(6),
  ),
  StoryBeat(
    'junho',
    4,
    '같이 만들래?',
    '"나중에 회사 차리면 서버는 내가 맡을게." 준호가 진지하게 말했어요.',
    '준호가 팀 프로젝트에서 더 힘을 내요.',
    (p) => p.flags.add('junho_cofounder'),
  ),
  // 서연
  StoryBeat(
    'seoyeon',
    1,
    '아이콘 선물',
    '서연이 내 앱 아이콘을 픽셀로 다시 그려 줬어요. "이게 훨씬 귀엽잖아."',
    '프론트엔드 +1',
    (p) => p.addStat(Stat.front, 1),
  ),
  StoryBeat('seoyeon', 2, '전시회', '서연이랑 디자인 전시회에 갔어요. 화면 하나에 이렇게 많은 고민이 들어가는 줄 몰랐어요.', '프론트엔드 +1, 멘탈 +4', (p) {
    p.addStat(Stat.front, 1);
    p.changeMental(4);
  }),
  StoryBeat('seoyeon', 3, '솔직한 피드백', '"버튼이 너무 많아. 사람들은 하나만 누르고 싶어 해." 아픈 말이지만 맞는 말이었어요.', '내 앱 평점이 조금 올라요.', (p) {
    for (final a in p.apps) {
      if (a.released) a.rating = min(5.0, a.rating + .2);
    }
    p.addStat(Stat.front, 1);
  }),
  StoryBeat(
    'seoyeon',
    4,
    '디자인은 내가',
    '"네 다음 앱 디자인, 내가 맡을게. 대신 이름에 내 이름 넣어 줘."',
    '서연이 팀 프로젝트 완성도를 더 높여요.',
    (p) => p.flags.add('seoyeon_design'),
  ),
  // 태민
  StoryBeat(
    'taemin',
    1,
    '게임잼 무용담',
    '태민이 48시간 게임잼에서 고양이가 우주를 지키는 게임을 만든 이야기를 신나게 했어요.',
    '영감 +1',
    (p) => p.gainInspire(),
  ),
  StoryBeat(
    'taemin',
    2,
    '망한 게임 열 개',
    '태민이 망한 게임 열 개를 보여 줬어요. "다 망했는데, 다 재밌었어."',
    '실패가 덜 무서워졌어요. 멘탈 +6',
    (p) => p.changeMental(6),
  ),
  StoryBeat('taemin', 3, '아이디어 노트', '태민이 낡은 아이디어 노트를 통째로 빌려 줬어요. 반쯤은 말도 안 되는데 반쯤은 진짜 좋아요.', '알고리즘 +1, 영감 +1', (p) {
    p.addStat(Stat.algo, 1);
    p.gainInspire();
  }),
  StoryBeat(
    'taemin',
    4,
    '우리 둘이 게임 하나',
    '"졸업 전에 우리 둘이 게임 하나 내자. 진짜로." 태민의 눈이 진지했어요.',
    '태민이 팀 프로젝트에서 덜 덜렁대요.',
    (p) => p.flags.add('taemin_promise'),
  ),
  // 하나
  StoryBeat(
    'hana',
    1,
    '복학생의 시간표',
    '하나는 군대에 다녀와서 다시 처음부터 공부 중이래요. "느려도 괜찮아. 대신 안 틀려."',
    '알고리즘 +1',
    (p) => p.addStat(Stat.algo, 1),
  ),
  StoryBeat('hana', 2, '버그 찾기 내기', '하나랑 누가 버그를 먼저 찾나 내기를 했어요. 졌지만 보는 눈이 달라졌어요.', '알고리즘 +1, 영감 +1', (p) {
    p.addStat(Stat.algo, 1);
    p.gainInspire();
  }),
  StoryBeat('hana', 3, '오답 노트 두 권', '하나가 자기 오답 노트를 보여 줬어요. 내가 틀린 문제랑 똑같은 게 있어서 둘 다 웃었어요.', '오답 노트가 하나 정리됐어요. 멘탈 +4', (
    p,
  ) {
    if (p.wrong.isNotEmpty) p.wrong.remove(p.wrong.keys.first);
    p.changeMental(4);
  }),
  StoryBeat(
    'hana',
    4,
    '테스트는 맡겨',
    '"네가 만들면 내가 다 부숴 볼게. 그게 내 사랑 표현이야."',
    '하나가 팀 프로젝트 완성도를 더 높여요.',
    (p) => p.flags.add('hana_qa'),
  ),
];

StoryBeat? storyFor(String person, int step) {
  for (final b in storyBeats) {
    if (b.person == person && b.step == step) return b;
  }
  return null;
}

/// 친한 정도를 바꾸고, 새 단계에 닿으면 그 이야기를 돌려준다 (효과는 이미 적용됨).
List<StoryBeat> addBond(Progress p, String id, int d) {
  final before = bondLevel(p, id);
  if (d > 0 && p.trait == 'social') d = (d * 1.5).round();
  // 며칠 안 씻으면 사람들이 살짝 거리를 둔다.
  if (d > 0 && p.hygiene < 25) d = max(1, d ~/ 2);
  p.bonds[id] = (bondOf(p, id) + d).clamp(0, 100);
  final after = bondLevel(p, id);
  final out = <StoryBeat>[];
  for (var s = before + 1; s <= after; s++) {
    final b = storyFor(id, s);
    if (b == null || p.stories.contains(b.key)) continue;
    p.stories.add(b.key);
    b.apply(p);
    out.add(b);
  }
  return out;
}

/// 처음 만난다. 이미 만났으면 아무것도 안 한다.
bool meet(Progress p, String id) {
  if (p.bonds.containsKey(id)) return false;
  p.bonds[id] = 10;
  return true;
}

/// 아직 못 만난 동기 중 다음 사람.
Person? nextStranger(Progress p) {
  for (final x in peers) {
    if (!p.bonds.containsKey(x.id)) return x;
  }
  return null;
}

// ───────────────── 대화 ─────────────────

const talkTopics = ['요즘 어때?', '같이 공부할래?', '팀플 이야기'];

/// [사람][주제] → 친한 정도(0: 어색, 1: 아는 사이~친한 사이, 2: 단짝 이상)별 대답들.
const _talk = <String, List<List<String>>>{
  'minji': [
    ['나? 오늘도 회의 세 개. 그래도 너 메시지 보니까 좋다.', '요즘 신입 교육 맡았어. 너 생각나더라. 너도 처음엔 다 헤맸잖아.', '솔직히 좀 지쳤어. 근데 너랑 이야기하면 힘이 나. 진짜로.'],
    ['좋지! 막히는 거 있으면 그때그때 물어봐.', '주말에 카페에서 같이 할래? 내가 커피 살게.', '너 요즘 실력 많이 늘었어. 이제 내가 배워야겠다.'],
    ['팀플은 사람이 반이야. 역할부터 확실히 나눠.', '즉흥적인 친구는 마감 일주일 전에 잡아 둬. 경험담이야.', '너희 팀 발표 영상 봤어. 리더 같더라.'],
  ],
  'junho': [
    ['...그냥. 서버 공부해.', '어제 쿼리 하나 최적화했는데 열 배 빨라졌어. 기분 좋아.', '너랑 이야기하면 머리가 정리돼. 고마워.'],
    ['응. 도서관 3층.', '스터디 자료 정리해 놨어. 공유할게.', '오늘도 같이 하자. 너 있으면 집중이 잘 돼.'],
    ['개발 맡으면 꾸준히는 할 수 있어.', '서버는 걱정 마. 매일 조금씩 올릴게.', '너랑 하는 팀플이면 무조건 해.'],
  ],
  'seoyeon': [
    ['요즘 폰트 고르는 중이야. 이게 의외로 어렵다?', '네 앱 화면 봤어. 여백만 조금 늘리면 확 좋아질 듯.', '오늘 하늘 색 봤어? 저 색으로 앱 하나 만들고 싶어.'],
    ['좋아! 대신 카페 가서 하자. 분위기가 중요해.', '나 디자인 알려 줄게, 너 코딩 알려 줘.', '너랑 공부하면 시간 가는 줄 몰라.'],
    ['디자인은 맡겨 줘. 대충은 안 해.', '마감보다 완성도. 근데 마감도 지킬게.', '우리 팀 결과물이 제일 예쁠 거야. 장담해.'],
  ],
  'taemin': [
    ['나 어제 새 게임 아이디어 다섯 개 떠올랐어!', '어제 밤새 게임 만들다가 수업 잤어. 후회는 없어.', '너는 내 아이디어 끝까지 들어 주는 유일한 사람이야.'],
    ['공부...? 게임 만들면서 공부하는 거 어때?', '알고리즘 문제를 게임으로 바꿔 봤어. 같이 풀자!', '오늘은 진지하게 할게. 진짜. 아마도.'],
    ['기획은 나한테 맡겨! 아이디어는 무한이야.', '마감 전날 밤의 나는 무적이야. 믿어 봐.', '이번엔 덜렁대지 않을게. 너랑 약속했잖아.'],
  ],
  'hana': [
    ['오늘 버그 세 개 찾았어. 내 것도 아닌데.', '다시 학교 다니니까 좋아. 너 같은 동기도 생기고.', '너 요즘 실수가 줄었어. 내가 다 보고 있어.'],
    ['좋아. 대신 틀린 문제는 꼭 다시 풀기.', '내 오답 노트 빌려줄게. 소중히 다뤄.', '너랑 공부하면 내가 더 배워. 진짜야.'],
    ['테스트는 나한테. 하나도 안 놓쳐.', '발표 전날엔 무조건 전체 점검하자.', '우리 팀 버그 0개 목표. 할 수 있어.'],
  ],
};

/// 이야기를 나눈다. 하루 첫 대화면 더 친해진다.
(String, List<StoryBeat>) talk(Progress p, String id, int topic, Random r) {
  final lines = _talk[id] ?? _talk['minji']!;
  final lv = bondLevel(p, id);
  final band = lv >= 3 ? 2 : (lv >= 1 ? 1 : 0);
  final text = lines[topic.clamp(0, lines.length - 1)][band];
  if (p.talkedDay[id] == p.day) return (text, const []);
  p.talkedDay[id] = p.day;
  p.log('talk', personById(id).name);
  return (text, addBond(p, id, 5 + r.nextInt(3)));
}

bool talkedToday(Progress p, String id) => p.talkedDay[id] == p.day;

// ───────────────── 팀 프로젝트 ─────────────────

class TeamKind {
  const TeamKind(this.id, this.title, this.blurb, this.days, this.target, this.reward);
  final String id;
  final String title;
  final String blurb;
  final int days;
  final int target;
  final int reward;
}

const teamKinds = <TeamKind>[
  TeamKind('jam', '주말 게임잼', '사흘 동안 작은 게임 하나. 짧고 굵게.', 3, 75, 50),
  TeamKind('class', '수업 팀플: 학식 메뉴 앱', '엿새 뒤 발표. 학점이 걸려 있어요.', 6, 150, 60),
  TeamKind('contest', '공모전: 동네 가게 지도', '아흐레짜리 큰 공모전. 상금이 커요.', 9, 230, 140),
];

TeamKind teamKindOf(String id) => teamKinds.firstWhere((k) => k.id == id, orElse: () => teamKinds.first);

/// 팀에 부를 수 있는 동기 (만났고 조금이라도 친한 사람).
List<Person> recruitable(Progress p) => metPeers(p).where((x) => bondOf(p, x.id) >= 10).toList();

bool canStartTeam(Progress p) => p.team == null && recruitable(p).isNotEmpty;

void startTeam(Progress p, String kind, Role me, Map<String, Role> members) {
  p.team = TeamProject(
    kind: kind,
    startDay: p.day,
    myRole: me.name,
    members: {for (final e in members.entries) e.key: e.value.name},
  )..note('${teamKindOf(kind).title} 시작. 역할을 나눴어요.');
  p.log('teamstart', teamKindOf(kind).title);
}

int teamDaysLeft(Progress p) {
  final t = p.team;
  if (t == null) return 0;
  return max(0, t.startDay + teamKindOf(t.kind).days - p.day);
}

bool teamDue(Progress p) => p.team != null && teamDaysLeft(p) <= 0;

Set<Role> _rolesFilled(TeamProject t) => {roleOf(t.myRole), for (final r in t.members.values) roleOf(r)};

/// 하루 동안 팀원들이 알아서 한 몫. 아침에 부른다. 한 줄 요약을 돌려준다.
String? teamDay(Progress p, Random r) {
  final t = p.team;
  if (t == null || p.day <= t.startDay) return null;
  var gained = 0;
  var q = 0;
  final events = <String>[];
  final filled = _rolesFilled(t);
  for (final e in t.members.entries) {
    final who = personById(e.key);
    final role = roleOf(e.value);
    final skill = who.skill[role] ?? 2;
    var pts = skill * 1.6 * (1 + bondOf(p, who.id) / 200);
    switch (who.trait) {
      case Trait.steady:
        pts *= p.flags.contains('${who.id}_cofounder') ? 1.25 : 1.0;
      case Trait.careful:
        pts *= .85;
        q += 1 + (role == Role.test || role == Role.design ? skill ~/ 3 : 0);
        if (p.flags.contains('seoyeon_design') && who.id == 'seoyeon') q += 1;
        if (p.flags.contains('hana_qa') && who.id == 'hana') q += 1;
      case Trait.bold:
        final calm = p.flags.contains('${who.id}_promise');
        final roll = r.nextDouble();
        if (roll < (calm ? .05 : .18)) {
          pts *= .2;
          q -= 3;
          events.add('${jo(who.name, '이', '가')} 엉뚱한 기능을 넣다가 버그를 냈어요');
        } else if (roll > .8) {
          pts *= 1.9;
          events.add('${jo(who.name, '이', '가')} 밤새 멋진 기능을 넣었어요');
        } else {
          pts *= .5 + r.nextDouble();
        }
    }
    gained += pts.round();
  }
  if (!filled.contains(Role.dev)) gained = (gained * .6).round();
  if (!filled.contains(Role.test)) q -= 1;
  t.points += gained;
  t.quality = (t.quality + q).clamp(-20, 40);
  final line = events.isEmpty ? '팀원들이 하루 동안 진행도를 $gained 올렸어요.' : '${events.first}. 진행도 +$gained';
  t.note('D${p.day}: $line');
  return '팀 프로젝트: $line';
}

/// 내가 한 시간 팀 작업을 한다. 맡은 역할에 맞는 능력치가 높을수록 많이 한다.
int teamWorkHour(Progress p) {
  final t = p.team;
  if (t == null) return 0;
  final role = roleOf(t.myRole);
  final stat = switch (role) {
    Role.plan => p.stats[Stat.team] ?? 0,
    Role.design => p.stats[Stat.front] ?? 0,
    Role.dev => (p.stats[Stat.back] ?? 0) + (p.stats[Stat.algo] ?? 0) ~/ 2,
    Role.test => p.stats[Stat.algo] ?? 0,
  };
  var pts = 7 + min<int>(12, stat ~/ 2);
  if (p.burnedOut) pts = pts ~/ 2;
  t.points += pts;
  if (role == Role.test) t.quality = min(40, t.quality + 1);
  t.note('D${p.day}: 내가 ${roleNames[role]} 작업을 했어요. +$pts');
  p.log('teamwork', teamKindOf(t.kind).title);
  return pts;
}

/// 학교에서 팀 회의. 하루 한 번. 모두 조금씩 친해지고 완성도가 오른다.
(String, List<StoryBeat>) teamMeeting(Progress p) {
  final t = p.team;
  if (t == null) return ('진행 중인 팀 프로젝트가 없어요.', const []);
  final key = 'meet:${p.day}';
  if (p.flags.contains(key)) return ('오늘 회의는 이미 했어요.', const []);
  p.flags.removeWhere((f) => f.startsWith('meet:'));
  p.flags.add(key);
  t.meetings++;
  t.points += 4 * t.members.length;
  t.quality = min(40, t.quality + 3);
  final beats = <StoryBeat>[];
  for (final id in t.members.keys) {
    beats.addAll(addBond(p, id, 3));
  }
  p.addStat(Stat.team, 1);
  t.note('D${p.day}: 팀 회의. 할 일을 다시 맞췄어요.');
  return ('회의로 할 일을 맞췄어요. 진행도 +${4 * t.members.length}, 완성도 +3, 협업 +1', beats);
}

String gradeOf(TeamProject t) {
  final k = teamKindOf(t.kind);
  final score = t.points / k.target * 80 + t.quality;
  if (score >= 95) return 'A';
  if (score >= 75) return 'B';
  if (score >= 55) return 'C';
  return 'D';
}

/// 발표 날. 결과를 내고 팀을 마친다.
(String, List<StoryBeat>) finishTeam(Progress p) {
  final t = p.team;
  if (t == null) return ('', const []);
  final k = teamKindOf(t.kind);
  final g = gradeOf(t);
  final mult = switch (g) {
    'A' => 1.5,
    'B' => 1.0,
    'C' => .6,
    _ => .2,
  };
  final coins = (k.reward * mult).round();
  p.earn(coins);
  p.addStat(Stat.team, g == 'A' ? 3 : (g == 'D' ? 1 : 2));
  final beats = <StoryBeat>[];
  for (final id in t.members.keys) {
    beats.addAll(
      addBond(p, id, switch (g) {
        'A' => 10,
        'B' => 7,
        'C' => 2,
        _ => -6,
      }),
    );
  }
  p.teamResults.add('${k.id}:$g');
  p.team = null;
  p.log('teamdone', '${k.title} $g');
  final names = t.members.keys.map((id) => personById(id).name).join(', ');
  final msg = switch (g) {
    'A' => '발표가 끝나자 박수가 쏟아졌어요. ${jo(names, '과', '와')} 하이파이브!',
    'B' => '무난하게 잘 끝났어요. ${jo(names, '과', '와')} 뒤풀이로 떡볶이를 먹었어요.',
    'C' => '아쉬운 점이 많았지만 끝까지 해냈어요.',
    _ => '발표 중에 데모가 멈췄어요... 다들 말이 없어졌어요.',
  };
  return ('${k.title} 결과: $g\n$msg\n+$coins코인, 협업이 올랐어요.', beats);
}

// ───────────────── 집 밖으로 ─────────────────

class PlaceAction {
  const PlaceAction(this.id, this.label, this.minutes, this.hint, this.apply, {this.when, this.why});
  final String id;
  final String label;
  final int minutes;
  final String hint;

  /// 결과 글, 새로 열린 이야기.
  final (String, List<StoryBeat>) Function(Progress p, Random r) apply;
  final bool Function(Progress p)? when;

  /// 지금 못 할 때 이유.
  final String Function(Progress p)? why;
}

class Place {
  const Place(this.id, this.name, this.blurb, this.opens, this.closes, this.actions);
  final String id;
  final String name;
  final String blurb;
  final int opens; // 분
  final int closes;
  final List<PlaceAction> actions;
}

/// 집에서 장소까지 가는 시간 (분).
const travelMinutes = 20;

bool minjiAtCafe(Progress p) => p.day % 3 == 0;

bool officeOpen(Progress p) => careers.indexOf(p.career) >= 1 || p.flags.contains('referral');

final places = <Place>[
  Place('cafe', '빗소리 카페', '창가 자리에 앉으면 빗소리가 들려요. 집중이 잘 돼요.', 8 * 60, 23 * 60, [
    PlaceAction('focus', '창가에서 집중 작업', 120, '커피값 6코인 · 영감 +2', (p, r) {
      if (p.money < 6) return ('지갑이 비었어요. 커피값 6코인이 필요해요.', const []);
      p.money -= 6;
      p.gainInspire();
      p.gainInspire();
      p.changeCondition(-6);
      p.changeMental(3);
      p.count('cafe');
      p.log('cafe', 'focus');
      if (p.team != null) {
        final pts = teamWorkHour(p) + teamWorkHour(p);
        return ('빗소리를 들으며 팀 작업을 두 시간 했어요. 진행도 +$pts, 영감 +2', const []);
      }
      return ('빗소리를 들으며 두 시간 몰입했어요. 영감 +2, 멘탈 +3', const []);
    }),
    PlaceAction('cake', '케이크와 쉬기', 30, '8코인 · 컨디션·멘탈 회복', (p, r) {
      if (p.money < 8) return ('케이크는 8코인이에요. 다음에 먹자.', const []);
      p.money -= 8;
      p.changeCondition(10);
      p.changeMental(10);
      p.count('cafe');
      p.log('cafe', 'cake');
      return ('달콤한 치즈케이크 한 조각. 컨디션 +10, 멘탈 +10', const []);
    }),
    PlaceAction(
      'minji',
      '민지 선배와 커피',
      40,
      '선배가 쉬는 날에만',
      (p, r) {
        p.changeMental(5);
        p.log('cafe', 'minji');
        final b = addBond(p, 'minji', 8);
        final lines = [
          '"요즘 어때? 무리하지 말고." 선배가 라테를 사 줬어요.',
          '선배가 회사에서 쓰는 단축키를 알려 줬어요. 손이 빨라질 것 같아요.',
          '선배랑 고양이 이야기만 사십 분 했어요. 행복해요.',
        ];
        return ('${lines[r.nextInt(lines.length)]} 민지 선배와 더 친해졌어요.', b);
      },
      when: minjiAtCafe,
      why: (p) => '선배는 사흘에 한 번 (3, 6, 9일...) 카페에 와요.',
    ),
    PlaceAction('watch', '창밖 사람 구경', 15, '무료 · 멘탈 +3', (p, r) {
      p.changeMental(3);
      p.log('cafe', 'watch');
      return (['우산 색이 다 달라요. 저마다의 하루.', '건너편 서점 불빛이 따뜻해요.', '노트북 켠 사람이 나 말고도 셋.'][r.nextInt(3)], const []);
    }),
  ]),
  Place('school', '학교 실습실', '칠판, 사물함, 그리고 동기들. 수업이 끝나도 늘 누군가 남아 있어요.', 9 * 60, 18 * 60, [
    PlaceAction('lecture', '수업 듣기', 120, '컨디션 -8 · 능력치 +1', (p, r) {
      final s = Stat.values[r.nextInt(Stat.values.length)];
      p.addStat(s, 1);
      p.changeCondition(-8);
      p.changeMental(-1);
      p.count('lecture');
      p.log('lecture', statNames[s]!);
      return ('${statNames[s]} 수업을 들었어요. 교수님 농담이 의외로 웃겼어요. ${statNames[s]} +1', const []);
    }),
    PlaceAction('meet', '동기 만나기', 30, '새 동기를 만나거나 친해져요', (p, r) {
      final s = nextStranger(p);
      if (s != null) {
        meet(p, s.id);
        p.log('meet', s.name);
        return ('${jo(s.name, '을', '를')} 처음 만났어요. ${s.who} 이제 모니터 친구 앱에서 이야기할 수 있어요.', const <StoryBeat>[]);
      }
      final met = metPeers(p);
      final who = met[r.nextInt(met.length)];
      p.changeMental(3);
      return ('복도에서 ${jo(who.name, '을', '를')} 만나 수다를 떨었어요.', addBond(p, who.id, 4));
    }),
    PlaceAction(
      'teammeet',
      '팀 회의',
      60,
      '진행도·완성도 오르고 팀원과 친해져요',
      (p, r) => teamMeeting(p),
      when: (p) => p.team != null,
      why: (p) => '진행 중인 팀 프로젝트가 있을 때 할 수 있어요.',
    ),
    PlaceAction('library', '도서관 공부', 60, '컨디션 -5 · 영감 +1', (p, r) {
      p.gainInspire();
      p.changeCondition(-5);
      p.count('library');
      p.log('library');
      return ('조용한 도서관. 책장 넘기는 소리만 들려요. 영감 +1', const []);
    }),
  ]),
  Place('office', '선배네 회사', '통유리 너머로 도시 불빛이 보여요. 키보드 소리가 끊이지 않아요.', 9 * 60, 20 * 60, [
    PlaceAction('work', '인턴 근무', 240, '컨디션 -15 · 코인과 경험', (p, r) {
      final ci = careers.indexOf(p.career);
      final pay = 30 + ci * 10;
      p.earn(pay);
      p.changeCondition(-15);
      p.changeMental(-3);
      final s = [Stat.back, Stat.front, Stat.team][r.nextInt(3)];
      p.addStat(s, 1);
      p.count('office');
      p.log('office', '$pay');
      return ('네 시간 동안 실제 서비스 코드를 만졌어요. +$pay코인, ${statNames[s]} +1', const []);
    }),
    PlaceAction('review', '선배에게 코드 리뷰 받기', 60, '알고리즘 +1 · 민지 선배와 친해져요', (p, r) {
      p.addStat(Stat.algo, 1);
      p.changeMental(-1);
      p.log('office', 'review');
      return ('선배가 내 코드에 댓글을 스무 개 달았어요. 아프지만 배웠어요. 알고리즘 +1', addBond(p, 'minji', 4));
    }),
    PlaceAction('lounge', '사내 카페에서 쉬기', 20, '무료 커피 · 컨디션 +8', (p, r) {
      p.changeCondition(8);
      p.changeMental(2);
      p.log('office', 'lounge');
      return ('회사 커피는 공짜예요. 이게 직장인의 맛. 컨디션 +8', const []);
    }),
  ]),
  // 보완 5: 동네에 생긴 곳
  Place('music', '현음 악기점', '벽마다 기타가 걸려 있어요. 사장님이 한 번 쳐 보라며 웃어요.', 11 * 60, 21 * 60, [
    for (final g in guitarModels)
      PlaceAction(g.id, '${g.brand} ${g.name}', 15, '${g.price}코인 · ${g.effect}', (p, r) {
        final it = shopItem(g.id);
        if (owns(p, g.id)) {
          p.guitar = g.id;
          return ('${g.fullName}을(를) 다시 들었어요. 손에 익은 소리.', const []);
        }
        final why = cantBuy(p, it);
        if (why != null) return ('${g.fullName}: $why', const []);
        buy(p, it);
        return ('${g.fullName}을(를) 샀어요! ${g.blurb} (${g.effect})', const []);
      }),
    PlaceAction('try', '진열된 기타 쳐 보기', 20, '멘탈 +4 · 기타 실력 +1', (p, r) {
      p.changeMental(4);
      p.guitarXp += 1;
      return ('비싼 기타는 역시 소리가 달라요. 언젠가는... 기타 실력 +1', const []);
    }),
  ]),
  Place('store', '편의점', '24시간 불이 켜진 동네 편의점. 비 오는 밤에도 따뜻해요.', 0, 30 * 60, [
    PlaceAction('groceries', '장보기 (5끼)', 10, '15코인 · 냉장고 음식 +5', (p, r) {
      if (p.money < 15) return ('장보기는 15코인이에요. 지갑이 가벼워요.', const []);
      p.money -= 15;
      p.food += 5;
      p.log('store', 'groceries');
      return ('장바구니 가득. 냉장고 음식 +5 (지금 ${p.food}끼)', const []);
    }),
    PlaceAction('kimbap', '삼각김밥 먹기', 10, '4코인 · 배부름 +25', (p, r) {
      if (p.money < 4) return ('삼각김밥 살 돈도 없어요...', const []);
      p.money -= 4;
      p.hunger = min(100, p.hunger + 25);
      p.log('store', 'kimbap');
      return ('참치마요 삼각김밥. 포장 뜯는 데 성공했어요. 배부름 +25', const []);
    }),
    PlaceAction('medicine', '감기약 사기', 5, '8코인 · 집 욕실에서 먹어요', (p, r) {
      if (p.money < 8) return ('감기약은 8코인이에요.', const []);
      p.money -= 8;
      p.medicine++;
      p.log('store', 'medicine');
      return ('감기약을 샀어요. 아플 때 욕실에서 먹어요.', const []);
    }),
    PlaceAction('drink', '따뜻한 캔커피', 5, '3코인 · 컨디션 +4', (p, r) {
      if (p.money < 3) return ('캔커피 하나 살 돈이 없어요.', const []);
      p.money -= 3;
      p.changeCondition(4);
      return ('손이 따뜻해졌어요. 컨디션 +4', const []);
    }),
  ]),
  Place('park', '공원', '비에 젖은 벤치와 나무들. 걸으면 머리가 맑아져요.', 6 * 60, 24 * 60, [
    PlaceAction('sit', '벤치에서 빗소리 듣기', 30, '멘탈 +6 · 영감 +1', (p, r) {
      p.changeMental(6);
      p.gainInspire();
      p.log('park', 'sit');
      return ('우산 위로 떨어지는 빗소리. 마음이 차분해졌어요. 멘탈 +6, 영감 +1', const []);
    }),
    PlaceAction('walk', '공원 한 바퀴 걷기', 40, '컨디션 +8 · 멘탈 +4', (p, r) {
      p.changeCondition(8);
      p.changeMental(4);
      p.log('walk');
      if (r.nextInt(3) == 0) {
        p.earn(3);
        return ('젖은 흙냄새 속을 걸었어요. 편의점 쿠폰을 주웠어요. +3코인', const []);
      }
      return ('젖은 흙냄새. 머리가 가벼워졌어요. 컨디션 +8, 멘탈 +4', const []);
    }),
  ]),
  // ───── 대학가 ─────
  Place('library', '시립 도서관', '높은 책장 사이로 빗소리가 작게 들려요. 다들 조용히 무언가에 몰두해 있어요.', 9 * 60, 22 * 60, [
    PlaceAction('study', '전공책 펼쳐 공부', 60, '컨디션 -4 · 능력치 +1', (p, r) {
      final s = Stat.values[r.nextInt(Stat.values.length)];
      p.addStat(s, 1);
      p.changeCondition(-4);
      p.count('library');
      p.log('library', statNames[s]!);
      return ('${statNames[s]} 책을 한 챕터 끝냈어요. 밑줄이 가득해요. ${statNames[s]} +1', const []);
    }),
    PlaceAction('read', '소설 한 권 읽기', 40, '멘탈 +4 · 영감 +1', (p, r) {
      p.changeMental(4);
      p.gainInspire();
      p.log('library', 'novel');
      return ('주인공이 꼭 나 같아서 한참 읽었어요. 멘탈 +4, 영감 +1', const []);
    }),
    PlaceAction('nap', '열람실 책상에서 졸기', 20, '컨디션 +6', (p, r) {
      p.changeCondition(6);
      return ('책을 베개 삼아 깜빡 잠들었어요. 침 안 흘렸겠지... 컨디션 +6', const []);
    }),
  ]),
  Place('usedmusic', '오래된 음 중고 악기', '손때 묻은 기타와 앰프가 빼곡해요. 사장님은 늘 낡은 블루스를 틀어 둬요.', 12 * 60, 21 * 60, [
    PlaceAction('g_used', '중고 기타 구경', 15, '멘탈 +2 · 기타 실력 +1', (p, r) {
      p.changeMental(2);
      p.guitarXp += 1;
      return ('줄 높이가 다 달라요. 기타마다 성격이 있네요. 기타 실력 +1', const []);
    }),
    PlaceAction(
      'amp',
      '진짜 앰프로 연습',
      30,
      '기타 실력 +3 · 내 기타가 있어야 해요',
      (p, r) {
        p.guitarXp += 3;
        p.changeMental(3);
        return ('집에서는 못 내는 큰 소리! 손끝이 저릿해요. 기타 실력 +3', const []);
      },
      when: (p) => p.guitar.isNotEmpty,
      why: (p) => '내 기타가 있어야 해요. 현음 악기점에서 살 수 있어요.',
    ),
    PlaceAction('talk_owner', '사장님과 이야기', 15, '멘탈 +3', (p, r) {
      p.changeMental(3);
      return (
        [
          '"기타는 비싼 것보다 매일 치는 게 이겨." 사장님 말이 오래 남아요.',
          '"번화가에 버스킹 거리가 있어. 실력이 늘면 가 봐."',
          '사장님 젊었을 적 밴드 사진을 봤어요. 머리가 길었어요.',
        ][r.nextInt(3)],
        const [],
      );
    }),
  ]),
  Place('parttime', '책방 모퉁이', '대학가 골목의 작은 서점. 사장님이 알바생을 구하고 있어요.', 10 * 60, 22 * 60, [
    PlaceAction('shift', '서점 알바 (4시간)', 240, '+24코인 · 컨디션 -12', (p, r) {
      p.earn(24);
      p.changeCondition(-12);
      p.count('parttime');
      p.log('work', '서점 알바');
      return ('책을 나르고 계산하고 포장했어요. 허리가 뻐근해요. +24코인', const []);
    }),
    PlaceAction('sort', '책 정리 돕기 (1시간)', 60, '+6코인 · 컨디션 -3', (p, r) {
      p.earn(6);
      p.changeCondition(-3);
      p.log('work', '책 정리');
      return ('신간을 가나다순으로 꽂았어요. 개발 책 코너를 발견했어요. +6코인', const []);
    }),
  ]),
  // ───── 번화가 ─────
  Place('hospital', '새벽 병원', '하얀 불빛, 소독약 냄새. 접수대 간호사가 친절하게 웃어요.', 9 * 60, 18 * 60, [
    PlaceAction(
      'doctor',
      '진료 받기',
      60,
      '20코인 · 감기가 나아요',
      (p, r) {
        p.money -= 20;
        p.sickDays = 0;
        p.changeCondition(10);
        p.log('hospital');
        return ('주사 한 대와 약 처방. 몸이 한결 가벼워요. 감기가 나았어요.', const []);
      },
      when: (p) => p.sick && p.money >= 20,
      why: (p) => p.sick ? '진료비 20코인이 필요해요.' : '아픈 데가 없어요. 아플 때 오면 돼요.',
    ),
    PlaceAction('rest', '대기실 의자에서 쉬기', 20, '컨디션 +4', (p, r) {
      p.changeCondition(4);
      return ('대기실 텔레비전에서 날씨 예보가 나와요. 내일도 비.', const []);
    }),
  ]),
  Place('busking', '버스킹 거리', '광장 한쪽, 비를 피할 수 있는 처마 밑. 지나가는 사람이 많아요.', 14 * 60, 23 * 60, [
    PlaceAction(
      'play',
      '기타 치며 버스킹',
      60,
      '기타 실력만큼 코인 · 기타 실력 +2',
      (p, r) {
        final lv = guitarLevel(p.guitarXp);
        final coins = 2 + lv * 3 + r.nextInt(4);
        p.earn(coins);
        p.guitarXp += 2;
        p.changeMental(4);
        p.changeCondition(-5);
        p.count('busking');
        p.log('busking');
        final crowd = lv >= 4 ? '사람들이 둥글게 모여 박수를 쳐요!' : (lv >= 2 ? '몇 명이 멈춰 서서 들어 줬어요.' : '아이 한 명이 끝까지 들어 줬어요.');
        return ('$crowd 기타 케이스에 +$coins코인. 기타 실력 +2', const []);
      },
      when: (p) => p.guitar.isNotEmpty,
      why: (p) => '내 기타가 있어야 해요.',
    ),
  ]),
  Place('venue', '작은 공연장 파동', '지하로 내려가면 낮은 천장과 작은 무대. 오늘도 누군가 노래해요.', 18 * 60, 24 * 60, [
    PlaceAction(
      'show',
      '공연 보기',
      90,
      '8코인 · 멘탈 +10 · 영감 +1',
      (p, r) {
        p.money -= 8;
        p.changeMental(10);
        p.gainInspire();
        p.log('venue', 'show');
        return ('베이스가 가슴을 울렸어요. 나도 저 무대에 서 보고 싶어요. 멘탈 +10', const []);
      },
      when: (p) => p.money >= 8,
      why: (p) => '입장료 8코인이 필요해요.',
    ),
    PlaceAction(
      'openmic',
      '오픈 마이크 무대',
      60,
      '기타 Lv.3부터 · +15코인 · 기타 실력 +4',
      (p, r) {
        p.earn(15);
        p.guitarXp += 4;
        p.changeMental(8);
        p.count('openmic');
        p.log('venue', 'openmic');
        return ('떨리는 손으로 세 곡을 쳤어요. 박수 소리가 아직 귀에 남아요. +15코인', const []);
      },
      when: (p) => p.guitar.isNotEmpty && guitarLevel(p.guitarXp) >= 3,
      why: (p) => '기타 Lv.3부터 무대에 설 수 있어요. 지금 Lv.${guitarLevel(p.guitarXp)}.',
    ),
    PlaceAction('talk_staff', '음향 스태프와 이야기', 15, '멘탈 +3', (p, r) {
      p.changeMental(3);
      return ('"믹서도 결국 코드야." 스태프가 음향 프로그램을 보여 줬어요.', const []);
    }),
  ]),
  // ───── IT 단지 ─────
  Place('company', '구름소프트', '사원증을 찍고 들어가요. 모니터 두 대가 놓인 내 자리가 있어요.', 9 * 60, 21 * 60, [
    PlaceAction('job_dev', '개발 근무 (4시간)', 240, '+55코인 · 컨디션 -14 · 능력치 +1', (p, r) {
      final s = Stat.values[r.nextInt(Stat.values.length)];
      p.earn(55);
      p.addStat(s, 1);
      p.changeCondition(-14);
      p.count('work');
      p.log('work', '구름소프트');
      return ('기능 하나를 배포했어요. 슬랙에 박수 이모지가 달렸어요. +55코인, ${statNames[s]} +1', const []);
    }),
    PlaceAction('review', '팀장님 코드 리뷰', 60, '알고리즘 +1 · 멘탈 -2', (p, r) {
      p.addStat(Stat.algo, 1);
      p.changeMental(-2);
      return ('빨간 댓글이 서른 개. 그래도 다 맞는 말이에요. 알고리즘 +1', const []);
    }),
    PlaceAction('lounge', '사내 탕비실 간식', 10, '무료 · 배부름 +15', (p, r) {
      p.hunger = min(100, p.hunger + 15);
      return ('과자 서랍이 꽉 차 있어요. 회사 다닐 맛이 나요.', const []);
    }),
  ]),
  Place('meetup', '개발자 라운지', '퇴근한 개발자들이 모이는 곳. 화이트보드에 오늘 발표 주제가 적혀 있어요.', 17 * 60, 23 * 60, [
    PlaceAction('seminar', '기술 발표 듣기', 60, '영감 +1 · 능력치 +1', (p, r) {
      final s = Stat.values[r.nextInt(Stat.values.length)];
      p.addStat(s, 1);
      p.gainInspire();
      p.log('meetup', statNames[s]!);
      return ('${statNames[s]} 발표를 들었어요. 바로 써 보고 싶은 게 생겼어요. 영감 +1', const []);
    }),
    PlaceAction('meetup_chat', '개발자들과 이야기', 30, '협업 +1 · 멘탈 +2', (p, r) {
      p.addStat(Stat.team, 1);
      p.changeMental(2);
      return ('명함을 세 장 받았어요. 다들 처음엔 나 같았대요. 협업 +1', const []);
    }),
    PlaceAction('pizza', '남은 피자 먹기', 10, '무료 · 배부름 +20', (p, r) {
      p.hunger = min(100, p.hunger + 20);
      return ('식은 피자도 맛있어요. 개발자 모임의 국룰.', const []);
    }),
  ]),
];

/// 버스로 갈 수 있는 구역과 여는 조건.
class Zone {
  const Zone(this.id, this.name, this.need, this.cond);
  final String id;
  final String name;

  /// 아직 잠겼을 때 보여 줄 여는 조건.
  final String need;
  final bool Function(Progress p) cond;
}

final zones = <Zone>[
  Zone('home', '우리 동네', '', (p) => true),
  Zone('campus', '대학가', '코인을 50 모으면 열려요', (p) => p.money >= 50),
  Zone(
    'downtown',
    '번화가',
    '기타 Lv.2가 되거나 인턴이 되면 열려요',
    (p) => guitarLevel(p.guitarXp) >= 2 || careers.indexOf(p.career) >= 1,
  ),
  Zone('itpark', 'IT 단지', '신입 개발자가 되면 열려요', (p) => careers.indexOf(p.career) >= 2),
];

/// 한 번 열린 구역은 계속 열려 있다.
bool zoneOpen(Progress p, String id) {
  if (p.flags.contains('zone_$id')) return true;
  final z = zones.firstWhere((x) => x.id == id);
  if (!z.cond(p)) return false;
  if (id != 'home') p.flags.add('zone_$id');
  return true;
}

const busFare = 3;
const busMinutes = 20;

/// 정류장 장소: 할 일이 곧 갈 구역.
Place busStop(String here) => Place('bus', '버스 정류장', '빗물 맺힌 노선도. 어디로 갈까요?', 0, 30 * 60, [
  for (final z in zones)
    PlaceAction(
      z.id,
      z.id == here ? '${z.name} (지금 여기)' : '${z.name} 가는 버스',
      busMinutes,
      '$busFare코인',
      (p, r) => ('', const []),
      when: (p) => z.id != here && zoneOpen(p, z.id),
      why: (p) => z.id == here ? '지금 여기예요.' : z.need,
    ),
]);

/// 지금 서 있는 구역 (버스 정류장 노선도에 쓴다).
String busHere = 'home';

Place placeById(String id) =>
    id == 'bus' ? busStop(busHere) : places.firstWhere((x) => x.id == id, orElse: () => places.first);

bool placeUnlocked(Progress p, String id) => id != 'office' || officeOpen(p);

/// 지금 그 장소가 열려 있는지.
bool placeOpenAt(Place pl, int minute) => minute >= pl.opens && minute + travelMinutes < pl.closes;

String placeHours(Place pl) => '${pl.opens ~/ 60}시~${pl.closes ~/ 60}시';

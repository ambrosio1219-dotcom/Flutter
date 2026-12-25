import 'dart:math';

import '../ai/generator.dart';
import '../learn/content.dart';
import '../model/progress.dart';
import 'career_path.dart';
import 'decor.dart';
import 'guitar.dart';
import 'my_app_sim.dart';
import 'people.dart';

/// 상점 칸.
enum ShopCat { decor, gear, cat, room, guitar }

const shopCatNames = {
  ShopCat.decor: '소품',
  ShopCat.gear: '장비·생활',
  ShopCat.cat: '고양이',
  ShopCat.room: '가구·방',
  ShopCat.guitar: '기타',
};

/// 상점 물건. 소품(decor)은 방에 놓고, 나머지는 가지고 있기만 해도 효과가 있다.
class ShopItem {
  const ShopItem(this.id, this.name, this.price, this.cat, this.blurb, {this.effect = '', this.needs});
  final String id;
  final String name;
  final int price;
  final ShopCat cat;
  final String blurb;

  /// 산 뒤에 생기는 좋은 점 (화면에 보여 준다).
  final String effect;

  /// 먼저 가지고 있어야 하는 물건.
  final String? needs;

  bool get isDecor => decorItems.any((d) => d.id == id);
}

final shopItems = <ShopItem>[
  for (final d in decorItems)
    if (d.id != 'yarn' && d.id != 'cattower') ShopItem(d.id, d.name, d.price, ShopCat.decor, d.blurb),
  const ShopItem('keyboard', '기계식 키보드', 40, ShopCat.gear, '타닥타닥, 손끝이 즐거워요.', effect: '외주 보상 +20%'),
  const ShopItem('headphones', '포근한 헤드폰', 35, ShopCat.gear, '빗소리 위로 음악이 감싸요.', effect: '쉴 때 컨디션 +50%'),
  const ShopItem('beans', '좋은 원두', 25, ShopCat.gear, '향부터 달라요.', effect: '커피 컨디션 +8'),
  const ShopItem('chair', '편한 의자', 55, ShopCat.gear, '오래 앉아도 허리가 편해요.', effect: '공부할 때 피로 절반'),
  const ShopItem('dualmonitor', '세로 모니터 하나 더', 90, ShopCat.gear, '코드를 길게 볼 수 있어요.', effect: '외주 의뢰 하루 4개, 보상 +20%'),
  const ShopItem('yarn', '털실 공', 10, ShopCat.cat, '고양이 장난감. 방에 놓아요.', effect: '쓰다듬을 때 컨디션 +3'),
  const ShopItem('treats', '고양이 간식', 15, ShopCat.cat, '바삭한 생선 맛.', effect: '고양이 영감 하루 2번'),
  const ShopItem('cattower', '캣타워', 45, ShopCat.cat, '고양이가 높은 곳을 좋아해요. 방에 놓아요.', effect: '쓰다듬을 때 컨디션 +3'),
  // 보완 5: 가난하게 시작하면 가구를 하나씩 사서 방을 채운다.
  const ShopItem('f_desk', '원목 책상과 모니터', 60, ShopCat.room, '박스 책상과 낡은 노트북을 보내 줘요.', effect: '공부 효율 +10%'),
  const ShopItem('f_bed', '포근한 침대', 70, ShopCat.room, '바닥 매트리스와 작별해요.', effect: '자고 나면 컨디션 +10'),
  const ShopItem('f_shelf', '원목 책장', 40, ShopCat.room, '사과 상자 대신 제대로 된 책장.', effect: '영감 칸 늘 하나 더 차서 시작'),
  const ShopItem('f_coffee', '커피 머신', 45, ShopCat.room, '조리대에 커피 머신을 올려요.', effect: '커피 내리기가 생겨요'),
  const ShopItem('f_lamp', '플로어 스탠드', 20, ShopCat.room, '방 한구석을 노랗게 밝혀요.', effect: '스탠드 켜고 끄기'),
  const ShopItem('f_plant', '큰 화분', 15, ShopCat.room, '물 주는 재미가 있어요.', effect: '물 주기'),
  const ShopItem('f_radio', '라디오와 협탁', 30, ShopCat.room, '빗소리 위로 음악을.', effect: '라디오로 곡 바꾸기'),
  const ShopItem('f_rug', '러그', 18, ShopCat.room, '발밑이 따뜻해요.', effect: '방이 아늑해져요'),
  for (final g in guitarModels)
    ShopItem(
      g.id,
      g.fullName,
      g.price,
      ShopCat.guitar,
      g.blurb,
      effect: g.effect,
      needs: g.id == 'f_guitar' ? null : 'f_guitar',
    ),
  const ShopItem('food5', '장보기 (5끼)', 15, ShopCat.gear, '냉장고를 채워요. 조리대에서 밥을 해 먹어요.', effect: '냉장고 음식 +5'),
  const ShopItem('medicine', '감기약', 8, ShopCat.gear, '아플 때 욕실에서 먹어요.', effect: '먹으면 다음 날 나아요'),
  const ShopItem('remodel1', '새 벽지', 120, ShopCat.room, '보랏빛 벽을 차분한 초록 벽지로.', effect: '방 단계 2'),
  const ShopItem('remodel2', '아늑한 작업실', 300, ShopCat.room, '밝은 원목 마루와 크림색 벽.', effect: '방 단계 3', needs: 'remodel1'),
];

ShopItem shopItem(String id) => shopItems.firstWhere((i) => i.id == id);

/// 가지고 있는지 (소품은 방에 놓였는지, 리모델링은 방 단계로).
bool owns(Progress p, String id) {
  if (id == 'food5' || id == 'medicine') return false; // 쓰고 또 사는 물건
  if (id.startsWith('f_')) return !p.poorStart || p.owned.contains(id);
  if (id.startsWith('g_')) return p.owned.contains(id);
  if (id == 'remodel1') return p.roomLevel >= 1;
  if (id == 'remodel2') return p.roomLevel >= 2;
  return p.owned.contains(id) || p.decor.containsKey(id);
}

/// 지금 살 수 있는지와, 못 사면 그 까닭.
String? cantBuy(Progress p, ShopItem it) {
  if (owns(p, it.id)) return '가지고 있어요';
  if (it.needs != null && !owns(p, it.needs!)) return '${shopItem(it.needs!).name} 먼저';
  if (p.money < it.price) return '${it.price - p.money}코인 모자라요';
  return null;
}

/// 산다. 소품은 집 자리에 놓이고, 리모델링은 방 단계가 오른다.
void buy(Progress p, ShopItem it) {
  p.money -= it.price;
  p.buys++;
  if (it.id == 'remodel1') {
    p.roomLevel = max(p.roomLevel, 1);
  } else if (it.id == 'remodel2') {
    p.roomLevel = 2;
  } else if (it.id == 'food5') {
    p.food += 5;
  } else if (it.id == 'medicine') {
    p.medicine++;
  } else if (it.isDecor) {
    p.decor[it.id] = decorById(it.id).home;
  } else {
    p.owned.add(it.id);
    // 새 기타를 사면 바로 그 기타를 든다
    if (it.id.startsWith('g_') || it.id == 'f_guitar') p.guitar = it.id;
  }
  p.log('buy', it.name);
}

// ───── 장비 효과 ─────

double jobBonus(Progress p) =>
    1 + (owns(p, 'keyboard') ? .2 : 0) + (owns(p, 'dualmonitor') ? .2 : 0) + (p.trait == 'handy' ? .15 : 0);
int studyDrain(Progress p) {
  final d = owns(p, 'chair') ? 3 : 6;
  return p.trait == 'focus' ? (d + 1) ~/ 2 : d;
}

/// 특성에 따른 문제 보상 덤 (아침형은 오전, 올빼미는 밤 9시 이후).
int traitStudyBonus(Progress p, int minute) {
  if (p.trait == 'morning' && minute < 12 * 60) return 1;
  if (p.trait == 'owl' && minute >= 21 * 60) return 1;
  return 0;
}

double restBonus(Progress p) => owns(p, 'headphones') ? 1.5 : 1;
int coffeeExtra(Progress p) => owns(p, 'beans') ? 8 : 0;

/// 쓰고 또 사는 물건인지 (상점에서 '가지고 있어요'가 되지 않는다).
bool consumable(String id) => id == 'food5' || id == 'medicine';
int petExtra(Progress p) => (owns(p, 'yarn') ? 3 : 0) + (owns(p, 'cattower') ? 3 : 0);
int catInspirePerDay(Progress p) => owns(p, 'treats') ? 2 : 1;
int jobsPerDay(Progress p) => owns(p, 'dualmonitor') ? 4 : 3;

const roomNames = ['원룸', '초록 벽지 원룸', '아늑한 작업실'];

// ───── 외주 의뢰 (문제 출제기로 만든 문제를 풀면 돈) ─────

class Job {
  const Job(this.seed, this.client, this.title, this.trunk, this.level, this.reward);
  final int seed;
  final String client;
  final String title;
  final Trunk trunk;
  final int level; // 1~3
  final int reward;

  Problem get problem => ProblemGen.make(trunk, level, seed);

  static const _clients = [
    ('동네 빵집', ['주문표 스크립트가 멈췄어요', '손님 목록을 뽑아 주세요']),
    ('대학 동아리', ['회원 명단 정리 부탁해요', '출석 계산이 이상해요']),
    ('인디 게임 팀', ['점수판이 깨졌어요', '저장 기능 브랜치 정리']),
    ('작은 카페', ['적립 포인트 계산이 틀려요', '메뉴 순서를 바꾸고 싶어요']),
    ('스타트업 인턴 과제', ['코드 리뷰 전에 버그 하나', '배포 전에 확인해 주세요']),
    ('옆집 할머니', ['손주 사진 정리 프로그램', '가계부 합계가 이상해요']),
    ('학과 사무실', ['성적 평균이 이상해요', '명단을 레벨순으로']),
  ];

  /// 의뢰 번호로 의뢰를 만든다. 경력이 오를수록 어려운 의뢰가 섞인다.
  static Job make(int seed, int careerIndex, [DevPath path = DevPath.none]) {
    final r = Random(seed * 31 + 7);
    final info = pathInfos[path];
    // 진로를 정했으면 의뢰 절반은 그 분야에서 온다.
    final fromPath = info != null && r.nextBool();
    final c = fromPath ? info.clients[r.nextInt(info.clients.length)] : _clients[r.nextInt(_clients.length)];
    const pool = [Trunk.bug, Trunk.bug, Trunk.sql, Trunk.test, Trunk.git];
    var trunk = pool[r.nextInt(pool.length)];
    if (fromPath) {
      final t = info.trunks[r.nextInt(info.trunks.length)];
      // 면접 줄기는 출제 틀이 적어서 의뢰는 깃으로 낸다.
      trunk = t == Trunk.interview ? Trunk.git : t;
    }
    final maxLevel = (1 + careerIndex).clamp(1, 3);
    final level = 1 + r.nextInt(maxLevel);
    const pay = [0, 8, 15, 25];
    return Job(seed, c.$1, c.$2[r.nextInt(c.$2.length)], trunk, level, pay[level]);
  }
}

int careerIndex(Progress p) => careers.indexOf(p.career);

/// 오늘의 의뢰. 날이 바뀌었으면 새로 받는다.
List<Job> todaysJobs(Progress p) {
  if (p.jobsDay != p.day || p.jobs.isEmpty) {
    p.jobsDay = p.day;
    p.jobs
      ..clear()
      ..addAll(List.generate(jobsPerDay(p), (i) => p.day * 100 + i));
    p.jobsFinished.clear();
  }
  while (p.jobs.length < jobsPerDay(p)) {
    p.jobs.add(p.day * 100 + p.jobs.length);
  }
  return [for (final s in p.jobs) Job.make(s, careerIndex(p), pathOf(p))];
}

/// 외주 하나를 끝냈을 때 받는 돈.
int jobPay(Progress p, Job j) => (j.reward * jobBonus(p) * (pathTrunk(p, j.trunk) ? 1.25 : 1)).round();

// ───── 업적 ─────

class Achievement {
  const Achievement(this.id, this.title, this.desc, this.reward, this.test);
  final String id;
  final String title;
  final String desc;
  final int reward;
  final bool Function(Progress p) test;
}

final achievementList = <Achievement>[
  Achievement('first_solve', '첫 디버깅', '문제를 처음 풀었어요', 5, (p) => p.solved.isNotEmpty),
  Achievement('solve10', '손이 풀렸다', '문제 10개 풀기', 10, (p) => p.solved.length >= 10),
  Achievement('solve30', '문제 사냥꾼', '문제 30개 풀기', 30, (p) => p.solved.length >= 30),
  Achievement(
    'trunk_all',
    '한 우물',
    '한 줄기의 문제를 모두 풀기',
    20,
    (p) => trunks.any((t) => problemsOf(t.trunk).every((x) => p.solved.contains(x.id))),
  ),
  Achievement('job1', '첫 외주', '외주 의뢰 하나 끝내기', 5, (p) => p.jobsDone >= 1),
  Achievement('job10', '믿고 맡기는 개발자', '외주 의뢰 10개 끝내기', 30, (p) => p.jobsDone >= 10),
  Achievement('earn100', '첫 백 코인', '모두 100코인 벌기', 10, (p) => p.totalEarned >= 100),
  Achievement('earn500', '통장이 든든', '모두 500코인 벌기', 40, (p) => p.totalEarned >= 500),
  Achievement('buy1', '첫 장만', '상점에서 처음 사기', 5, (p) => p.buys >= 1),
  Achievement('buy6', '살림꾼', '상점에서 6번 사기', 20, (p) => p.buys >= 6),
  Achievement(
    'gear_all',
    '장비 욕심',
    '장비 다섯 가지 모두 갖추기',
    40,
    (p) => ['keyboard', 'headphones', 'beans', 'chair', 'dualmonitor'].every((i) => owns(p, i)),
  ),
  Achievement('room2', '작업실 완성', '방을 아늑한 작업실로', 50, (p) => p.roomLevel >= 2),
  Achievement('pet20', '고양이 집사', '고양이 20번 쓰다듬기', 10, (p) => p.petCount >= 20),
  Achievement('coffee10', '카페인 충전', '커피 10잔', 5, (p) => p.coffeeCount >= 10),
  Achievement('guitar5', '방구석 기타리스트', '기타 5번 치기', 5, (p) => p.guitarCount >= 5),
  Achievement('doodle', '창문 화가', '김 서린 창에 낙서하기', 5, (p) => p.doodles >= 1),
  Achievement('review80', '꼼꼼한 리뷰어', '코드 리뷰 80점 넘기기', 15, (p) => p.bestReview >= 80),
  Achievement('interview80', '면접 자신감', '모의 면접 80점 넘기기', 15, (p) => p.bestInterview >= 80),
  Achievement('diary3', '사흘의 기록', '일기 3일 쓰기', 10, (p) => p.diary.length >= 3),
  Achievement('day7', '일주일째 이 방', '7일째 맞이하기', 15, (p) => p.day >= 7),
  Achievement('intern', '인턴 합격', '인턴이 되기', 15, (p) => careerIndex(p) >= 1),
  Achievement('junior', '주니어 개발자', '주니어 개발자가 되기', 40, (p) => careerIndex(p) >= 3),
  Achievement('path', '나의 길', '진로 정하기', 10, (p) => p.path.isNotEmpty),
  Achievement('launch1', '첫 출시', '내 앱을 처음 출시하기', 15, (p) => p.apps.any((a) => a.released)),
  Achievement('users500', '오백 명의 사용자', '내 앱 사용자 500명 모으기', 30, (p) => totalUsers(p) >= 500),
  Achievement('update3', '꾸준한 업데이트', '한 앱을 3번 업데이트하기', 20, (p) => p.apps.any((a) => a.updates >= 3)),
  Achievement('apps3', '앱 공장', '앱 3개 만들기', 30, (p) => p.apps.length >= 3),
  Achievement('ending1', '한 해를 살아 냄', '첫 엔딩 보기', 30, (p) => p.endings.isNotEmpty),
  Achievement('hackathon', '해커톤 대상', '여름 해커톤에서 대상 받기', 30, (p) => p.flags.contains('hackathon_win')),
  Achievement('allnight', '첫 밤샘', '처음으로 밤새기', 5, (p) => p.allNighters >= 1),
  Achievement('friend1', '첫 동기', '학교에서 동기 만나기', 5, (p) => metPeers(p).isNotEmpty),
  Achievement('bond60', '단짝', '누군가와 친한 정도 60 넘기기', 15, (p) => people.any((x) => bondOf(p, x.id) >= 60)),
  Achievement('story8', '이야기 수집가', '사람들과의 이야기 8개 보기', 25, (p) => p.stories.length >= 8),
  Achievement('team1', '첫 팀플', '팀 프로젝트 끝내기', 10, (p) => p.teamResults.isNotEmpty),
  Achievement('teamA', '최고의 팀', '팀 프로젝트에서 A 받기', 25, (p) => p.teamResults.any((r) => r.endsWith(':A'))),
  Achievement('cafe5', '카페 단골', '카페에서 다섯 번 시간 보내기', 10, (p) => (p.counts['cafe'] ?? 0) >= 5),
  Achievement('office1', '첫 출근', '회사에서 인턴 근무하기', 10, (p) => (p.counts['office'] ?? 0) >= 1),
];

/// 새로 이룬 업적을 찾아 보상을 주고 돌려준다.
List<Achievement> checkAchievements(Progress p) {
  final got = <Achievement>[];
  for (final a in achievementList) {
    if (p.achievements.contains(a.id)) continue;
    if (a.test(p)) {
      p.achievements.add(a.id);
      p.earn(a.reward);
      got.add(a);
    }
  }
  return got;
}

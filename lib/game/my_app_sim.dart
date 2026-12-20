import 'dart:math';

import '../model/my_app.dart';
import '../model/progress.dart';
import 'career_path.dart';

/// 앱 아이디어. [path] 가 none 이면 누구나 고를 수 있는 아이디어.
class AppIdea {
  const AppIdea(this.id, this.name, this.blurb, this.path, this.stat, this.appeal);
  final String id;
  final String name;
  final String blurb;
  final DevPath path;

  /// 개발할 때 품질을 올려 주는 능력치.
  final Stat stat;

  /// 사람들이 좋아할 만한 정도 (사용자 늘어나는 속도). 1.0 이 보통.
  final double appeal;
}

const appIdeas = <AppIdea>[
  AppIdea('todo', '오늘 할 일', '체크하면 고양이가 칭찬해 주는 할 일 앱', DevPath.none, Stat.front, 1.0),
  AppIdea('water', '물 한 잔', '물 마실 때마다 화분이 자라는 알림 앱', DevPath.none, Stat.front, .9),
  AppIdea('budget', '용돈 일기', '하루 지출을 한 줄로 적는 가계부', DevPath.none, Stat.back, 1.0),
  AppIdea('lunch', '오늘 뭐 먹지', '학교 근처 식당을 골라 주는 서비스', DevPath.backend, Stat.back, 1.2),
  AppIdea('club', '동아리 출석부', '출석과 회비를 한 번에 관리하는 서버', DevPath.backend, Stat.back, 1.0),
  AppIdea('pixelcat', '픽셀 고양이', '방치형 고양이 키우기 미니게임', DevPath.game, Stat.front, 1.4),
  AppIdea('rhythm', '빗소리 리듬', '빗방울을 두드리는 리듬 게임', DevPath.game, Stat.algo, 1.2),
  AppIdea('catfind', '고양이 찾기', '사진 속 고양이를 찾아 주는 분류기', DevPath.ai, Stat.algo, 1.1),
  AppIdea('mood', '하루 기분', '일기 문장으로 기분 그래프를 그려 주는 앱', DevPath.ai, Stat.algo, 1.0),
  AppIdea('share', '동네 나눔', '안 쓰는 물건을 이웃과 나누는 장터', DevPath.startup, Stat.team, 1.3),
  AppIdea('shift', '알바 시간표', '알바생끼리 근무 시간을 바꾸는 서비스', DevPath.startup, Stat.team, 1.2),
];

AppIdea ideaById(String id) => appIdeas.firstWhere((i) => i.id == id, orElse: () => appIdeas.first);

/// 지금 고를 수 있는 아이디어 셋. 진로에 맞는 아이디어가 먼저 나온다.
List<AppIdea> ideaChoices(Progress p) {
  final path = pathOf(p);
  final r = Random(p.day * 13 + p.apps.length);
  final mine = appIdeas.where((i) => i.path == path && path != DevPath.none).toList()..shuffle(r);
  final common = appIdeas.where((i) => i.path == DevPath.none).toList()..shuffle(r);
  final others = appIdeas.where((i) => i.path != DevPath.none && i.path != path).toList()..shuffle(r);
  final used = p.apps.map((a) => a.idea).toSet();
  return [...mine, ...common, ...others].where((i) => !used.contains(i.id)).take(3).toList();
}

/// 지금 손대는 앱 (없으면 null).
MyApp? currentApp(Progress p) => p.apps.isEmpty || p.apps.last.stage == 2 ? null : p.apps.last;

/// 새 앱을 시작한다. 하던 앱이 출시된 상태면 쉬게 둔다 (수익은 절반으로 계속).
MyApp startApp(Progress p, AppIdea idea) {
  for (final a in p.apps) {
    if (a.stage == 1) a.stage = 2;
  }
  final a = MyApp(name: idea.name, idea: idea.id, startDay: p.day);
  p.apps.add(a);
  if (p.apps.length > 5) p.apps.removeAt(0);
  p.log('appstart', idea.name);
  return a;
}

/// 한 시간 개발. 진행도와 품질이 오르고, 서두르면(컨디션이 낮으면) 버그가 섞인다.
/// 돌려주는 값은 오른 진행도.
int devHour(Progress p, MyApp a, Random r) {
  final idea = ideaById(a.idea);
  final skill = p.stats[idea.stat] ?? 0;
  final total = p.stats.values.fold(0, (s, v) => s + v);
  var gain = (14 + total ~/ 8 + r.nextInt(5)).clamp(12, 30);
  // 번아웃이면 손이 잘 안 움직인다.
  if (p.burnedOut) gain ~/= 2;
  p.changeMental(-1);
  a.progress = min(100, a.progress + gain);
  a.quality = min(100, a.quality + 2 + skill ~/ 6 + (pathOf(p) == idea.path && idea.path != DevPath.none ? 2 : 0));
  if (p.condition < 35 && r.nextBool()) a.bugs++;
  p.log('appdev', a.name);
  return gain;
}

bool canLaunch(MyApp a) => a.stage == 0 && a.progress >= 100;

void launch(Progress p, MyApp a) {
  a.stage = 1;
  a.launchDay = p.day;
  a.users = 10 + a.quality ~/ 2;
  a.rating = (2.6 + a.quality / 40 - a.bugs * .15).clamp(1.0, 5.0);
  p.log('launch', a.name);
}

/// 업데이트 (두 시간). 버그를 고치고 품질과 평점이 조금 오른다.
void update(Progress p, MyApp a, Random r) {
  final fixed = min(a.bugs, 2 + r.nextInt(3));
  a.bugs -= fixed;
  a.quality = min(100, a.quality + 3 + (p.stats[ideaById(a.idea).stat] ?? 0) ~/ 10);
  a.version++;
  a.updates++;
  a.rating = min(5.0, a.rating + .15 + fixed * .05);
  p.log('appupdate', '${a.name} v${a.version}');
}

/// 리뷰에 답한다. [how]: thanks / sorry / ignore / fight.
void replyReview(MyApp a, int index, String how) {
  if (index < 0 || index >= a.reviews.length) return;
  final rv = a.reviews[index];
  if (rv[2].isNotEmpty) return;
  rv[2] = how;
  switch (how) {
    case 'thanks':
      a.users += 2;
    case 'sorry':
      a.rating = min(5.0, a.rating + .1);
    case 'fight':
      a.rating = max(1.0, a.rating - .3);
      a.users = max(0, a.users - 5);
  }
}

const _good = ['매일 써요. 고마워요!', '딱 필요했던 앱이에요', '디자인이 귀여워요', '친구한테도 추천했어요', '가볍고 빨라요'];
const _mid = ['괜찮은데 기능이 더 있으면', '가끔 느려요', '나쁘지 않아요', '업데이트 기대할게요'];
const _bad = ['자꾸 꺼져요', '광고인 줄 알았어요', '설명이 너무 없어요', '로그인이 안 돼요'];
const _troll = ['이런 걸 왜 만듦?', '개발자 실력이 아쉽네요 ㅋ', '별 하나도 아까움'];
const _bugText = ['버튼을 누르면 화면이 하얘져요', '저장한 게 사라졌어요', '알림이 두 번씩 와요', '날짜가 하루씩 밀려요'];

/// 하루가 지나면 출시한 앱들이 자란다. 아침 알림 문장을 돌려준다 (출시한 앱이 없으면 null).
String? simulateAppsDay(Progress p, Random r) {
  var income = 0;
  var growth = 0;
  var newReviews = 0;
  var bugReports = 0;
  for (final a in p.apps) {
    if (!a.released) continue;
    final idea = ideaById(a.idea);
    final resting = a.stage == 2;
    // 평점은 품질과 버그 쪽으로 천천히 끌려간다.
    final target = (2.4 + a.quality / 38 - a.bugs * .12).clamp(1.0, 5.0);
    a.rating = (a.rating + (target - a.rating) * .25).clamp(1.0, 5.0);
    final base = a.users * (0.03 + (a.rating - 3) * .025) * idea.appeal;
    var g = (base + a.quality / 6 * idea.appeal + r.nextInt(6) - (a.bugs > 4 ? a.bugs * 2 : 0)).round();
    if (resting) g = (g * .3).round();
    a.lastGrowth = g;
    a.users = max(0, a.users + g);
    growth += g;
    // 수익: 사용자 수와 평점에 비례.
    var money = (a.users * .04 * a.rating / 5).round();
    if (resting) money = (money * .5).round();
    a.lastIncome = money;
    a.earned += money;
    income += money;
    // 버그는 시간이 지나면 저절로 생긴다 (품질이 높으면 덜).
    if (r.nextInt(100) < 40 - a.quality ~/ 3) a.bugs++;
    if (resting) continue;
    // 리뷰 1~2개.
    final n = 1 + (a.users > 150 ? 1 : 0);
    for (var i = 0; i < n; i++) {
      final roll = r.nextInt(100);
      if (roll < 12) {
        a.reviews.add(['1', _troll[r.nextInt(_troll.length)], '', 'troll']);
      } else if (a.bugs > 0 && roll < 40) {
        a.reviews.add(['2', _bugText[r.nextInt(_bugText.length)], '', 'bug']);
        bugReports++;
      } else {
        final stars = (a.rating + r.nextDouble() * 2 - 1).round().clamp(1, 5);
        final pool = stars >= 4 ? _good : (stars == 3 ? _mid : _bad);
        a.reviews.add(['$stars', pool[r.nextInt(pool.length)], '', 'normal']);
      }
      newReviews++;
    }
    while (a.reviews.length > 12) {
      a.reviews.removeAt(0);
    }
  }
  if (!p.apps.any((a) => a.released)) return null;
  p.earn(income);
  p.log('appday', '$growth|$income');
  final parts = <String>['내 앱 사용자 ${growth >= 0 ? '+' : ''}$growth명', '수익 +$income코인'];
  if (newReviews > 0) parts.add('리뷰 $newReviews개');
  if (bugReports > 0) parts.add('버그 제보 $bugReports개');
  return parts.join(' · ');
}

int totalUsers(Progress p) => p.apps.fold(0, (s, a) => s + (a.released ? a.users : 0));

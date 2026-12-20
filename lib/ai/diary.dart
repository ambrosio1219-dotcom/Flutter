import 'dart:math';

import '../game/people.dart' show jo;
import '../model/progress.dart';

/// 게임 속 "하루 일기". 실제 AI 없이, 오늘 남긴 기록을 세어 미리 써 둔 문장들로 엮는다.
String writeDiary(Progress p, {int? day}) {
  final d = day ?? p.day;
  final r = Random(d * 977 + p.todayLog.length);
  String one(List<String> l) => l[r.nextInt(l.length)];
  final count = <String, int>{};
  final what = <String, List<String>>{};
  for (final e in p.todayLog) {
    final i = e.indexOf('|');
    final k = i < 0 ? e : e.substring(0, i);
    final v = i < 0 ? '' : e.substring(i + 1);
    count[k] = (count[k] ?? 0) + 1;
    if (v.isNotEmpty) (what[k] ??= []).add(v);
  }
  int c(String k) => count[k] ?? 0;
  final lines = <String>[];

  lines.add(one(['D$d. 오늘도 창밖에는 비가 왔다.', 'D$d. 빗소리를 들으며 하루를 보냈다.', 'D$d. 원룸의 하루가 또 지나간다.']));

  final solved = c('solve');
  if (solved > 0) {
    final first = what['solve']!.first;
    lines.add(solved == 1 ? '"$first" 문제를 풀었다. 하나라도 푼 날은 기분이 좋다.' : '문제를 $solved개 풀었다. 그중 "$first"가 제일 기억에 남는다.');
  } else {
    lines.add(one(['오늘은 문제를 풀지 않았다. 그래도 괜찮다.', '공부는 쉬었다. 내일의 나에게 맡긴다.']));
  }
  if (c('wrong') > 0) {
    lines.add(one(['틀린 것도 있었지만 오답 노트에 적어 두었다.', '몇 번 틀렸다. 틀린 만큼 배운 거라고 민지 선배가 그랬다.']));
  }
  if (c('job') > 0) {
    final client = what['job']!.last;
    lines.add('$client 의뢰를 끝내고 코인을 받았다. 내가 만든 게 누군가에게 쓰인다니 신기하다.');
  }
  if (c('review') > 0) lines.add('동료 코드를 리뷰했다. 남의 코드를 읽는 것도 공부다.');
  if (c('interview') > 0) {
    lines.add('모의 면접을 봤다. 점수는 ${what['interview']!.last}점. ${one(['떨렸다.', '말이 꼬였지만 끝까지 했다.', '조금 자신감이 생겼다.'])}');
  }
  if (c('exam') > 0) lines.add('시험을 봤다. 성적은 ${what['exam']!.last}. ${one(['끝났다는 게 제일 좋다.', '다음엔 더 잘할 수 있다.'])}');
  if (c('event') > 0) lines.add('오늘의 일: ${what['event']!.join(', ')}.');
  if (c('ending') > 0) lines.add('한 해가 끝났다. "${what['ending']!.last}". 돌아보니 많이 자랐다.');
  if (c('path') > 0) lines.add('${what['path']!.last}의 길을 걷기로 했다. 정하고 나니 마음이 가볍다.');
  if (c('appstart') > 0) lines.add('새 앱 "${what['appstart']!.last}"을(를) 기획했다. 두근거린다.');
  if (c('launch') > 0) {
    lines.add('드디어 "${what['launch']!.last}"을(를) 출시했다! ${one(['손이 떨렸다.', '누가 써 줄까?', '내 이름이 들어간 앱이 세상에 나갔다.'])}');
  } else if (c('appdev') > 0) {
    lines.add('"${what['appdev']!.last}"을(를) ${c('appdev')}시간 개발했다.');
  }
  if (c('appupdate') > 0) lines.add('${what['appupdate']!.last} 업데이트를 내보냈다.');
  if (c('appday') > 0) {
    final parts = what['appday']!.last.split('|');
    final g = int.tryParse(parts.first) ?? 0;
    lines.add(g > 0 ? '아침에 보니 내 앱 사용자가 $g명 늘어 있었다.' : '내 앱 사용자가 줄었다. 리뷰를 읽어 봐야겠다.');
  }
  if (c('go') > 0) lines.add('${what['go']!.toSet().join(', ')}에 다녀왔다. 우산을 쓰고 나가니 세상이 넓었다.');
  if (c('lecture') > 0) {
    lines.add('${what['lecture']!.last} 수업을 들었다. ${one(['졸 뻔했다.', '필기를 꼼꼼히 했다.', '교수님 농담에 웃었다.'])}');
  }
  if (c('meet') > 0) lines.add('학교에서 ${jo(what['meet']!.join(', '), '을', '를')} 처음 만났다. 좋은 동기가 될 것 같다.');
  if (c('talk') > 0) {
    final who = jo(what['talk']!.toSet().join(', '), '과', '와');
    lines.add('$who 이야기를 나눴다. ${one(['사람이랑 이야기하는 게 좋다.', '조금 더 가까워진 것 같다.'])}');
  }
  if (c('teamstart') > 0) lines.add('"${what['teamstart']!.last}" 팀을 꾸렸다. 잘해 보자!');
  if (c('teamwork') > 0) lines.add('팀 프로젝트 작업을 ${c('teamwork')}시간 했다.');
  if (c('teamdone') > 0) lines.add('팀 프로젝트 발표가 끝났다. 결과는 ${what['teamdone']!.last.split(' ').last}.');
  if (c('cafe') > 0) lines.add(one(['카페 창가 자리에서 빗소리를 들었다.', '카페 라테가 맛있었다.']));
  if (c('office') > 0) lines.add(one(['선배네 회사에 다녀왔다. 진짜 개발자들 틈에 있으니 떨렸다.', '회사 커피는 공짜였다. 어른이 된 기분.']));
  if (c('buy') > 0) lines.add('${what['buy']!.join(', ')}을(를) 샀다. 방이 조금 더 내 방 같아졌다.');
  final rest = <String>[
    if (c('coffee') > 0) '커피를 내렸고',
    if (c('pet') > 0) '고양이를 쓰다듬었고',
    if (c('guitar') > 0) '기타를 쳤고',
    if (c('rain') > 0) '비 구경을 했고',
    if (c('walk') > 0) '산책을 다녀왔고',
    if (c('doodle') > 0) '김 서린 창에 낙서를 했고',
    if (c('nap') > 0) '낮잠을 잤고',
  ];
  if (rest.isNotEmpty) {
    final s = rest.join(', ');
    lines.add('${s.substring(0, s.length - 1)}다. 쉬는 시간도 소중했다.');
  }
  if (c('chat') > 0) lines.add('민지 선배랑 메신저로 이야기했다. ${one(['든든하다.', '선배 말이 맞았다.', '역시 선배다.'])}');
  if (c('achieve') > 0) lines.add('"${what['achieve']!.last}" 업적을 이뤘다!');

  lines.add(
    p.condition >= 70
        ? one(['컨디션 좋음. 내일도 이렇게만.', '몸도 마음도 가볍다.'])
        : (p.condition >= 35
              ? one(['조금 피곤하다. 일찍 자야지.', '그럭저럭 괜찮은 하루.'])
              : one(['많이 지쳤다. 내일은 좀 쉬자.', '오늘은 무리했다. 푹 자자.'])),
  );
  return lines.join('\n');
}

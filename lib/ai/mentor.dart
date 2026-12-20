import 'dart:math';

import '../learn/content.dart';
import '../model/progress.dart';

/// 게임 속 "AI 사수" 민지 선배. 실제 AI 없이, 낱말과 지금 상황(진행도, 컨디션, 틀린 문제)을 보고
/// 미리 써 둔 말 중에서 골라 답한다. 물어본 주제와 날을 기억해서 다음에 이어 말한다.
class Mentor {
  Mentor(this.p);
  final Progress p;

  Random get _r => Random(p.day * 131 + p.chat.length * 7 + p.solved.length);
  String _one(List<String> l) => l[_r.nextInt(l.length)];

  int _mem(String k) => p.mentorMem[k] ?? 0;
  void _bump(String k) => p.mentorMem[k] = _mem(k) + 1;

  /// 버튼으로 보여 줄 물어볼 말.
  List<String> suggestions() {
    final out = <String>['오늘 뭐 공부할까요?'];
    if (p.wrong.isNotEmpty) out.add('틀린 문제가 이해가 안 돼요');
    out.add(p.condition < 45 ? '좀 지쳤어요' : '돈 벌 방법 있어요?');
    out.add(_mem('t_interview') == 0 ? '면접 팁 주세요' : 'SQL 잘하는 법?');
    out.add(_mem('t_story') == 0 ? '선배는 왜 개발자가 됐어요?' : '고양이 얘기 해 줘요');
    return out;
  }

  /// 메신저를 열 때 선배가 먼저 하는 말 (그날 처음 열 때만).
  String? greeting() {
    final last = _mem('lastDay');
    if (last == p.day) return null;
    p.mentorMem['lastDay'] = p.day;
    final lastTopic = p.mentorMem.entries.where((e) => e.key.startsWith('t_')).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (last == 0) {
      return '안녕! 나 민지. 막히면 언제든 여기로 물어봐. 답은 바로 안 줘도 길은 알려 줄게.';
    }
    final days = p.day - last;
    final hello = days > 1 ? '$days일 만이네!' : _one(['좋은 아침!', '왔구나.', '오늘도 비 오네.']);
    if (lastTopic.isNotEmpty) {
      final t = lastTopic.first.key;
      final follow = switch (t) {
        't_study' => '지난번에 뭐 공부할지 물어봤지? 오늘은 ${_weakest().title} 쪽을 해 보자.',
        't_wrong' => '저번에 틀린 문제 이야기했잖아. 오답 노트에서 한 번 더 풀어 봤어?',
        't_money' => '외주는 좀 받아 봤어? 의뢰 게시판에 새 일이 올라왔더라.',
        't_tired' => '어제 지쳐 보였는데, 오늘은 좀 괜찮아?',
        't_interview' => '면접 연습은 어때? 모의 면접 한 판 해 볼래?',
        't_sql' => 'SQL 은 오늘도 한 문제씩. 꾸준함이 이겨.',
        _ => '오늘은 뭐 해 볼까?',
      };
      return '$hello $follow';
    }
    return '$hello 오늘은 뭐 해 볼까?';
  }

  TrunkInfo _weakest() {
    final open = trunks.where((t) => problemsOf(t.trunk).any((x) => !p.solved.contains(x.id))).toList();
    if (open.isEmpty) return trunks.first;
    open.sort((a, b) {
      int done(TrunkInfo t) => problemsOf(t.trunk).where((x) => p.solved.contains(x.id)).length;
      return done(a).compareTo(done(b));
    });
    return open.first;
  }

  /// 사용자가 한 말에 대한 답.
  String reply(String text) {
    final t = text.replaceAll(' ', '').toLowerCase();
    bool has(List<String> ws) => ws.any((w) => t.contains(w.toLowerCase()));

    if (has(['지쳤', '힘들', '피곤', '졸려', '쉬고'])) {
      _bump('t_tired');
      final n = _mem('t_tired');
      if (p.condition < 35) {
        return '컨디션이 ${p.condition}이야. 오늘은 공부보다 낮잠이 이득이야. 쉬어야 보상도 다시 커져.';
      }
      if (n >= 3) return '요즘 자주 지쳐 보여. 하루에 문제 두세 개만 풀고 나머지는 쉬어도 충분히 자라.';
      return _one(['커피 한 잔 하고 와. 창밖 비 구경도 좋아.', '고양이 한 번 쓰다듬고 와. 진짜로 머리가 맑아져.', '지칠 땐 기타 한 곡. 쉬는 것도 실력이야.']);
    }
    if (has(['틀린', '모르', '이해', '왜틀', '오답'])) {
      _bump('t_wrong');
      if (p.wrong.isEmpty) return '틀린 문제가 아직 없네! 그럼 새 문제에 도전해 보자.';
      final id = p.wrong.keys.last;
      Problem? prob;
      try {
        prob = problemById(id);
      } catch (_) {}
      if (prob == null) return '오답 노트를 열어 보면 틀린 문제를 다시 풀 수 있어.';
      final c = conceptById(prob.concept);
      return '"${prob.title}" 말이지? 핵심은 "${c.title}"이야. ${prob.explain} 개념 카드를 한 번 읽고 다시 풀어 봐.';
    }
    if (has(['돈', '코인', '외주', '알바', '벌'])) {
      _bump('t_money');
      final tip = p.money >= 40
          ? '지금 ${p.money}코인 있네. 기계식 키보드부터 사면 외주 보상이 20% 올라.'
          : '외주 게시판에서 의뢰를 받아. 어려운 의뢰일수록 많이 줘.';
      return '$tip 코드 리뷰랑 모의 면접도 잘하면 코인을 줘.';
    }
    if (has(['면접', '인터뷰'])) {
      _bump('t_interview');
      return _one([
        '면접은 "정의 → 이유 → 예시" 순서로 말하면 반은 먹고 들어가.',
        '모르는 건 모른다고 하고, 어떻게 찾아볼지를 말해. 그게 더 점수 높아.',
        '경험을 말할 땐 상황, 한 일, 배운 점. 짧게 세 줄.',
      ]);
    }
    if (has(['sql', '쿼리', 'join', '조인', 'db'])) {
      _bump('t_sql');
      return _one([
        'SQL 은 결과 표를 먼저 그려 보고 거꾸로 쿼리를 짜면 쉬워.',
        'JOIN 이 헷갈리면 두 표를 종이에 그리고 이을 열에 선을 그어 봐.',
        'GROUP BY 를 쓰면 SELECT 에는 묶은 열이나 집계만 올 수 있어. 이것만 기억해.',
      ]);
    }
    if (has(['깃', 'git', '커밋', '브랜치'])) {
      _bump('t_git');
      return _one(['깃이 무서우면 새 브랜치에서 실험해. main 만 지키면 다 되돌릴 수 있어.', 'push -f 는 혼자 쓰는 브랜치에서만. 이거 하나만 지켜도 팀에서 사랑받아.']);
    }
    if (has(['공부', '뭐하', '뭘하', '추천', '오늘뭐'])) {
      _bump('t_study');
      final w = _weakest();
      final next = nextProblem(w.trunk, p.solved);
      return '${w.title} 쪽이 제일 덜 자랐어. "${next.title}"부터 해 보자. ${p.condition >= 70 ? '컨디션 좋을 때라 보상도 커.' : ''}'.trim();
    }
    if (has(['고양이', '냥'])) {
      _bump('t_cat');
      return _one([
        '네 고양이 이름 아직 안 지었지? 나는 우리 집 애를 "널(null)"이라고 불러.',
        '고양이한테 코드를 한 줄씩 설명해 봐. 러버덕 디버깅이라고, 진짜 돼.',
        '고양이는 높은 곳을 좋아해. 캣타워 하나 들여 줘.',
      ]);
    }
    if (has(['선배', '왜개발', '어떻게'])) {
      _bump('t_story');
      final n = _mem('t_story');
      const story = [
        '나도 처음엔 디자인 전공이었어. 웹사이트 하나 고치다가 코드가 재밌어졌지.',
        '첫 회사에서 운영 DB 를 지울 뻔했어. 그 뒤로 백업부터 확인해.',
        '지금도 매일 모르는 게 나와. 다만 찾는 속도가 빨라졌을 뿐이야.',
      ];
      return story[(n - 1) % story.length];
    }
    if (has(['고마', '감사', '땡큐'])) {
      return _one(['천만에! 막히면 또 와.', '응응, 화이팅.', '고맙긴. 커피 한 잔 사.']);
    }
    _bump('t_other');
    return _one(['음, 그건 나도 찾아봐야 알겠다. 공부, 외주, 면접, SQL, 깃 얘기라면 바로 답해 줄게.', '흠, 그건 잘 모르겠어. 오늘 뭐 공부할지부터 정해 볼까?']);
  }

  /// 대화를 남긴다 (최근 60개).
  void record(String who, String text) {
    p.chat.add([who, text]);
    while (p.chat.length > 60) {
      p.chat.removeAt(0);
    }
  }
}

/// 게임 속 "코드 리뷰 AI". 실제 AI 없이, 미리 써 둔 PR 과 흔한 실수별 코멘트로 채점한다.
class ReviewIssue {
  const ReviewIssue(this.line, this.kind, this.comment);
  final int line;
  final String kind; // 버그, 보안, 성능, 읽기 쉬움
  final String comment;
}

class PullRequest {
  const PullRequest(this.id, this.author, this.title, this.lang, this.lines, this.issues, {this.okNotes = const {}});
  final String id;
  final String author;
  final String title;
  final String lang;
  final List<String> lines;
  final List<ReviewIssue> issues;

  /// 문제없는 줄을 짚었을 때 해 주는 말 (줄 번호 → 말). 없으면 기본 말.
  final Map<int, String> okNotes;
}

class ReviewResult {
  ReviewResult(this.score, this.found, this.missed, this.falseFlags, this.summary);
  final int score; // 0~100
  final List<ReviewIssue> found;
  final List<ReviewIssue> missed;
  final List<(int, String)> falseFlags;
  final String summary;
}

const pullRequests = <PullRequest>[
  PullRequest(
    'pr_login',
    '도윤',
    '로그인 기능 추가',
    'python',
    [
      'def login(user, pw):',
      '    print("로그인 시도:", user, pw)',
      '    row = db.query("SELECT * FROM users WHERE name = \'" + user + "\'")',
      '    if row and row.pw == pw:',
      '        return True',
      '    return False',
    ],
    [
      ReviewIssue(1, '보안', '비밀번호를 로그에 찍으면 안 돼요. 로그가 새면 비밀번호도 새요.'),
      ReviewIssue(2, '보안', '문자열을 이어 붙인 쿼리는 SQL 인젝션에 열려 있어요. 매개변수(?)를 써요.'),
      ReviewIssue(3, '보안', '비밀번호를 평문으로 비교해요. 해시로 저장하고 비교해요.'),
    ],
    okNotes: {4: '맞으면 True 를 돌려주는 건 괜찮아요.'},
  ),
  PullRequest(
    'pr_avg',
    '하린',
    '평균 점수 함수',
    'python',
    [
      'def average(scores):',
      '    total = 0',
      '    for s in scores:',
      '        total += s',
      '    return total / len(scores)',
    ],
    [
      ReviewIssue(4, '버그', '빈 목록이면 0으로 나눠서 오류가 나요. 비어 있을 때를 먼저 처리해요.'),
      ReviewIssue(1, '읽기 쉬움', 'sum(scores) 를 쓰면 1~3번 줄을 한 줄로 줄일 수 있어요.'),
    ],
  ),
  PullRequest(
    'pr_loop',
    '서준',
    '목록 화면 렌더링',
    'javascript',
    [
      'const items = await fetchItems();',
      'for (let i = 0; i <= items.length; i++) {',
      '  list.innerHTML += `<li>\${items[i].name}</li>`;',
      '}',
    ],
    [
      ReviewIssue(1, '버그', '<= 라서 마지막에 없는 칸을 읽어요. < 로 바꿔요.'),
      ReviewIssue(2, '성능', '반복마다 innerHTML 을 고치면 느려요. 한 번에 모아서 넣어요.'),
      ReviewIssue(2, '보안', '이름을 그대로 HTML 에 넣으면 스크립트가 끼어들 수 있어요(XSS). textContent 를 써요.'),
    ],
  ),
  PullRequest(
    'pr_sql',
    '유나',
    '주문 목록 쿼리',
    'sql',
    ['SELECT *', 'FROM orders', 'WHERE status = \'done\'', 'ORDER BY created_at'],
    [ReviewIssue(0, '성능', '* 대신 필요한 열만 골라요. 표가 커지면 느려져요.'), ReviewIssue(3, '버그', '최근 주문부터 보려면 DESC 가 필요해요.')],
    okNotes: {2: '완료된 주문만 거르는 건 요구사항과 맞아요.'},
  ),
  PullRequest(
    'pr_dict',
    '태오',
    '설정 읽기',
    'python',
    [
      'import json',
      'config = json.load(open("config.json"))',
      'port = config["Port"]',
      'debug = config["debug"] == "true"',
    ],
    [
      ReviewIssue(1, '버그', '파일을 열고 닫지 않아요. with open(...) as f: 로 써요.'),
      ReviewIssue(2, '버그', '키 이름이 "Port" 와 "port" 중 무엇인지 확인해요. 없으면 KeyError 가 나요. config.get 을 써요.'),
    ],
    okNotes: {3: 'JSON 의 문자열 "true" 를 비교하는 건 설정 형식에 따라 괜찮아요.'},
  ),
  PullRequest(
    'pr_git',
    '보라',
    '급한 수정',
    'bash',
    ['git add .', 'git commit -m "수정"', 'git push -f origin main'],
    [
      ReviewIssue(0, '보안', 'add . 는 .env 같은 비밀 파일까지 올릴 수 있어요. 필요한 파일만 add 해요.'),
      ReviewIssue(1, '읽기 쉬움', '"수정" 은 무엇을 고쳤는지 알 수 없어요. 무엇을 왜 고쳤는지 써요.'),
      ReviewIssue(2, '버그', 'main 에 강제 push 하면 팀원 작업이 사라질 수 있어요.'),
    ],
  ),
  PullRequest(
    'pr_pandas',
    '민지',
    '판매 순위 표',
    'python',
    ['df = pd.read_csv("sales.csv")', 'df.sort_values("amount")', 'top = df.head(5)', 'print(top)'],
    [ReviewIssue(1, '버그', 'sort_values 는 새 표를 돌려줘요. 받아 두지 않으면 정렬이 사라져요. 그리고 순위는 ascending=False.')],
    okNotes: {2: 'head(5) 로 다섯 줄을 고르는 건 맞아요.', 0: 'CSV 를 읽는 건 괜찮아요.'},
  ),
  PullRequest(
    'pr_api',
    '지수',
    '회원 삭제 API',
    'python',
    ['@app.get("/users/{id}/delete")', 'def delete_user(id: int):', '    db.delete(id)', '    return {"ok": True}'],
    [
      ReviewIssue(0, '버그', '지우는 일은 GET 이 아니라 DELETE 메서드로 받아요. 링크만 눌러도 지워질 수 있어요.'),
      ReviewIssue(2, '보안', '누가 지우는지 확인(권한 검사) 없이 바로 지워요.'),
    ],
  ),
];

PullRequest pullRequestById(String id) => pullRequests.firstWhere((p) => p.id == id);

/// 짚은 줄들로 리뷰를 채점한다.
ReviewResult gradeReview(PullRequest pr, Set<int> flagged) {
  final issueLines = pr.issues.map((e) => e.line).toSet();
  final found = pr.issues.where((e) => flagged.contains(e.line)).toList();
  final missed = pr.issues.where((e) => !flagged.contains(e.line)).toList();
  final falseFlags = <(int, String)>[
    for (final l in flagged.where((l) => !issueLines.contains(l)).toList()..sort())
      (l, pr.okNotes[l] ?? '${l + 1}번 줄은 문제없어 보여요.'),
  ];
  final hitLines = found.map((e) => e.line).toSet().length;
  final base = issueLines.isEmpty ? 100 : (hitLines / issueLines.length * 100);
  final score = (base - falseFlags.length * 15).round().clamp(0, 100);
  final String summary;
  if (score >= 90) {
    summary = '완벽한 리뷰예요. ${pr.author} 님이 고맙대요.';
  } else if (score >= 60) {
    summary = '중요한 곳은 잘 짚었어요. 놓친 곳만 다시 봐요.';
  } else if (falseFlags.length > found.length) {
    summary = '문제없는 줄을 많이 짚었어요. 확실한 곳만 골라 봐요.';
  } else {
    summary = '아직 놓친 곳이 많아요. 보안과 경계값부터 살펴봐요.';
  }
  return ReviewResult(score, found, missed, falseFlags, summary);
}

/// 리뷰 점수에 따른 코인.
int reviewPay(int score) => score >= 90 ? 12 : (score >= 60 ? 7 : 2);

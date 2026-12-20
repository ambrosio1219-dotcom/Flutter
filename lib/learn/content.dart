import '../model/progress.dart';
import 'sql_engine.dart';
import '../ai/generator.dart';

/// 학습 줄기 다섯 개. 줄기 → 가지 → 잎(문제) 로 뻗는다.
enum Trunk { bug, sql, git, test, interview }

class TrunkInfo {
  const TrunkInfo(this.trunk, this.title, this.blurb, this.branches, this.stat);
  final Trunk trunk;
  final String title;
  final String blurb;
  final List<String> branches;
  final Stat stat;
}

const trunks = <TrunkInfo>[
  TrunkInfo(Trunk.bug, '진짜 버그 잡기', '틀린 줄을 눌러 고쳐요', ['파이썬 기초', '반복문', '자료구조', '함수', 'pandas', '자바스크립트'], Stat.front),
  TrunkInfo(Trunk.sql, 'SQL 퍼즐', '블록을 끼워 결과 표를 맞춰요', ['조회', '필터', '정렬', '그룹·집계', '조인', '서브쿼리'], Stat.back),
  TrunkInfo(Trunk.git, '깃 위기 탈출', '사고 난 저장소를 구해요', ['커밋', '되돌리기', '브랜치', '충돌'], Stat.team),
  TrunkInfo(Trunk.test, '코딩 테스트', '출력을 예상하고 속도를 따져요', ['출력 예측', '시간 복잡도', '문자열'], Stat.algo),
  TrunkInfo(Trunk.interview, '면접 질문', '선배가 묻는 CS 질문', ['운영체제', '네트워크', '데이터베이스', '웹 API'], Stat.team),
];

TrunkInfo trunkInfo(Trunk t) => trunks.firstWhere((e) => e.trunk == t);

/// 개념 카드의 확인 문제.
class Quiz {
  const Quiz(this.question, this.options, this.answer, this.why);
  final String question;
  final List<String> options;
  final int answer;
  final String why;
}

/// 개념 카드 (도감에 모인다).
class Concept {
  const Concept(this.id, this.trunk, this.title, this.pages, this.code, this.quiz);
  final String id;
  final Trunk trunk;
  final String title;
  final List<String> pages;
  final String code;
  final Quiz quiz;
}

abstract class Problem {
  const Problem({
    required this.id,
    required this.trunk,
    required this.branch,
    required this.title,
    required this.story,
    required this.concept,
    required this.hints,
    required this.explain,
  });
  final String id;
  final Trunk trunk;
  final String branch;
  final String title;
  final String story;
  final String concept;
  final List<String> hints; // 사수 선배의 3단계 힌트
  final String explain;

  Stat get stat => trunkInfo(trunk).stat;

  /// 힌트를 덜 볼수록 보상이 크다.
  int reward(int hintsUsed) => (3 - hintsUsed).clamp(1, 3);
}

class BugProblem extends Problem {
  const BugProblem({
    required super.id,
    required super.branch,
    required super.title,
    required super.story,
    required super.concept,
    required super.hints,
    required super.explain,
    required this.lang,
    required this.lines,
    required this.bugLine,
    required this.fixes,
    required this.duck,
  }) : super(trunk: Trunk.bug);
  final String lang;
  final List<String> lines;
  final int bugLine;
  final List<String> fixes; // 첫 번째가 정답 (화면에서는 섞는다)
  final List<String> duck; // 고양이가 한 줄씩 읽어 주는 말
}

class SqlProblem extends Problem {
  const SqlProblem({
    required super.id,
    required super.branch,
    required super.title,
    required super.story,
    required super.concept,
    required super.hints,
    required super.explain,
    required this.target,
    required this.columns,
    this.tables = const ['devs', 'bugs'],
    this.joins = const [],
    this.wheres = const [],
    this.groups = const [],
    this.orders = const [],
  }) : super(trunk: Trunk.sql);
  final SqlQuery target;
  final List<String> columns;
  final List<String> tables;
  final List<Join> joins;
  final List<Where> wheres;
  final List<String> groups;
  final List<Order> orders;

  bool get ordered => target.orderBy != null;
}

class ChoiceProblem extends Problem {
  const ChoiceProblem({
    required super.id,
    required super.trunk,
    required super.branch,
    required super.title,
    required super.story,
    required super.concept,
    required super.hints,
    required super.explain,
    required this.question,
    required this.options,
    this.code = '',
  });
  final String question;
  final String code;
  final List<String> options; // 첫 번째가 정답 (화면에서는 섞는다)
}

// ───────────────────────────── 개념 카드 ─────────────────────────────

const concepts = <Concept>[
  Concept(
    'py_index',
    Trunk.bug,
    '리스트 인덱스',
    [
      '리스트의 칸 번호(인덱스)는 0부터 셉니다.',
      '길이가 3이면 칸 번호는 0, 1, 2 예요. 3번 칸은 없어서 IndexError 가 납니다.',
      '맨 뒤 칸은 -1 로 꺼낼 수 있어요. 길이를 몰라도 안전해요.',
    ],
    'fruits = ["사과", "배", "귤"]\nprint(fruits[0])   # 사과\nprint(fruits[-1])  # 귤',
    Quiz(
      'nums = [4, 7, 9] 에서 9 를 꺼내는 코드는?',
      ['nums[-1]', 'nums[3]', 'nums(2)'],
      0,
      '마지막 칸은 -1 또는 2 번 칸이에요. 3 번 칸은 없어요.',
    ),
  ),
  Concept(
    'py_range',
    Trunk.bug,
    'range 의 끝',
    [
      'range(a, b) 는 a 부터 b 바로 앞까지 셉니다.',
      'range(1, 5) 는 1, 2, 3, 4. 5 는 들어가지 않아요.',
      '1부터 n까지 돌고 싶으면 range(1, n + 1) 처럼 하나 더 써요.',
    ],
    'for i in range(1, 4):\n    print(i)   # 1 2 3',
    Quiz('range(2, 6) 에 들어 있지 않은 수는?', ['6', '2', '5'], 0, '끝 숫자 6 은 포함되지 않아요.'),
  ),
  Concept(
    'py_dict',
    Trunk.bug,
    '딕셔너리 키',
    [
      '딕셔너리는 키로 값을 찾아요.',
      '키는 글자 하나까지 정확히 같아야 해요. "name" 과 "Name" 은 다른 키예요.',
      '없을 수도 있는 키는 get 으로 꺼내면 오류 대신 None 이 나와요.',
    ],
    'user = {"name": "지석"}\nprint(user["name"])\nprint(user.get("age"))  # None',
    Quiz('d = {"a": 1} 에서 d["A"] 를 하면?', ['KeyError', '1', 'None'], 0, '대소문자가 다르면 다른 키라서 KeyError 가 나요.'),
  ),
  Concept(
    'py_return',
    Trunk.bug,
    '함수의 return',
    ['함수가 값을 돌려주려면 return 을 써야 해요.', 'return 이 없으면 함수는 None 을 돌려줘요.', 'print 는 화면에 보여 줄 뿐, 값을 돌려주지 않아요.'],
    'def double(x):\n    return x * 2\n\nprint(double(4))  # 8',
    Quiz('return 없이 끝난 함수의 결과는?', ['None', '0', '오류'], 0, '파이썬은 return 이 없으면 None 을 돌려줘요.'),
  ),
  Concept(
    'py_type',
    Trunk.bug,
    '문자와 숫자',
    ['input() 으로 받은 값은 언제나 문자열이에요.', '"23" + 1 은 문자와 숫자를 더하려 해서 TypeError 가 나요.', 'int() 로 숫자로 바꾼 뒤에 계산해요.'],
    'age = int("23")\nprint(age + 1)  # 24',
    Quiz('"7" * 2 의 결과는?', ['"77"', '14', '오류'], 0, '문자열에 곱하기를 하면 그만큼 이어 붙여요.'),
  ),
  Concept(
    'pd_sort',
    Trunk.bug,
    'pandas 정렬',
    [
      'df.sort_values("열") 은 그 열 기준으로 줄을 정렬해요.',
      '기본은 작은 값부터(오름차순)예요.',
      '큰 값부터 보려면 ascending=False 를 넣어요. head(3) 은 위의 세 줄이에요.',
    ],
    'df.sort_values("price", ascending=False).head(3)',
    Quiz(
      '점수 높은 순 5명을 보는 코드는?',
      [
        'df.sort_values("score", ascending=False).head(5)',
        'df.sort_values("score").head(5)',
        'df.head(5).sort_values("score")',
      ],
      0,
      '먼저 큰 값부터 정렬하고 위에서 5줄을 잘라요.',
    ),
  ),
  Concept(
    'js_eq',
    Trunk.bug,
    '자바스크립트 === ',
    ['=== 는 값과 자료형이 모두 같아야 true 예요.', '"5" === 5 는 문자와 숫자라서 false.', 'Number("5") 처럼 자료형을 맞춘 뒤 비교해요.'],
    'console.log("5" === 5);          // false\nconsole.log(Number("5") === 5);  // true',
    Quiz('"1" === 1 의 결과는?', ['false', 'true', '오류'], 0, '자료형이 달라서 false 예요.'),
  ),
  Concept(
    'js_loop',
    Trunk.bug,
    '배열 길이와 반복',
    ['배열 길이가 3이면 칸 번호는 0, 1, 2.', 'i <= length 로 돌면 없는 칸까지 가서 undefined 가 나와요.', '그래서 보통 i < length 로 씁니다.'],
    'for (let i = 0; i < arr.length; i++) {\n  console.log(arr[i]);\n}',
    Quiz('길이 4 배열을 끝까지 도는 조건은?', ['i < 4', 'i <= 4', 'i < 3'], 0, '칸 번호는 0~3 이라 i < 4 까지예요.'),
  ),
  Concept(
    'sql_select',
    Trunk.sql,
    'SELECT 와 FROM',
    ['SELECT 뒤에는 보고 싶은 열, FROM 뒤에는 표 이름을 써요.', '열 순서대로 결과 표가 만들어져요.', 'SELECT * 는 모든 열이에요. 꼭 필요한 열만 고르는 습관이 좋아요.'],
    'SELECT name, team\nFROM devs;',
    Quiz(
      'devs 표에서 이름만 보는 SQL 은?',
      ['SELECT name FROM devs', 'FROM devs SELECT name', 'SELECT devs FROM name'],
      0,
      'SELECT 열 FROM 표 순서예요.',
    ),
  ),
  Concept(
    'sql_where',
    Trunk.sql,
    'WHERE 로 거르기',
    ['WHERE 는 조건에 맞는 줄만 남겨요.', "글자는 작은따옴표로 감싸요: team = '백엔드'", '숫자는 > < >= 같은 비교도 할 수 있어요.'],
    "SELECT name\nFROM devs\nWHERE team = '백엔드';",
    Quiz(
      '커피를 3잔 넘게 마신 사람만 남기는 조건은?',
      ['WHERE coffee > 3', 'WHERE coffee = 3', 'ORDER BY coffee'],
      0,
      '넘게 = 보다 크다(>) 예요.',
    ),
  ),
  Concept(
    'sql_order',
    Trunk.sql,
    'ORDER BY 정렬',
    ['ORDER BY 열 은 그 열로 줄을 정렬해요.', '기본은 작은 값부터, DESC 를 붙이면 큰 값부터예요.', '랭킹을 만들 때 자주 써요.'],
    'SELECT name, coffee\nFROM devs\nORDER BY coffee DESC;',
    Quiz('큰 값부터 정렬하는 키워드는?', ['DESC', 'ASC', 'DOWN'], 0, 'DESC 는 내림차순이에요.'),
  ),
  Concept(
    'sql_group',
    Trunk.sql,
    'GROUP BY 와 집계',
    [
      'GROUP BY 열 은 같은 값끼리 한 줄로 묶어요.',
      '묶은 줄마다 COUNT(*) 로 개수, SUM(열) 로 합계를 구해요.',
      'SELECT 에는 묶은 열이나 집계만 올 수 있어요. pandas 의 groupby 와 같은 생각이에요.',
    ],
    'SELECT team, COUNT(*)\nFROM devs\nGROUP BY team;',
    Quiz('팀별 커피 합계에 쓰는 함수는?', ['SUM(coffee)', 'COUNT(coffee)', 'MAX(team)'], 0, '합계는 SUM 이에요.'),
  ),
  Concept(
    'sql_join',
    Trunk.sql,
    'JOIN 으로 잇기',
    ['JOIN 은 두 표를 같은 값으로 이어 붙여요.', 'bugs.dev_id 와 devs.id 가 같은 줄끼리 짝을 지어요.', '이어 붙인 뒤에는 표이름.열 처럼 어느 표의 열인지 밝혀요.'],
    'SELECT bugs.id, devs.name\nFROM bugs\nJOIN devs ON bugs.dev_id = devs.id;',
    Quiz('JOIN 에서 두 표를 잇는 기준을 쓰는 곳은?', ['ON', 'WHERE', 'GROUP BY'], 0, 'ON 뒤에 어떤 열끼리 같아야 하는지 써요.'),
  ),
  Concept(
    'git_commit',
    Trunk.git,
    '커밋과 스테이징',
    [
      'git add 는 다음 커밋에 넣을 파일을 무대(스테이징)에 올려요.',
      'git commit 은 무대 위 파일을 한 번에 기록해요.',
      '무대에서 내릴 때는 git restore --staged 파일 이에요.',
    ],
    'git add app.py\ngit commit -m "로그인 고침"\ngit restore --staged secret.txt',
    Quiz(
      '마지막 커밋 메시지만 고치는 명령은?',
      ['git commit --amend', 'git reset --hard', 'git push -f'],
      0,
      '--amend 는 바로 전 커밋을 다시 써요.',
    ),
  ),
  Concept(
    'git_branch',
    Trunk.git,
    '브랜치와 stash',
    ['브랜치는 따로 작업하는 갈래예요.', '하던 걸 커밋하기 애매할 때 git stash 로 잠깐 치워 둘 수 있어요.', 'git stash pop 으로 다시 꺼내요.'],
    'git stash\ngit switch hotfix\n# ... 급한 수정\ngit switch main\ngit stash pop',
    Quiz('치워 둔 작업을 다시 꺼내는 명령은?', ['git stash pop', 'git pull', 'git clean'], 0, 'pop 은 맨 위의 stash 를 꺼내요.'),
  ),
  Concept(
    'big_o',
    Trunk.test,
    '시간 복잡도',
    ['입력이 n 개일 때 일이 얼마나 늘어나는지 보는 눈이에요.', '리스트를 한 번 훑으면 O(n), 이중 for 는 O(n²).', '딕셔너리 조회는 평균 O(1) 이라서 빠르게 찾을 때 좋아요.'],
    'seen = set()\nfor x in nums:      # O(n)\n    if x in seen:   # 평균 O(1)\n        print("중복!")\n    seen.add(x)',
    Quiz('이중 for 문의 시간 복잡도는?', ['O(n²)', 'O(n)', 'O(1)'], 0, '바깥 n 번 × 안쪽 n 번이에요.'),
  ),
  Concept(
    'cs_basics',
    Trunk.interview,
    'CS 기본 질문',
    ['프로세스는 실행 중인 프로그램, 스레드는 그 안에서 일하는 흐름이에요.', 'GET 은 가져오기, POST 는 새로 보내기에 주로 써요.', '인덱스는 책의 찾아보기처럼 조회를 빠르게 해 줘요.'],
    '# FastAPI\n@app.get("/users/{user_id}")\ndef read_user(user_id: int):\n    return {"id": user_id}',
    Quiz('같은 프로세스의 메모리를 나눠 쓰는 것은?', ['스레드', '다른 프로세스', '파일'], 0, '스레드끼리는 프로세스의 메모리를 함께 써요.'),
  ),
];

Concept conceptById(String id) => concepts.firstWhere((c) => c.id == id);

// ───────────────────────────── 문제 ─────────────────────────────

const bugProblems = <BugProblem>[
  BugProblem(
    id: 'bug_index',
    branch: '파이썬 기초',
    title: '마지막 점수',
    story: '성적표 스크립트가 IndexError 로 멈췄어요.',
    concept: 'py_index',
    lang: 'python',
    lines: ['scores = [72, 85, 90]', 'last = scores[3]', 'print(last)'],
    bugLine: 1,
    fixes: ['last = scores[-1]', 'last = scores(3)', 'last = scores[3.0]'],
    duck: ['점수 세 개를 리스트에 담았어.', '3번 칸을 꺼내... 칸이 몇 번까지 있더라?', '꺼낸 값을 화면에 찍어.'],
    hints: ['오류 이름이 IndexError 야. 칸을 꺼내는 줄이 어디지?', '파이썬 인덱스는 0부터 세.', '길이가 3이면 마지막 칸은 2번, 또는 -1번이야.'],
    explain: '칸 번호는 0, 1, 2 라서 3번 칸이 없었어요. -1 은 언제나 마지막 칸이에요.',
  ),
  BugProblem(
    id: 'bug_range',
    branch: '반복문',
    title: '1부터 5까지 더하기',
    story: '15가 나와야 하는데 10이 나와요.',
    concept: 'py_range',
    lang: 'python',
    lines: ['total = 0', 'for i in range(1, 5):', '    total += i', 'print(total)  # 15 가 나와야 해'],
    bugLine: 1,
    fixes: ['for i in range(1, 6):', 'for i in range(0, 5):', 'for i in range(5):'],
    duck: ['합계를 0에서 시작해.', '1부터 5... 바로 앞까지 도는 거였나?', 'i 를 하나씩 더해.', '합계를 찍어.'],
    hints: ['10 = 1+2+3+4 야. 뭐가 빠졌을까?', 'range 의 끝 숫자는 포함되지 않아.', '5까지 넣으려면 range(1, 6).'],
    explain: 'range(1, 5) 는 1~4 만 돌아요. 끝을 하나 늘려 range(1, 6) 으로 써요.',
  ),
  BugProblem(
    id: 'bug_dict',
    branch: '자료구조',
    title: '회원 이름 꺼내기',
    story: "KeyError: 'Name' 이 났어요.",
    concept: 'py_dict',
    lang: 'python',
    lines: ['user = {"name": "지석", "age": 23}', 'print(user["Name"])'],
    bugLine: 1,
    fixes: ['print(user["name"])', 'print(user.name)', 'print(user[0])'],
    duck: ['이름과 나이를 딕셔너리에 담았어.', '"Name" 키로 꺼내... 담을 때는 뭐라고 썼지?'],
    hints: ['KeyError 는 그런 키가 없다는 뜻이야.', '키는 대소문자까지 똑같아야 해.', '담을 때 쓴 키는 소문자 "name".'],
    explain: '딕셔너리 키는 글자 하나까지 같아야 해요. "Name" 이 아니라 "name" 이에요.',
  ),
  BugProblem(
    id: 'bug_type',
    branch: '자료구조',
    title: '내년 나이',
    story: 'TypeError: can only concatenate str 이 났어요.',
    concept: 'py_type',
    lang: 'python',
    lines: ['age = input("나이: ")   # "23"', 'next_year = age + 1', 'print(next_year)'],
    bugLine: 1,
    fixes: ['next_year = int(age) + 1', 'next_year = age + "1"', 'next_year = str(age + 1)'],
    duck: ['입력을 받아. 입력은 늘 글자였지.', '글자에 숫자 1을 더해...?', '결과를 찍어.'],
    hints: ['오류가 str 이야기를 해.', 'input() 은 문자열을 돌려줘.', 'int() 로 숫자로 바꾼 뒤 더해.'],
    explain: '"23" 은 글자라서 숫자와 더할 수 없어요. int(age) 로 바꾸면 24 가 돼요.',
  ),
  BugProblem(
    id: 'bug_return',
    branch: '함수',
    title: '더하기 함수',
    story: '결과가 None 으로 나와요.',
    concept: 'py_return',
    lang: 'python',
    lines: ['def add(a, b):', '    a + b', '', 'result = add(2, 3)', 'print(result)  # None ?'],
    bugLine: 1,
    fixes: ['    return a + b', '    print(a + b)', '    a + b;'],
    duck: ['더하기 함수를 만들어.', '둘을 더해... 그리고 그 값은 어디로 가지?', '', '2와 3을 넣어 불러.', '돌려받은 값을 찍어.'],
    hints: ['None 은 함수가 아무것도 돌려주지 않았다는 뜻이야.', '계산은 했는데 밖으로 내보내지 않았어.', 'return 을 붙여 봐.'],
    explain: 'return 이 없으면 함수는 None 을 돌려줘요. return a + b 로 값을 내보내요.',
  ),
  BugProblem(
    id: 'bug_pandas',
    branch: 'pandas',
    title: '비싼 상품 TOP 3',
    story: '가장 싼 상품 3개가 나와요.',
    concept: 'pd_sort',
    lang: 'python',
    lines: [
      'import pandas as pd',
      'df = pd.read_csv("sales.csv")',
      'top = df.sort_values("price", ascending=True)',
      'print(top.head(3))  # 비싼 순 3개',
    ],
    bugLine: 2,
    fixes: [
      'top = df.sort_values("price", ascending=False)',
      'top = df.sort_values("price").tail(1)',
      'top = df.sort_values("name", ascending=False)',
    ],
    duck: ['pandas 를 불러.', '판매 파일을 읽어.', '가격으로 정렬해. 오름차순이면 작은 값부터인데...', '위에서 세 줄을 찍어.'],
    hints: ['결과가 거꾸로 나왔다면 정렬 방향을 의심해 봐.', 'ascending=True 는 작은 값부터야.', 'ascending=False 로 바꿔.'],
    explain: '큰 값부터 보려면 ascending=False 예요. 그래야 head(3) 이 비싼 세 개가 돼요.',
  ),
  BugProblem(
    id: 'bug_js_eq',
    branch: '자바스크립트',
    title: '다섯을 찾아라',
    story: '"5" 를 넣어도 아무것도 안 찍혀요.',
    concept: 'js_eq',
    lang: 'js',
    lines: ['const input = "5";', 'if (input === 5) {', '  console.log("다섯!");', '}'],
    bugLine: 1,
    fixes: ['if (Number(input) === 5) {', 'if (input = 5) {', 'if (input === "five") {'],
    duck: ['입력은 글자 "5" 야.', '글자 "5" 와 숫자 5 를 === 로 비교해...', '맞으면 다섯! 을 찍어.', '조건 끝.'],
    hints: ['=== 는 자료형까지 같아야 참이야.', 'input 은 문자열, 5 는 숫자야.', 'Number(input) 으로 맞춰서 비교해.'],
    explain: '=== 는 자료형도 비교해요. 문자열을 Number() 로 바꾸면 5 === 5 가 돼요.',
  ),
  BugProblem(
    id: 'bug_js_loop',
    branch: '자바스크립트',
    title: '할 일 목록',
    story: '마지막에 undefined 가 찍혀요.',
    concept: 'js_loop',
    lang: 'js',
    lines: [
      'const tasks = ["회의", "코드 리뷰", "배포"];',
      'for (let i = 0; i <= tasks.length; i++) {',
      '  console.log(tasks[i]);',
      '}',
    ],
    bugLine: 1,
    fixes: [
      'for (let i = 0; i < tasks.length; i++) {',
      'for (let i = 1; i <= tasks.length; i++) {',
      'for (let i = 0; i <= tasks.length - 2; i++) {',
    ],
    duck: ['할 일 세 개를 담았어.', 'i 가 0부터 길이까지... 길이랑 같은 번호의 칸이 있나?', 'i 번 칸을 찍어.', '반복 끝.'],
    hints: ['undefined 는 없는 칸을 읽었다는 뜻이야.', '길이 3 배열의 칸 번호는 0, 1, 2.', '<= 를 < 로 바꿔.'],
    explain: 'i 가 3 일 때 tasks[3] 은 없어서 undefined 예요. i < tasks.length 로 멈춰요.',
  ),
];

const sqlProblems = <SqlProblem>[
  SqlProblem(
    id: 'sql_select',
    branch: '조회',
    title: '팀원 명단',
    story: '팀장님이 이름과 팀만 담긴 명단을 원해요.',
    concept: 'sql_select',
    target: SqlQuery(select: ['name', 'team'], from: 'devs'),
    columns: ['id', 'name', 'team', 'coffee'],
    hints: ['결과 표의 열이 무엇인지 먼저 봐.', 'name 과 team 두 열을 순서대로 골라.', 'FROM 은 개발자 표 devs.'],
    explain: 'SELECT name, team FROM devs. 필요한 열만 골라 보는 게 조회의 시작이에요.',
  ),
  SqlProblem(
    id: 'sql_where',
    branch: '필터',
    title: '백엔드 팀 찾기',
    story: '서버 장애! 백엔드 팀 이름만 빨리 뽑아 주세요.',
    concept: 'sql_where',
    target: SqlQuery(select: ['name'], from: 'devs', where: Where('team', '=', '백엔드')),
    columns: ['name', 'team', 'coffee'],
    wheres: [Where('team', '=', '백엔드'), Where('team', '=', '프론트'), Where('coffee', '>', 3)],
    hints: ['줄이 두 개만 남아야 해. 무엇으로 걸러야 할까?', 'WHERE 로 팀을 골라.', "WHERE team = '백엔드'"],
    explain: "WHERE team = '백엔드' 가 조건에 맞는 줄만 남겨요.",
  ),
  SqlProblem(
    id: 'sql_order',
    branch: '정렬',
    title: '커피왕 랭킹',
    story: '사내 게시판에 커피 많이 마신 순위를 올려요.',
    concept: 'sql_order',
    target: SqlQuery(select: ['name', 'coffee'], from: 'devs', orderBy: Order('coffee', desc: true)),
    columns: ['name', 'team', 'coffee'],
    orders: [Order('coffee', desc: true), Order('coffee'), Order('name')],
    hints: ['1등이 맨 위로 와야 해.', 'ORDER BY 로 커피 열을 정렬해.', '큰 값부터니까 DESC.'],
    explain: 'ORDER BY coffee DESC 로 큰 값부터 정렬해요.',
  ),
  SqlProblem(
    id: 'sql_group',
    branch: '그룹·집계',
    title: '팀별 인원',
    story: '회식 자리를 잡으려면 팀마다 몇 명인지 알아야 해요.',
    concept: 'sql_group',
    target: SqlQuery(select: ['team', 'COUNT(*)'], from: 'devs', groupBy: 'team'),
    columns: ['team', 'name', 'COUNT(*)', 'SUM(coffee)'],
    groups: ['team', 'name'],
    hints: ['팀 이름이 한 번씩만 나와야 해.', 'GROUP BY team 으로 묶어.', '묶은 뒤 COUNT(*) 로 사람 수를 세.'],
    explain: 'GROUP BY team 으로 묶고 COUNT(*) 로 셌어요. pandas 의 df.groupby("team").size() 와 같아요.',
  ),
  SqlProblem(
    id: 'sql_sum',
    branch: '그룹·집계',
    title: '팀별 커피 소비',
    story: '커피 원두를 팀별로 나눠 주문해요.',
    concept: 'sql_group',
    target: SqlQuery(select: ['team', 'SUM(coffee)'], from: 'devs', groupBy: 'team'),
    columns: ['team', 'COUNT(*)', 'SUM(coffee)', 'MAX(coffee)'],
    groups: ['team', 'name'],
    hints: ['이번엔 사람 수가 아니라 잔 수의 합이야.', '팀으로 묶는 건 같아.', 'SUM(coffee) 를 골라.'],
    explain: 'SUM(coffee) 는 묶인 줄의 커피를 모두 더해요.',
  ),
  SqlProblem(
    id: 'sql_join',
    branch: '조인',
    title: '열린 버그 담당자',
    story: '열린 버그마다 누가 맡았는지 이름으로 보고 싶어요.',
    concept: 'sql_join',
    target: SqlQuery(
      select: ['bugs.id', 'devs.name'],
      from: 'bugs',
      join: Join('devs', 'bugs.dev_id', 'devs.id'),
      where: Where('bugs.status', '=', '열림'),
    ),
    columns: ['bugs.id', 'devs.name', 'bugs.level', 'devs.team'],
    joins: [Join('devs', 'bugs.dev_id', 'devs.id'), Join('devs', 'bugs.id', 'devs.id')],
    wheres: [Where('bugs.status', '=', '열림'), Where('bugs.level', '=', '높음')],
    hints: ['bugs 표에는 이름이 없어. 이름은 devs 표에 있어.', 'bugs.dev_id 와 devs.id 가 같은 줄을 이어.', "마지막으로 WHERE bugs.status = '열림'."],
    explain: 'JOIN 으로 담당자 번호를 이름으로 바꾸고, WHERE 로 열린 버그만 남겼어요.',
  ),
];

const choiceProblems = <ChoiceProblem>[
  // 깃 위기 탈출
  ChoiceProblem(
    id: 'git_amend',
    trunk: Trunk.git,
    branch: '커밋',
    title: '오타 난 커밋',
    story: '방금 올린 커밋 메시지가 "로그인 고침ㅋ" 이에요. 아직 push 전이에요.',
    concept: 'git_commit',
    question: '메시지만 깔끔하게 고치려면?',
    options: ['git commit --amend', 'git reset --hard HEAD~1', 'git push -f'],
    hints: ['코드는 그대로 두고 싶어.', '바로 전 커밋을 다시 쓰는 옵션이 있어.', '--amend'],
    explain: 'commit --amend 는 바로 전 커밋을 고쳐 써요. reset --hard 는 작업까지 날려요.',
  ),
  ChoiceProblem(
    id: 'git_unstage',
    trunk: Trunk.git,
    branch: '되돌리기',
    title: '비밀 파일 add',
    story: 'git add . 를 했더니 .env 파일까지 무대에 올라갔어요.',
    concept: 'git_commit',
    question: '.env 만 무대에서 내리려면?',
    options: ['git restore --staged .env', 'git rm .env', 'git checkout main'],
    hints: ['파일을 지우면 안 돼. 무대에서만 내려.', 'staged 라는 말이 들어가.', 'git restore --staged .env'],
    explain: 'restore --staged 는 파일은 그대로 두고 스테이징만 취소해요. 그리고 .gitignore 에 .env 를 넣어요.',
  ),
  ChoiceProblem(
    id: 'git_stash',
    trunk: Trunk.git,
    branch: '브랜치',
    title: '급한 핫픽스',
    story: '기능 만들던 중에 운영 버그 연락이 왔어요. 지금 작업은 커밋하기 애매해요.',
    concept: 'git_branch',
    question: '하던 작업을 잠깐 치워 두려면?',
    options: ['git stash', 'git clean -fd', 'git reset --hard'],
    hints: ['나중에 다시 꺼내 써야 해.', '서랍에 넣어 두는 느낌.', 'git stash'],
    explain: 'stash 는 작업을 잠깐 보관해요. 핫픽스 뒤에 git stash pop 으로 꺼내요.',
  ),
  ChoiceProblem(
    id: 'git_conflict',
    trunk: Trunk.git,
    branch: '충돌',
    title: '충돌이 났어요',
    story: 'pull 했더니 app.py 에 <<<<<<< 표시가 생겼어요.',
    concept: 'git_branch',
    question: '올바른 순서는?',
    options: ['표시를 정리해 고친 뒤 add, commit', '파일을 지우고 다시 clone', 'push -f 로 덮어쓰기'],
    hints: ['두 사람의 수정이 같은 줄에서 만났어.', '어느 쪽을 남길지 직접 정해야 해.', '표시를 지우고 정리한 뒤 add → commit.'],
    explain: '충돌 표시 사이에서 남길 코드를 고르고, add 와 commit 으로 마무리해요. push -f 는 동료 작업을 날려요.',
  ),
  // 코딩 테스트
  ChoiceProblem(
    id: 'ct_sort',
    trunk: Trunk.test,
    branch: '출력 예측',
    title: '정렬 후 더하기',
    story: '코딩 테스트 1번 문제예요. 출력을 예상해요.',
    concept: 'py_index',
    question: '출력은?',
    code: 'nums = [3, 1, 2]\nnums.sort()\nprint(nums[0] + nums[-1])',
    options: ['4', '5', '3'],
    hints: ['sort() 뒤의 리스트를 먼저 적어 봐.', '[1, 2, 3] 이 돼.', '맨 앞 1 + 맨 뒤 3.'],
    explain: '정렬하면 [1, 2, 3]. 1 + 3 = 4 예요.',
  ),
  ChoiceProblem(
    id: 'ct_palin',
    trunk: Trunk.test,
    branch: '문자열',
    title: '회문 검사',
    story: '앞뒤가 같은 단어인지 확인해요.',
    concept: 'py_index',
    question: '출력은?',
    code: 's = "level"\nprint(s == s[::-1])',
    options: ['True', 'False', 'levellevel'],
    hints: ['[::-1] 은 뒤집기야.', '"level" 을 뒤집으면?', '똑같이 "level".'],
    explain: 's[::-1] 은 문자열을 뒤집어요. level 은 뒤집어도 같아서 True.',
  ),
  ChoiceProblem(
    id: 'ct_bigo',
    trunk: Trunk.test,
    branch: '시간 복잡도',
    title: '중복 찾기',
    story: '숫자 10만 개에서 중복을 찾아요. 이중 for 문은 시간 초과가 났어요.',
    concept: 'big_o',
    question: '더 빠른 방법은?',
    options: ['set 에 넣으며 이미 있는지 확인', 'for 문을 하나 더 감싸기', 'print 를 줄이기'],
    hints: ['이중 for 는 O(n²) 이야.', '이미 본 숫자를 빠르게 찾을 수 있으면 돼.', 'set 조회는 평균 O(1).'],
    explain: 'set 에 넣으며 확인하면 O(n) 이에요. 10만 개도 금방이에요.',
  ),
  // 면접
  ChoiceProblem(
    id: 'iv_thread',
    trunk: Trunk.interview,
    branch: '운영체제',
    title: '프로세스와 스레드',
    story: '면접관: 프로세스와 스레드의 차이를 설명해 볼래요?',
    concept: 'cs_basics',
    question: '가장 알맞은 답은?',
    options: ['스레드는 같은 프로세스의 메모리를 나눠 쓴다', '스레드가 프로세스보다 항상 느리다', '프로세스는 하나의 함수다'],
    hints: ['프로세스는 실행 중인 프로그램이야.', '스레드는 그 안의 일꾼.', '일꾼들은 같은 메모리를 함께 써.'],
    explain: '스레드는 한 프로세스 안에서 메모리를 공유해요. 그래서 가볍지만 동기화에 주의해야 해요.',
  ),
  ChoiceProblem(
    id: 'iv_http',
    trunk: Trunk.interview,
    branch: '네트워크',
    title: 'GET 과 POST',
    story: '면접관: GET 과 POST 는 언제 쓰나요?',
    concept: 'cs_basics',
    question: '가장 알맞은 답은?',
    options: ['GET 은 조회, POST 는 새 데이터를 보낼 때', '둘은 완전히 같다', 'POST 는 브라우저에서 못 쓴다'],
    hints: ['주소창에 치면 기본으로 무엇이 갈까?', '회원가입 폼은 데이터를 보내.', 'GET 은 가져오기, POST 는 보내기.'],
    explain: 'GET 은 주로 조회, POST 는 서버에 새 데이터를 만들 때 써요.',
  ),
  ChoiceProblem(
    id: 'iv_index',
    trunk: Trunk.interview,
    branch: '데이터베이스',
    title: '인덱스',
    story: '면접관: DB 인덱스를 걸면 뭐가 좋아지죠?',
    concept: 'cs_basics',
    question: '가장 알맞은 답은?',
    options: ['조회가 빨라지지만 쓰기는 조금 느려질 수 있다', '모든 게 느려진다', '저장 공간이 줄어든다'],
    hints: ['책 맨 뒤의 찾아보기를 떠올려 봐.', '찾기는 빨라지는데, 찾아보기도 고쳐 써야 해.', '조회 ↑, 쓰기 약간 ↓.'],
    explain: '인덱스는 조회를 빠르게 하지만, 데이터를 넣고 바꿀 때 인덱스도 고쳐야 해서 쓰기가 조금 느려질 수 있어요.',
  ),
  ChoiceProblem(
    id: 'iv_path',
    trunk: Trunk.interview,
    branch: '웹 API',
    title: 'FastAPI 경로',
    story: '면접관: /users/{user_id} 에서 user_id 는 뭐라고 부르나요?',
    concept: 'cs_basics',
    question: '알맞은 이름은?',
    options: ['경로 매개변수', '쿼리 문자열', '요청 본문'],
    hints: ['주소 안에 값이 들어가 있어.', '? 뒤에 붙는 건 쿼리야.', '경로(path) 안의 값.'],
    explain: '주소 경로 안에 들어간 값은 경로 매개변수예요. ?page=2 같은 건 쿼리 매개변수예요.',
  ),
];

List<Problem> get allProblems => [...bugProblems, ...sqlProblems, ...choiceProblems];

/// 문제 은행의 문제, 또는 문제 출제기가 만든 문제 (gen:...) 를 찾는다.
Problem problemById(String id) {
  if (ProblemGen.isGenerated(id)) {
    final g = ProblemGen.fromId(id);
    if (g != null) return g;
  }
  return allProblems.firstWhere((p) => p.id == id);
}

List<Problem> problemsOf(Trunk t, [String? branch]) =>
    allProblems.where((p) => p.trunk == t && (branch == null || p.branch == branch)).toList();

/// 아직 안 푼 다음 문제. 다 풀었으면 다시 처음부터.
Problem nextProblem(Trunk t, Set<String> solved) {
  final list = problemsOf(t);
  for (final b in trunkInfo(t).branches) {
    for (final p in list.where((p) => p.branch == b)) {
      if (!solved.contains(p.id)) return p;
    }
  }
  return list.first;
}

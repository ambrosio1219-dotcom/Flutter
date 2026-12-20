import 'dart:math';

/// 게임 속 "모의 면접관". 질문 은행에서 골라 묻고, 고른 답에 미리 써 둔 피드백을 준다.
class Answer {
  const Answer(this.text, this.score, this.feedback);
  final String text;
  final int score; // 0, 1, 2
  final String feedback;
}

class InterviewQ {
  const InterviewQ(this.id, this.level, this.topic, this.question, this.answers);
  final String id;
  final int level; // 1: 학생·인턴, 2: 신입, 3: 주니어
  final String topic;
  final String question;
  final List<Answer> answers; // 화면에서는 섞는다
}

const interviewBank = <InterviewQ>[
  InterviewQ('i_list_tuple', 1, '파이썬', '리스트와 튜플은 어떻게 달라요?', [
    Answer('리스트는 바꿀 수 있고 튜플은 못 바꿔요. 그래서 튜플은 사전 키로도 써요.', 2, '핵심(변경 가능 여부)과 쓰임새까지 말했어요.'),
    Answer('튜플이 더 빨라서 항상 튜플을 써요.', 1, '빠른 건 맞지만 "항상"은 지나쳐요. 바꿀 수 있는지가 핵심이에요.'),
    Answer('둘은 똑같고 괄호 모양만 달라요.', 0, '변경 가능 여부라는 큰 차이가 있어요.'),
  ]),
  InterviewQ('i_git', 1, '협업', 'git merge 와 rebase 는 언제 써요?', [
    Answer('merge 는 기록을 그대로 합치고, rebase 는 내 커밋을 위로 옮겨 기록을 곧게 해요. 함께 쓰는 브랜치는 rebase 하지 않아요.', 2, '차이와 주의점까지 말했어요.'),
    Answer('rebase 가 깔끔하니 늘 rebase 하고 push -f 해요.', 0, '함께 쓰는 브랜치에서 강제 push 는 위험해요.'),
    Answer('둘 다 브랜치를 합쳐요.', 1, '맞지만 차이를 설명하면 더 좋아요.'),
  ]),
  InterviewQ('i_http', 1, '네트워크', 'GET 과 POST 의 차이는?', [
    Answer('GET 은 조회, POST 는 생성처럼 서버 상태를 바꿀 때 써요. GET 은 주소에 값이 보여요.', 2, '의미와 특징을 함께 말했어요.'),
    Answer('POST 가 더 안전해서 다 POST 로 해요.', 0, '목적에 맞게 써야 해요. HTTPS 가 아니면 POST 도 안전하지 않아요.'),
    Answer('GET 은 빠르고 POST 는 느려요.', 1, '속도보다 쓰임새가 핵심이에요.'),
  ]),
  InterviewQ('i_sql_join', 1, '데이터베이스', 'INNER JOIN 과 LEFT JOIN 의 차이는?', [
    Answer('INNER 는 양쪽에 다 있는 행만, LEFT 는 왼쪽 행은 다 남기고 짝이 없으면 NULL 로 채워요.', 2, '정확해요.'),
    Answer('LEFT JOIN 은 왼쪽 표만 보여 줘요.', 1, '왼쪽 행을 다 남기는 건 맞지만 오른쪽 값도 붙어요.'),
    Answer('차이가 없어요.', 0, '짝이 없는 행을 남기는지가 달라요.'),
  ]),
  InterviewQ('i_process', 2, '운영체제', '프로세스와 스레드의 차이는?', [
    Answer('프로세스는 메모리를 따로 갖고, 스레드는 한 프로세스 안에서 메모리를 함께 써요. 그래서 스레드는 가볍지만 동기화가 필요해요.', 2, '차이와 장단점을 다 말했어요.'),
    Answer('스레드가 프로세스보다 무조건 좋아요.', 0, '공유 메모리 때문에 생기는 문제도 있어요.'),
    Answer('프로세스는 큰 것, 스레드는 작은 것이에요.', 1, '방향은 맞지만 메모리 공유를 말하면 좋아요.'),
  ]),
  InterviewQ('i_index', 2, '데이터베이스', '인덱스를 쓰면 왜 빨라지고, 단점은?', [
    Answer('정렬된 구조(B-트리 등)로 찾을 곳을 바로 가니 빨라요. 대신 저장 공간을 쓰고 쓰기가 느려져요.', 2, '장단점을 모두 말했어요.'),
    Answer('모든 열에 인덱스를 걸면 제일 빨라요.', 0, '쓰기가 느려지고 공간을 많이 써요.'),
    Answer('데이터를 미리 복사해 둬서 빨라요.', 1, '비슷하지만 "정렬된 구조"가 핵심이에요.'),
  ]),
  InterviewQ('i_rest', 2, '웹 API', 'REST API 를 설계할 때 무엇을 신경 써요?', [
    Answer('자원은 명사로 주소를 짓고, 동작은 HTTP 메서드로, 결과는 알맞은 상태 코드로 알려요.', 2, '핵심 원칙을 말했어요.'),
    Answer('주소에 /getUser, /deleteUser 처럼 동작을 써요.', 0, '동작은 메서드로 나타내요.'),
    Answer('JSON 으로만 주고받으면 돼요.', 1, '형식도 중요하지만 주소와 메서드 설계가 핵심이에요.'),
  ]),
  InterviewQ('i_conflict', 2, '협업', '코드 리뷰에서 의견이 부딪히면?', [
    Answer('근거(성능 수치, 문서)를 들고 이야기하고, 팀 규칙에 맞추거나 짧게 만나 정해요.', 2, '근거와 합의를 함께 말했어요.'),
    Answer('제가 맞으면 끝까지 설득해요.', 0, '팀의 결정 과정도 중요해요.'),
    Answer('그냥 상대 의견을 따라요.', 1, '배려는 좋지만 근거를 나누면 더 좋아요.'),
  ]),
  InterviewQ('i_bigo', 2, '알고리즘', '해시 테이블에서 찾기는 왜 O(1) 이에요?', [
    Answer('키를 해시 함수로 바로 칸 번호로 바꿔서 찾아가요. 충돌이 많으면 느려질 수 있어요.', 2, '원리와 예외까지 말했어요.'),
    Answer('데이터가 정렬되어 있어서요.', 0, '정렬은 이진 탐색(O(log n))의 이야기예요.'),
    Answer('컴퓨터가 빨라서요.', 0, '원리를 설명해야 해요.'),
  ]),
  InterviewQ('i_cache', 3, '시스템', '캐시를 쓸 때 조심할 점은?', [
    Answer('원본이 바뀌면 캐시가 오래된 값을 줄 수 있어요. 만료 시간과 무효화 규칙을 정해요.', 2, '일관성 문제를 정확히 짚었어요.'),
    Answer('캐시는 많을수록 좋아요.', 0, '메모리와 오래된 값 문제가 있어요.'),
    Answer('캐시 서버가 죽지 않게 해요.', 1, '중요하지만 데이터 일관성이 더 핵심이에요.'),
  ]),
  InterviewQ('i_test', 3, '품질', '테스트는 어떻게 나눠 짜요?', [
    Answer('작은 단위 테스트를 많이, 통합 테스트는 핵심 흐름만, 끝-끝 테스트는 꼭 필요한 곳만 둬요.', 2, '테스트 피라미드를 잘 설명했어요.'),
    Answer('화면 테스트만 하면 다 확인돼요.', 0, '느리고 깨지기 쉬워요.'),
    Answer('시간이 없으면 테스트는 나중에 해요.', 0, '나중은 잘 오지 않아요.'),
  ]),
  InterviewQ('i_deploy', 3, '운영', '배포 뒤 장애가 나면 어떻게 해요?', [
    Answer('먼저 이전 버전으로 되돌려 피해를 막고, 로그로 원인을 찾고, 다시 안 생기게 테스트와 기록을 남겨요.', 2, '복구 → 원인 → 재발 방지 순서가 좋아요.'),
    Answer('원인을 찾을 때까지 그대로 둬요.', 0, '사용자 피해부터 막아야 해요.'),
    Answer('서버를 다시 켜요.', 1, '임시로는 되지만 원인과 재발 방지가 필요해요.'),
  ]),
  InterviewQ('i_why', 1, '인성', '왜 개발자가 되고 싶어요?', [
    Answer('만든 것이 누군가의 불편을 덜어 줄 때가 좋아요. 그래서 캠프에서 매일 작은 프로젝트를 해요.', 2, '동기와 행동(근거)이 함께 있어요.'),
    Answer('연봉이 높아서요.', 1, '솔직하지만 일 자체에 대한 동기를 함께 말하면 좋아요.'),
    Answer('잘 모르겠어요.', 0, '짧게라도 자신의 경험을 말해 봐요.'),
  ]),
  InterviewQ('i_fail', 2, '인성', '실패했던 경험과 배운 점은?', [
    Answer('팀 프로젝트에서 브랜치 규칙 없이 일하다 충돌로 하루를 날렸어요. 그 뒤 PR 규칙을 만들어 지켰어요.', 2, '상황 → 행동 → 배움이 분명해요.'),
    Answer('실패한 적이 없어요.', 0, '배우는 사람인지 보여 주는 질문이에요.'),
    Answer('팀원이 잘못해서 망했어요.', 0, '남 탓보다 내가 배운 점을 말해요.'),
  ]),
];

/// 오늘 면접에 나올 질문 다섯 개. 경력 단계에 맞춰 고른다.
List<InterviewQ> pickInterview(int careerIndex, int seed) {
  final level = careerIndex >= 3 ? 3 : (careerIndex >= 1 ? 2 : 1);
  final pool = interviewBank.where((q) => q.level <= level).toList()..shuffle(Random(seed));
  // 지금 단계 질문을 먼저
  pool.sort((a, b) => (b.level == level ? 1 : 0).compareTo(a.level == level ? 1 : 0));
  return pool.take(5).toList();
}

/// 점수(0~100)에 따른 평.
String interviewVerdict(int score) {
  if (score >= 90) return '합격 느낌! 면접관이 고개를 끄덕였어요.';
  if (score >= 70) return '좋아요. 한두 개만 더 다듬으면 돼요.';
  if (score >= 50) return '아쉬워요. 개념은 아는데 근거가 부족했어요.';
  return '오늘은 연습이었어요. 개념 카드부터 다시 봐요.';
}

int interviewPay(int score) => score >= 90 ? 15 : (score >= 70 ? 9 : 3);

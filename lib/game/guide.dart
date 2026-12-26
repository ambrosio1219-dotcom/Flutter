// 새 게임 초반 알림 가이드.
// 휴대폰·모니터·몸 상태로 알림이 오고, 그걸 해결하면서 조작과 생활을 배운다.
// 한 번에 하나씩, 플레이어가 익숙해질 때까지 이어진다.

/// 가이드 한 단계 (알림 하나).
class GuideStep {
  const GuideStep(
    this.id,
    this.from,
    this.title,
    this.body,
    this.todo,
    this.keys, {
    this.target,
    this.reward = 0,
    this.done = '',
  });
  final String id;

  /// 알림을 보낸 곳 (예: 깃허브 봇, 민지 선배, 몸 상태).
  final String from;

  /// 알림 제목.
  final String title;

  /// 알림 내용 한두 문장.
  final String body;

  /// 화면에 계속 떠 있는 할 일 한 줄.
  final String todo;

  /// 이 신호 중 하나가 오면 끝난다. 'kind' 또는 'kind|what' (what은 앞부분만 맞으면 된다).
  final List<String> keys;

  /// 화살표로 가리킬 곳: 방 물건 id, 또는 'spot:동네장소id'.
  final String? target;

  /// 끝내면 받는 코인.
  final int reward;

  /// 끝냈을 때 한마디.
  final String done;

  /// 신호가 이 단계를 끝내는지.
  bool hit(String kind, String what) {
    for (final k in keys) {
      final i = k.indexOf('|');
      if (i < 0) {
        if (k == kind) return true;
      } else if (k.substring(0, i) == kind && what.startsWith(k.substring(i + 1))) {
        return true;
      }
    }
    return false;
  }
}

/// 알림 보낸 곳마다 작은 아이콘 색과 글자.
const guideSenders = {
  '몸 상태': ('♥', 0xffe58a9a),
  '깃허브 봇': ('!', 0xff2a2230),
  '민지 선배': ('민', 0xff9a7fd1),
  '외주 게시판': ('외', 0xff3e7a5a),
  '데브몰': ('몰', 0xfff2a65a),
  '동기 단톡방': ('톡', 0xfff2c879),
  '고양이': ('냥', 0xffc8a060),
  '날씨': ('비', 0xff6a8aa8),
  '집주인': ('집', 0xff8a6a4e),
  '현음 악기점': ('♪', 0xffd08a3a),
  '마을버스': ('버', 0xff3e7a5a),
  '나': ('나', 0xff5a7fb8),
};

const guideSteps = <GuideStep>[
  GuideStep(
    'walk',
    '몸 상태',
    '몸이 찌뿌둥해요',
    '이사하느라 온몸이 뻐근해요. 기지개를 켜고 방을 한 바퀴 걸어 봐요.',
    '왼쪽 아래 조이스틱을 밀어 걸어 보기 (바닥을 눌러도 걸어요)',
    ['walked'],
    done: '몸이 좀 풀렸어요.',
  ),
  GuideStep('run', '나', '조금 더 빨리!', '급할 땐 뛸 수도 있어요. 대신 집 안에서는 조심.', '오른쪽 아래 \'뛰기\'를 켜고 움직여 보기', [
    'ran',
  ], done: '뛰기는 한 번 더 누르면 꺼져요.'),
  GuideStep(
    'wash',
    '몸 상태',
    '머리가 까치집이에요',
    '자고 일어나니 머리가 부스스해요. 씻기 수치가 낮으면 사람들이 슬쩍 피해요.',
    '욕실에 가서 샤워하기',
    ['shower'],
    target: 'bath',
    reward: 2,
    done: '개운해요! 씻기 수치는 오른쪽 위에서 볼 수 있어요.',
  ),
  GuideStep(
    'eat',
    '몸 상태',
    '배에서 꼬르륵 소리가 나요',
    '어제 저녁도 대충 먹었어요. 배고프면 컨디션이 빨리 떨어져요.',
    '부엌에서 밥 해 먹기 (냉장고에 3끼 있어요)',
    ['eat', 'ramen'],
    target: 'coffee',
    reward: 2,
    done: '든든해요. 냉장고가 비면 편의점에서 장을 봐요.',
  ),
  GuideStep(
    'bug',
    '깃허브 봇',
    '버그가 발생했어요!',
    '어젯밤 올린 과제 코드에서 오류가 났대요. 책상에 앉아 고쳐 볼까요?',
    '책상에 앉아 학습 나무에서 문제 하나 풀기',
    ['solve'],
    target: 'desk',
    reward: 5,
    done: '버그를 잡았어요! 문제를 풀수록 개발 실력이 자라요.',
  ),
  GuideStep(
    'minji',
    '민지 선배',
    '민지 선배로부터 연락이 왔어요!',
    '"이사 잘 했어? 모르는 거 있으면 언제든 물어봐." 답장해 볼까요?',
    '모니터에서 \'민지 선배\' 앱을 열어 이야기하기',
    ['app|chat', 'talk|민지'],
    target: 'desk',
    reward: 3,
    done: '선배는 막힐 때 힌트를 줘요. 자주 연락해요.',
  ),
  GuideStep(
    'cat',
    '고양이',
    '야옹~',
    '고양이가 발목에 머리를 비벼요. 쓰다듬어 달라는 것 같아요.',
    '고양이 쓰다듬기',
    ['pet'],
    target: 'cat',
    reward: 1,
    done: '골골골. 고양이는 멘탈을 채워 줘요.',
  ),
  GuideStep(
    'job',
    '외주 게시판',
    '첫 외주 의뢰가 올라왔어요',
    '작은 일이라도 하면 코인을 벌 수 있어요. 처음엔 돈이 거의 없으니까요.',
    '모니터의 \'외주 게시판\'에서 의뢰 하나 끝내기',
    ['job'],
    target: 'desk',
    reward: 5,
    done: '첫 수입! 외주는 매일 새로 올라와요.',
  ),
  GuideStep(
    'shop',
    '데브몰',
    '이사 축하 쿠폰이 도착했어요',
    '데브몰에서 필요한 걸 살 수 있어요. 장보기, 가구, 기타까지.',
    '모니터의 \'데브몰\'에서 물건 하나 사기',
    ['buy'],
    target: 'desk',
    reward: 3,
    done: '산 가구는 방에 놓여요. 방이 조금씩 나아질 거예요.',
  ),
  GuideStep(
    'decor',
    '집주인',
    '가구는 마음대로 옮겨도 돼요',
    '"벽에 못만 안 박으면 돼요~" 집주인 문자예요.',
    '책장에서 노트를 펴고 \'꾸미기\' 탭의 \'배치 바꾸기\'로 가구 옮기기',
    ['decor'],
    target: 'shelf',
    reward: 1,
    done: '내 방은 내 마음대로. 언제든 다시 옮길 수 있어요.',
  ),
  GuideStep(
    'out',
    '동기 단톡방',
    '학교 실습실에서 모이자!',
    '"오늘 실습실 열려 있대. 다들 와~" 동기들이 기다려요.',
    '현관으로 나가 동네로 가기',
    ['go|동네'],
    target: 'door',
    done: '비 오는 동네. 우산은 늘 챙겨요.',
  ),
  GuideStep(
    'school',
    '동기 단톡방',
    '실습실은 길 건너 오른쪽 위',
    '건물 문 앞에 가면 들어가기 버튼이 떠요. 학교는 9시부터 18시까지 열어요.',
    '학교에 들어가 동기 만나기',
    ['place|meet'],
    target: 'spot:school',
    reward: 3,
    done: '동기를 만났어요! 모니터 친구 앱에서도 이야기할 수 있어요.',
  ),
  GuideStep(
    'store',
    '나',
    '냉장고가 곧 비어요',
    '편의점에서 장을 보면 냉장고에 음식이 채워져요.',
    '편의점에 들어가 장보기',
    ['place|groceries'],
    target: 'spot:store',
    reward: 2,
    done: '냉장고가 든든해졌어요.',
  ),
  GuideStep(
    'home',
    '날씨',
    '빗줄기가 굵어져요',
    '오늘은 이만 들어갈까요? 집 문 앞에 서면 들어갈 수 있어요.',
    '집으로 돌아가기',
    ['home'],
    target: 'spot:home',
    done: '다녀왔습니다.',
  ),
  GuideStep(
    'sleep',
    '몸 상태',
    '눈꺼풀이 무거워요',
    '잠을 안 자도 하루는 흘러가지만, 피로가 쌓이면 실수가 늘어요. 밤에는 침대로.',
    '침대에서 잠자기 (밤 9시가 지나거나 피곤하면 잘 수 있어요)',
    ['slept'],
    target: 'bed',
    reward: 3,
    done: '푹 잤어요. 새 하루가 시작돼요.',
  ),
  GuideStep(
    'music',
    '현음 악기점',
    '기타 한 번 쳐 보고 가세요',
    '동네 악기점 사장님 문자예요. 기타를 사면 집에서 연주할 수 있어요.',
    '악기점에서 진열된 기타 쳐 보기 (11시~21시)',
    ['place|try', 'place|f_guitar', 'place|g_'],
    target: 'spot:music',
    reward: 2,
    done: '언젠가 내 기타를 갖고 싶어요. 65코인부터예요.',
  ),
  GuideStep(
    'bus',
    '마을버스',
    '새 노선이 열렸어요',
    '정류장에서 대학가·번화가·IT 단지로 갈 수 있어요. 코인을 모으면 대학가부터 열려요.',
    '버스 정류장에 가서 노선도 보기',
    ['place|bus', 'busstop'],
    target: 'spot:bus',
    reward: 2,
    done: '이제 혼자서도 괜찮아요. 천천히, 나만의 개발자가 되어 봐요.',
  ),
];

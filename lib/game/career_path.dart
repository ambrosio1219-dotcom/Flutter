import '../learn/content.dart';
import '../model/progress.dart';

/// 진로. 인턴이 되면 고를 수 있고, 외주 의뢰·학습 추천·내 앱 아이디어·엔딩이 달라진다.
enum DevPath { none, backend, game, ai, startup }

class PathInfo {
  const PathInfo(this.path, this.title, this.blurb, this.stat, this.trunks, this.clients, this.mentorLine);
  final DevPath path;
  final String title;
  final String blurb;

  /// 이 진로에서 더 빨리 자라는 능력치.
  final Stat stat;

  /// 추천 학습 줄기 (외주 의뢰도 이 줄기가 많이 나온다).
  final List<Trunk> trunks;

  /// 이 진로에서 오는 외주 의뢰처와 의뢰 제목.
  final List<(String, List<String>)> clients;

  /// 민지 선배가 진로 이야기를 할 때 하는 말.
  final String mentorLine;
}

const pathInfos = <DevPath, PathInfo>{
  DevPath.backend: PathInfo(
    DevPath.backend,
    '백엔드 개발자',
    '서버와 데이터베이스. 눈에 안 보이지만 모든 앱을 받치는 일.',
    Stat.back,
    [Trunk.sql, Trunk.git],
    [
      ('핀테크 스타트업', ['결제 내역 쿼리가 이상해요', '정산 합계가 안 맞아요']),
      ('쇼핑몰 팀', ['주문 목록을 날짜순으로', '재고 계산이 틀려요']),
      ('배달 앱 회사', ['배달 기록 정리 부탁해요', '브랜치가 꼬였어요']),
    ],
    '백엔드는 꾸준함이 무기야. 쿼리 하나도 대충 넘기지 마.',
  ),
  DevPath.game: PathInfo(
    DevPath.game,
    '게임 개발자',
    '사람을 웃게 만드는 코드. 버그 하나가 재미를 망치기도 해요.',
    Stat.front,
    [Trunk.bug, Trunk.test],
    [
      ('인디 게임 팀', ['점수판이 깨졌어요', '저장 기능이 이상해요']),
      ('게임 잼 동료', ['48시간 안에 버그 하나만', '아이템 목록 정리']),
      ('모바일 게임사', ['랭킹 계산이 틀려요', '이벤트 보상 버그']),
    ],
    '게임은 결국 손맛이야. 직접 해 보고, 또 해 보고.',
  ),
  DevPath.ai: PathInfo(
    DevPath.ai,
    'AI·데이터 개발자',
    '데이터를 모으고 다듬어서 답을 찾는 일. 숫자에 강해야 해요.',
    Stat.algo,
    [Trunk.test, Trunk.bug],
    [
      ('데이터 연구실', ['실험 평균이 이상해요', '데이터를 정리해 주세요']),
      ('AI 스타트업', ['학습 데이터 중복 찾기', '결과 표가 깨졌어요']),
      ('대학원 선배', ['논문 그래프용 계산', '빠른 정렬이 필요해요']),
    ],
    '데이터는 거짓말 안 해. 대신 우리가 잘못 읽을 뿐이지.',
  ),
  DevPath.startup: PathInfo(
    DevPath.startup,
    '창업가',
    '내 서비스를 직접 만들어 세상에 내놓는 길. 사람과 함께 일해야 해요.',
    Stat.team,
    [Trunk.git, Trunk.interview],
    [
      ('동네 가게 사장님', ['예약 명단 정리', '쿠폰 계산이 틀려요']),
      ('투자 동아리', ['발표용 숫자 확인', '공동 작업 브랜치 정리']),
      ('창업 경진대회 팀', ['데모 전에 버그 하나', '회원 수 집계']),
    ],
    '창업은 혼자 하는 게 아니야. 사람을 남기는 게 제일 커.',
  ),
};

DevPath pathOf(Progress p) => DevPath.values.firstWhere((d) => d.name == p.path, orElse: () => DevPath.none);
PathInfo? pathInfo(Progress p) => pathInfos[pathOf(p)];

/// 진로는 인턴이 되면(능력치 합 12) 고를 수 있다.
bool canPickPath(Progress p) => careers.indexOf(p.career) >= 1;

/// 진로를 바꾸는 값. 처음 고를 때는 공짜.
int pathChangeCost(Progress p) => p.path.isEmpty ? 0 : 60;

/// 진로를 고른다. 돈이 모자라면 false.
bool pickPath(Progress p, DevPath d) {
  if (!canPickPath(p) || d == DevPath.none || p.path == d.name) return false;
  final cost = pathChangeCost(p);
  if (p.money < cost) return false;
  p.money -= cost;
  p.path = d.name;
  p.log('path', pathInfos[d]!.title);
  return true;
}

/// 문제를 풀 때 진로 줄기면 진로 능력치가 1 더 오른다.
bool pathTrunk(Progress p, Trunk t) => pathInfo(p)?.trunks.contains(t) ?? false;

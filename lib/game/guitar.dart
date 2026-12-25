import 'dart:math';

/// 기타 줄 (6번 줄 E2 부터 1번 줄 E4 까지, 표준 조율). 화면에서는 위가 1번 줄(가는 줄).
const openStrings = [40, 45, 50, 55, 59, 64];
const stringNames = ['E', 'A', 'D', 'G', 'B', 'e'];

/// 코드 하나: 줄마다 짚는 프렛 (-1 이면 치지 않는 줄). 순서는 6번 줄 → 1번 줄.
class Chord {
  const Chord(this.name, this.frets, this.level);
  final String name;
  final List<int> frets;

  /// 몇 단계부터 쓸 수 있는지 (연습할수록 열린다).
  final int level;

  List<int> get notes => [
    for (var i = 0; i < 6; i++)
      if (frets[i] >= 0) openStrings[i] + frets[i],
  ];
}

const chords = <Chord>[
  Chord('C', [-1, 3, 2, 0, 1, 0], 0),
  Chord('G', [3, 2, 0, 0, 0, 3], 0),
  Chord('Am', [-1, 0, 2, 2, 1, 0], 0),
  Chord('Em', [0, 2, 2, 0, 0, 0], 0),
  Chord('D', [-1, -1, 0, 2, 3, 2], 1),
  Chord('E', [0, 2, 2, 1, 0, 0], 1),
  Chord('A', [-1, 0, 2, 2, 2, 0], 2),
  Chord('Dm', [-1, -1, 0, 2, 3, 1], 2),
  Chord('F', [1, 3, 3, 2, 1, 1], 4),
  Chord('Bm', [-1, 2, 4, 4, 3, 2], 5),
];

Chord chordByName(String n) => chords.firstWhere((c) => c.name == n);

/// 연습곡: 직접 만든 코드 진행 (실제 곡이 아니라 저작권 걱정 없음).
class PracticeSong {
  const PracticeSong(this.id, this.title, this.bpm, this.bars, this.level, this.mood);
  final String id;
  final String title;
  final int bpm;

  /// 마디마다 코드 (한 마디 = 4박, 박마다 한 번 내려 친다).
  final List<String> bars;
  final int level;
  final String mood;

  double get beatSec => 60 / bpm;
  int get beats => bars.length * 4;

  /// [beat] 번째 박의 코드.
  String chordAt(int beat) => bars[(beat ~/ 4).clamp(0, bars.length - 1)];
}

const practiceSongs = <PracticeSong>[
  PracticeSong('rain_loop', '빗소리 루프', 72, ['C', 'G', 'Am', 'Em', 'C', 'G', 'Am', 'Em'], 0, '창밖 빗소리에 맞춰 천천히'),
  PracticeSong('first_commit', '첫 커밋', 84, ['G', 'Em', 'C', 'G', 'G', 'Em', 'C', 'C'], 0, '처음 코드를 올린 날의 설렘'),
  PracticeSong('night_build', '새벽 빌드', 80, ['Am', 'D', 'G', 'Em', 'Am', 'D', 'E', 'E'], 1, '빌드가 돌아가는 새벽'),
  PracticeSong('payday', '첫 월급', 96, ['A', 'E', 'D', 'A', 'Dm', 'A', 'E', 'A'], 2, '통장에 찍힌 숫자'),
  PracticeSong('release', '출시 전날', 88, ['F', 'C', 'G', 'Am', 'F', 'C', 'G', 'G'], 4, '두근거리는 마지막 밤'),
];

/// 리프: 한 음씩 짚어 튕기는 짧은 줄 (줄 번호 0=6번 줄, 프렛).
class Riff {
  const Riff(this.id, this.title, this.notes, this.level);
  final String id;
  final String title;
  final List<(int, int)> notes;
  final int level;
}

const riffs = <Riff>[
  Riff('steps', '빗방울 계단', [(5, 0), (5, 1), (5, 3), (4, 0), (4, 1), (4, 3), (3, 0), (3, 2)], 0),
  Riff('hello', '헬로 월드', [(2, 2), (3, 0), (3, 2), (4, 0), (3, 2), (3, 0), (2, 2)], 0),
  Riff('loop', '무한 루프', [(1, 0), (1, 3), (2, 0), (2, 2), (1, 3), (1, 0), (0, 3), (0, 0)], 1),
  Riff('deploy', '배포 성공', [(4, 0), (4, 3), (5, 0), (5, 3), (5, 5), (5, 3), (5, 0), (4, 3)], 2),
];

/// 기타 실력. 연습한 만큼 경험치가 쌓이고, 단계가 오르면 코드·곡·테크닉이 열린다.
int guitarLevel(int xp) => min(9, sqrt(xp / 6).floor());
int guitarLevelOf(int xp) => guitarLevel(xp);
int xpForLevel(int lv) => lv * lv * 6;

/// 박자 판정 (처음엔 느슨하게: 단계가 오를수록 조금씩 엄격해진다).
double beatWindow(int level) => .32 - min(level, 6) * .02;

/// 한 박을 쳤을 때 점수: 코드가 맞고 박에 가까우면 2, 코드만 맞으면 1, 아니면 0.
int judgeStrum({required String want, required String? held, required double offsetSec, required int level}) {
  if (held != want) return 0;
  return offsetSec.abs() <= beatWindow(level) ? 2 : 1;
}

// ───── 기타 브랜드 (모두 가상의 이름) ─────

/// 살 수 있는 기타. 소리 결([tone]), 연습 효과, 밴딩 폭이 다르다.
class GuitarModel {
  const GuitarModel(
    this.id,
    this.brand,
    this.name,
    this.price,
    this.body,
    this.tone,
    this.blurb,
    this.effect, {
    this.xpMul = 1,
    this.bendRange = 2,
    this.songBonus = 0,
    this.electric = false,
  });
  final String id;
  final String brand;
  final String name;
  final int price;
  final int body; // 몸통 색 (ARGB)
  final double tone; // 0 어둡고 따뜻함 ~ 1 밝고 쨍함
  final String blurb;
  final String effect;
  final double xpMul;
  final int bendRange;
  final int songBonus; // 연습곡 점수 덤 (%)
  final bool electric;

  String get fullName => '$brand $name';
}

const guitarModels = <GuitarModel>[
  GuitarModel('f_guitar', '빗소리 공방', '입문용 통기타', 65, 0xffd08a3a, .5, '첫 기타로 딱 좋은 소박한 소리.', '기타 치기'),
  GuitarModel('g_dalmuri', '달무리 기타', '여행용 미니', 90, 0xffb8c8d8, .7, '작고 가벼워서 어디든 들고 다녀요.', '공원에서 치면 멘탈 +4', xpMul: 1.1),
  GuitarModel(
    'g_saebyeok',
    '새벽현악',
    'D-30 드레드넛',
    150,
    0xff8a5a3a,
    .35,
    '깊고 묵직한 울림. 코드가 꽉 차요.',
    '연습 효과 +25%',
    xpMul: 1.25,
  ),
  GuitarModel(
    'g_noeul',
    '노을 일렉트릭',
    'NS-1 일렉',
    220,
    0xffe07a6a,
    .9,
    '밴딩이 쭉쭉 늘어나는 가는 줄.',
    '밴딩 3반음, 연습 효과 +20%',
    xpMul: 1.2,
    bendRange: 3,
    electric: true,
  ),
  GuitarModel(
    'g_gureum',
    '구름결',
    '할로우바디 커스텀',
    320,
    0xff3a4a6e,
    .6,
    '따뜻하고 부드러운, 한 번 쳐 보면 잊기 힘든 소리.',
    '연습곡 점수 +10%, 연습 효과 +40%',
    xpMul: 1.4,
    songBonus: 10,
    electric: true,
  ),
];

GuitarModel guitarModel(String id) => guitarModels.firstWhere((g) => g.id == id, orElse: () => guitarModels.first);

/// 기타 테크닉. 처음 써 보면 기억해 두고 경험치를 준다.
const techniqueNames = <String, String>{
  'bend': '밴딩',
  'vibrato': '비브라토',
  'slide': '슬라이드',
  'hammer': '해머링',
  'pull': '풀링오프',
  'trill': '트릴',
  'tap': '태핑',
  'harmonic': '하모닉스',
  'palm': '팜뮤트',
  'mute': '뮤트 스트로크',
};

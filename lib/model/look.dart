/// 캐릭터 겉모습과 특성. 새 게임에서 고르고 저장 파일에 들어간다.
class Look {
  Look({
    this.gender = 'm',
    this.skin = 0,
    this.hair = 'short',
    this.hairColor = 0,
    this.face = 'round',
    this.top = 'hoodie',
    this.topColor = 0,
    this.bottom = 'pants',
    this.bottomColor = 0,
    this.shoes = 'sneakers',
    this.shoeColor = 0,
    this.trait = '',
  });

  /// 'm' 남자, 'f' 여자.
  String gender;
  int skin;
  String hair;
  int hairColor;
  String face;
  String top;
  int topColor;
  String bottom;
  int bottomColor;
  String shoes;
  int shoeColor;

  /// 특성 id (traits 의 id). 비어 있으면 특성 없음 (옛 저장 파일).
  String trait;

  /// 옛 저장 파일과 같은 기본 모습.
  static Look get standard => Look();

  /// 성별을 고를 때 바뀌는 기본 차림.
  static Look forGender(String g) => g == 'f'
      ? Look(gender: 'f', hair: 'bob', hairColor: 2, face: 'lash', top: 'cardigan', topColor: 8, bottom: 'skirt')
      : Look();

  Look copy() => Look.fromJson(toJson());

  Map<String, dynamic> toJson() => {
    'g': gender,
    'skin': skin,
    'hair': hair,
    'hairC': hairColor,
    'face': face,
    'top': top,
    'topC': topColor,
    'bottom': bottom,
    'bottomC': bottomColor,
    'shoes': shoes,
    'shoeC': shoeColor,
    'trait': trait,
  };

  static Look fromJson(Object? j) {
    if (j is! Map) return Look();
    String s(String k, List<String> ok, String d) => ok.contains(j[k]) ? j[k] as String : d;
    int n(String k, int len) => ((j[k] as num?)?.toInt() ?? 0).clamp(0, len - 1);
    return Look(
      gender: s('g', const ['m', 'f'], 'm'),
      skin: n('skin', skinTones.length),
      hair: s('hair', hairStyles.keys.toList(), 'short'),
      hairColor: n('hairC', hairColors.length),
      face: s('face', faceStyles.keys.toList(), 'round'),
      top: s('top', topStyles.keys.toList(), 'hoodie'),
      topColor: n('topC', clothColors.length),
      bottom: s('bottom', bottomStyles.keys.toList(), 'pants'),
      bottomColor: n('bottomC', bottomColors.length),
      shoes: s('shoes', shoeStyles.keys.toList(), 'sneakers'),
      shoeColor: n('shoeC', shoeColors.length),
      trait: s('trait', traits.map((t) => t.id).toList(), ''),
    );
  }

  @override
  bool operator ==(Object other) => other is Look && other.toJson().toString() == toJson().toString();

  @override
  int get hashCode => toJson().toString().hashCode;
}

// ───── 고를 수 있는 것들 ─────

const hairStyles = {
  'short': '단정한 짧은 머리',
  'spiky': '삐죽 머리',
  'bowl': '덮은 앞머리',
  'bob': '단발',
  'long': '긴 생머리',
  'pony': '포니테일',
  'buzz': '짧게 민 머리',
};

const faceStyles = {'round': '동그란 눈', 'lash': '긴 속눈썹', 'sharp': '날카로운 눈', 'smile': '웃는 눈', 'glasses': '안경'};

const topStyles = {'hoodie': '후드티', 'tshirt': '반팔 티', 'shirt': '셔츠', 'cardigan': '카디건'};

const bottomStyles = {'pants': '긴바지', 'shorts': '반바지', 'skirt': '치마'};

const shoeStyles = {'sneakers': '운동화', 'boots': '부츠', 'sandals': '샌들'};

/// 피부색: 밝음, 기본, 그늘.
const skinTones = <(String, List<int>)>[
  ('밝은 피부', [0xfff8e0c8, 0xfff3cfb1, 0xffdfab8b]),
  ('하얀 피부', [0xfffff0e4, 0xfffae0cc, 0xffe8c4a8]),
  ('보통 피부', [0xfff0c8a0, 0xffe0b088, 0xffc48e68]),
  ('구릿빛 피부', [0xffd8a070, 0xffc08458, 0xff9c6640]),
  ('짙은 피부', [0xffa87050, 0xff8a5a3c, 0xff6a4028]),
];

const hairColors = <(String, int)>[
  ('보랏빛 흑발', 0xff3b2f45),
  ('흑발', 0xff1f1d22),
  ('갈색', 0xff6b4a36),
  ('금발', 0xffd9b25e),
  ('적갈색', 0xffb5533c),
  ('은회색', 0xff9aa0ad),
  ('남색', 0xff4f6d9f),
  ('분홍', 0xffe08aa8),
];

const clothColors = <(String, int)>[
  ('하늘', 0xff7ea6d8),
  ('초록', 0xff6fae7d),
  ('빨강', 0xffd9725f),
  ('노랑', 0xffe8c96a),
  ('회색', 0xff8f939e),
  ('검정', 0xff3a3b45),
  ('흰색', 0xfff0ebe2),
  ('보라', 0xff9a7cc4),
  ('분홍', 0xffe8a0b4),
];

const bottomColors = <(String, int)>[
  ('남색', 0xff454866),
  ('검정', 0xff2f3038),
  ('청바지', 0xff6d8fb8),
  ('베이지', 0xffb8a382),
  ('회색', 0xff8f939e),
  ('갈색', 0xff7a5136),
  ('빨강', 0xffc45d5d),
];

const shoeColors = <(String, int)>[
  ('흰색', 0xfff0ebe2),
  ('검정', 0xff2f3038),
  ('갈색', 0xff7a5136),
  ('빨강', 0xffd9725f),
  ('파랑', 0xff7ea6d8),
];

// ───── 특성 ─────

class Trait {
  const Trait(this.id, this.name, this.good, this.bad);
  final String id;
  final String name;
  final String good;
  final String bad;
}

const traits = <Trait>[
  Trait('morning', '아침형 인간', '낮 12시 전에 푼 문제는 능력치 +1, 아침 컨디션 +8', '밤새면 멘탈이 더 많이 깎여요'),
  Trait('owl', '올빼미', '밤 9시 이후에 푼 문제는 능력치 +1', '밤새도 멘탈이 덜 깎여요 (대신 아침 보너스 없음)'),
  Trait('focus', '몰입형', '공부할 때 컨디션이 절반만 줄어요', '쉬는 활동으로 얻는 컨디션은 그대로'),
  Trait('social', '사교적', '사람들과 1.5배 빨리 친해져요', '혼자 하는 일엔 보너스 없음'),
  Trait('steel', '강철 멘탈', '잃는 멘탈이 절반이에요', '멘탈 회복 속도는 그대로'),
  Trait('handy', '야무진 손', '외주 보상이 15% 더 많아요', '공부 보상은 그대로'),
];

Trait? traitById(String id) {
  for (final t in traits) {
    if (t.id == id) return t;
  }
  return null;
}

// ───── 색 계산 ─────

int _mix(int c, int to, double t) {
  int ch(int s) => ((c >> s) & 0xff);
  int m(int s) => (ch(s) + (((to >> s) & 0xff) - ch(s)) * t).round().clamp(0, 255);
  return 0xff000000 | (m(16) << 16) | (m(8) << 8) | m(0);
}

/// 기본색 하나로 밝음·기본·어두움 (3단계) 또는 4단계, 2단계 색을 만든다.
List<int> ramp(int base, int n) {
  const w = 0xffffffff, b = 0xff000000;
  if (n == 3) return [_mix(base, w, .22), base, _mix(base, b, .28)];
  if (n == 4) return [_mix(base, w, .25), base, _mix(base, b, .2), _mix(base, b, .4)];
  return [base, _mix(base, b, .25)];
}

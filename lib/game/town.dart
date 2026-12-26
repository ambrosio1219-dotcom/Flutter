import 'dart:collection';
import 'dart:math';
import 'dart:ui';

import 'iso.dart' show slideMove, facingOf;

import 'layout.dart' show Facing;

/// 집 밖 동네. 방과 같은 크기의 비스듬한 칸이지만 훨씬 넓고, 사람을 따라 화면이 움직인다.
/// 지금 걷고 있는 지도는 [district] 이다 (동네 구역이나 건물 안).
class Town {
  static int get cols => district.cols;
  static int get rows => district.rows;
  static const double hw = 22, hh = 11;
  static const double ox = 330, oy = 140;

  static Offset p(double gx, double gy, [double z = 0]) => Offset(ox + (gx - gy) * hw, oy + (gx + gy) * hh - z);
  static Offset center(int gx, int gy) => p(gx + .5, gy + .5);
  static (int, int) tileAt(Offset s) {
    final a = (s.dx - ox) / hw, b = (s.dy - oy) / hh;
    return (((a + b) / 2).floor(), ((b - a) / 2).floor());
  }

  static bool inside(int gx, int gy) => gx >= 0 && gy >= 0 && gx < cols && gy < rows;

  /// 지도 전체가 그림에서 차지하는 영역.
  static Rect get bounds => Rect.fromLTRB(
    p(0, rows.toDouble()).dx - (district.indoor ? 30 : 0),
    oy - (district.indoor ? 110 : 170),
    p(cols.toDouble(), 0).dx + (district.indoor ? 30 : 0),
    p(cols.toDouble(), rows.toDouble()).dy + 16,
  );

  /// 바닥 종류: 차도, 인도, 풀밭, 실내 바닥.
  static String ground(int gx, int gy) => district.groundOf(gx, gy);
}

/// 동네 건물, 또는 건물 안의 가구. 앞면이 front 쪽('y' 면 왼쪽 아래, 'x' 면 오른쪽 아래)이고 문 앞 칸이 [door].
class Building {
  const Building(
    this.id,
    this.name,
    this.gx,
    this.gy,
    this.w,
    this.d,
    this.h,
    this.front,
    this.wall,
    this.roof, {
    this.place,
    this.kind = 'building',
  });
  final String id;
  final String name;
  final int gx, gy, w, d;
  final double h;
  final String front;
  final Color wall, roof;

  /// 들어가면 열리는 장소 (people.dart 의 Place id). 집은 null.
  final String? place;

  /// building(동네 건물) 또는 건물 안 가구: shelf, counter, table, board, person, rack, desk.
  final String kind;

  (int, int) get door => front == 'y' ? (gx + w ~/ 2, gy + d) : (gx + w, gy + d ~/ 2);

  bool covers(int x, int y) => x >= gx && y >= gy && x < gx + w && y < gy + d;

  double get depth => gx + w / 2 + gy + d / 2;
}

/// 걸어 다니는 지도 한 장: 동네 구역 하나, 또는 건물 하나의 안.
class District {
  const District(
    this.id,
    this.name,
    this.cols,
    this.rows,
    this.buildings,
    this.groundOf, {
    this.trees = const [],
    this.lamps = const [],
    this.bench,
    this.benchStand,
    this.spots = const [],
    this.bus,
    this.start = (2, 5),
    this.lanes = const [],
    this.indoor = false,
    this.place,
    this.exit,
    this.floor = const Color(0xff8a6a4e),
    this.wallColor = const Color(0xff6a5a72),
  });
  final String id;
  final String name;
  final int cols, rows;
  final List<Building> buildings;
  final String Function(int gx, int gy) groundOf;
  final List<(int, int)> trees;
  final List<(int, int)> lamps;
  final (int, int)? bench;
  final (int, int)? benchStand;

  /// 건물이 아닌 밖의 자리 (버스킹 거리 등): (장소 id, 이름, 자리, 서는 칸).
  final List<(String, String, (int, int), (int, int))> spots;

  /// 버스 정류장 칸.
  final (int, int)? bus;
  final (int, int) start;

  /// 지나가는 사람이 오가는 길 (시작 칸, 끝 칸).
  final List<((int, int), (int, int))> lanes;

  /// 건물 안인지, 어느 장소의 안인지, 나가는 문 칸.
  final bool indoor;
  final String? place;
  final (int, int)? exit;
  final Color floor, wallColor;
}

String _homeGround(int gx, int gy) {
  final roadX = gx == 9 || gx == 10, roadY = gy == 9 || gy == 10;
  if (roadX || roadY) return 'road';
  if (gx >= 16 && gy >= 13) return 'grass'; // 공원
  return 'walk';
}

String _campusGround(int gx, int gy) {
  if (gx == 5 || gx == 6 || gy == 6) return 'road';
  if (gx >= 8 && gy >= 8) return 'grass'; // 캠퍼스 잔디
  return 'walk';
}

String _downtownGround(int gx, int gy) {
  if (gy == 5 || gy == 6 || gx == 7) return 'road';
  if (gy >= 9 && gx >= 3 && gx <= 11) return 'plaza'; // 광장
  return 'walk';
}

String _itGround(int gx, int gy) {
  if (gx == 6 || gy == 6 || gy == 7) return 'road';
  if (gy >= 9 && gx <= 4) return 'grass';
  return 'walk';
}

/// 동네 구역들. 버스 정류장에서 오간다.
const homeDistrict = District(
  'home',
  '우리 동네',
  22,
  20,
  [
    Building('home', '우리 집', 2, 2, 3, 3, 92, 'y', Color(0xff9a8a7a), Color(0xff5a4a46)),
    Building('school', '학교 실습실', 13, 1, 4, 4, 104, 'y', Color(0xffc9b89a), Color(0xff7a5a4a), place: 'school'),
    Building('cafe', '빗소리 카페', 2, 13, 3, 2, 66, 'x', Color(0xff7a9a8a), Color(0xff4a5a52), place: 'cafe'),
    Building('store', '편의점', 2, 17, 2, 2, 54, 'x', Color(0xffe4e0d8), Color(0xff4a7aa8), place: 'store'),
    Building('music', '현음 악기점', 19, 2, 2, 2, 60, 'y', Color(0xff6a5a7a), Color(0xff3a2e4a), place: 'music'),
    Building('office', '선배네 회사', 12, 13, 3, 3, 120, 'x', Color(0xff8a96aa), Color(0xff3a4256), place: 'office'),
  ],
  _homeGround,
  trees: [
    (17, 13),
    (20, 14),
    (21, 18),
    (17, 19),
    (20, 19),
    (0, 6),
    (6, 0),
    (21, 6),
    (6, 19),
    (16, 17),
    (1, 11),
    (13, 7),
  ],
  lamps: [(8, 8), (11, 8), (8, 11), (11, 11), (8, 1), (1, 8), (11, 19), (21, 8), (8, 16), (16, 11)],
  bench: (19, 16),
  benchStand: (18, 16),
  bus: (6, 7),
  start: (3, 6),
  lanes: [((9, 0), (9, 19)), ((0, 10), (21, 10)), ((11, 2), (11, 18)), ((1, 8), (20, 8)), ((3, 11), (18, 11))],
);

const campusDistrict = District(
  'campus',
  '대학가',
  12,
  12,
  [
    Building('library', '시립 도서관', 1, 1, 3, 3, 88, 'y', Color(0xffb8a888), Color(0xff6a4a3a), place: 'library'),
    Building('usedmusic', '오래된 음 중고 악기', 8, 1, 3, 2, 58, 'y', Color(0xff8a6a5a), Color(0xff4a3430), place: 'usedmusic'),
    Building('parttime', '책방 모퉁이', 1, 8, 3, 2, 62, 'x', Color(0xffa8b8c8), Color(0xff4a5a7a), place: 'parttime'),
  ],
  _campusGround,
  trees: [(9, 9), (10, 10), (11, 8), (8, 11), (0, 5), (11, 4)],
  lamps: [(4, 5), (7, 5), (4, 8), (7, 8), (4, 0)],
  bus: (4, 4),
  start: (4, 5),
  lanes: [((5, 0), (5, 11)), ((0, 6), (11, 6)), ((7, 1), (7, 11))],
);

const downtownDistrict = District(
  'downtown',
  '번화가',
  14,
  12,
  [
    Building('hospital', '새벽 병원', 1, 1, 3, 3, 100, 'y', Color(0xffe4e8ec), Color(0xff6a8aa8), place: 'hospital'),
    Building('venue', '작은 공연장 파동', 9, 1, 3, 3, 78, 'y', Color(0xff4a3a5a), Color(0xff2a2236), place: 'venue'),
    Building('mall', '비둘기 상가', 1, 9, 2, 3, 70, 'x', Color(0xffc8a878), Color(0xff6a5038), place: 'store'),
  ],
  _downtownGround,
  trees: [(13, 9), (13, 11), (0, 7)],
  lamps: [(4, 4), (8, 4), (12, 4), (4, 7), (8, 7), (12, 8)],
  spots: [('busking', '버스킹 거리', (7, 10), (7, 9))],
  bus: (6, 4),
  start: (6, 7),
  lanes: [((0, 5), (13, 5)), ((7, 0), (7, 11)), ((3, 10), (11, 10)), ((0, 8), (13, 8))],
);

const itDistrict = District(
  'itpark',
  'IT 단지',
  12,
  12,
  [
    Building('company', '구름소프트', 1, 1, 3, 3, 136, 'y', Color(0xff7a8aa8), Color(0xff2e3648), place: 'company'),
    Building('meetup', '개발자 라운지', 8, 1, 3, 3, 92, 'y', Color(0xff5a7a7a), Color(0xff2a3a3a), place: 'meetup'),
    Building('startup', '스타트업 공유 오피스', 8, 9, 3, 2, 76, 'y', Color(0xffd8c8a8), Color(0xff6a5a44), place: 'company'),
  ],
  _itGround,
  trees: [(1, 10), (2, 11), (0, 9), (3, 10)],
  lamps: [(5, 5), (7, 5), (5, 8), (7, 8)],
  bus: (5, 4),
  start: (5, 5),
  lanes: [((6, 0), (6, 11)), ((0, 7), (11, 7)), ((0, 6), (11, 6))],
);

const districts = [homeDistrict, campusDistrict, downtownDistrict, itDistrict];

District districtById(String id) => districts.firstWhere((d) => d.id == id, orElse: () => homeDistrict);

/// 지금 걷는 지도.
District district = homeDistrict;

List<Building> get buildings => district.buildings;
List<(int, int)> get trees => district.trees;
List<(int, int)> get lamps => district.lamps;

/// 길을 막는 칸.
bool townBlocked(int x, int y) {
  if (!Town.inside(x, y)) return true;
  for (final b in buildings) {
    if (b.covers(x, y)) return true;
  }
  if ((x, y) == district.bench) return true;
  for (final t in trees) {
    if (t == (x, y)) return true;
  }
  return false;
}

/// 동네에서 누를 수 있는 곳 (건물 문, 벤치).
class TownSpot {
  const TownSpot(this.id, this.label, this.shape, this.stand, this.depth);
  final String id;
  final String label;
  final Path shape;
  final Offset stand;
  final double depth;
}

List<TownSpot> townSpots() {
  final out = <TownSpot>[];
  for (final b in buildings) {
    final pts = [
      Town.p(b.gx.toDouble(), (b.gy + b.d).toDouble()),
      Town.p((b.gx + b.w).toDouble(), (b.gy + b.d).toDouble()),
      Town.p((b.gx + b.w).toDouble(), b.gy.toDouble()),
      Town.p((b.gx + b.w).toDouble(), b.gy.toDouble(), b.h),
      Town.p(b.gx.toDouble(), b.gy.toDouble(), b.h),
      Town.p(b.gx.toDouble(), (b.gy + b.d).toDouble(), b.h),
    ];
    final path = Path()..moveTo(pts[0].dx, pts[0].dy);
    for (final q in pts.skip(1)) {
      path.lineTo(q.dx, q.dy);
    }
    path.close();
    final (dx, dy) = b.door;
    out.add(TownSpot(b.id, b.name, path, Town.center(dx, dy), b.depth));
  }
  final bench = district.bench;
  if (bench != null) {
    final (bx, by) = bench;
    final c = Town.center(bx, by);
    final st = district.benchStand ?? bench;
    out.add(
      TownSpot(
        'park',
        '공원 벤치',
        Path()..addRect(Rect.fromCenter(center: c + const Offset(0, -8), width: 40, height: 30)),
        Town.center(st.$1, st.$2),
        bx + by + 1.0,
      ),
    );
  }
  final bus = district.bus;
  if (bus != null) {
    final c = Town.center(bus.$1, bus.$2);
    out.add(
      TownSpot(
        'bus',
        '버스 정류장',
        Path()..addRect(Rect.fromCenter(center: c + const Offset(0, -14), width: 26, height: 34)),
        c,
        bus.$1 + bus.$2 + 1.0,
      ),
    );
  }
  for (final (id, name, at, stand) in district.spots) {
    final c = Town.center(at.$1, at.$2);
    out.add(
      TownSpot(
        id,
        name,
        Path()..addRect(Rect.fromCenter(center: c + const Offset(0, -6), width: 40, height: 26)),
        Town.center(stand.$1, stand.$2),
        at.$1 + at.$2 + 1.0,
      ),
    );
  }
  final exit = district.exit;
  if (exit != null) {
    final c = Town.center(exit.$1, exit.$2);
    out.add(
      TownSpot(
        'exit',
        '나가는 문',
        Path()..addRect(Rect.fromCenter(center: c + const Offset(-14, -20), width: 26, height: 44)),
        c,
        -1,
      ),
    );
  }
  return out;
}

TownSpot? townSpotAt(Offset at) {
  TownSpot? best;
  for (final s in townSpots()) {
    if (s.shape.contains(at) && (best == null || s.depth > best.depth)) best = s;
  }
  return best;
}

/// 우산 쓰고 길을 오가는 동네 사람.
class Passerby {
  Passerby(this.a, this.b, this.speed, this.color, this.t);
  final Offset a, b;
  final double speed;
  final Color color;
  double t;

  Offset get pos {
    final k = (sin(t * speed) + 1) / 2;
    return Offset.lerp(a, b, k)!;
  }

  bool get goingRight => cos(t * speed) * (b.dx - a.dx) > 0;
}

/// 동네에서 걷는 사람과 시점.
class TownWalk {
  TownWalk({(int, int)? start}) : player = Town.center((start ?? district.start).$1, (start ?? district.start).$2) {
    cam = player;
  }

  Offset player;
  List<Offset> path = [];
  Facing facing = Facing.front;
  bool walking = false;

  /// 조이스틱으로 걷는 중인지 (걷는 그림을 보여 준다).
  bool steering = false;
  double walkPhase = 0;
  double t = 0;
  String? goingTo;
  String? arrivedAt;

  /// 걷기와 뛰기 빠르기 (초당 픽셀). 기본은 걷기.
  static const double walkSpeed = 34, runSpeed = 70;
  bool run = false;
  double get speed => (run ? runSpeed : walkSpeed) * (district.indoor ? .8 : 1);

  /// 조이스틱 입력 (화면 방향, 길이 0~1).
  Offset stick = Offset.zero;

  bool _free(Offset q) {
    final (x, y) = Town.tileAt(q);
    return !townBlocked(x, y);
  }

  /// 화면 가운데 (사람을 따라간다).
  Offset cam = Offset.zero;
  static double get zoom => district.indoor ? 2.4 : 1.9; // 동네 일부만 보이고, 걸으면 따라간다
  static const double screenW = 720, screenH = 360;

  /// 동네에서 사람 그림 크기 (집 안 = 1). 건물·길과 비율을 맞춘다.
  static double get playerScale => district.indoor ? .42 : .4;

  late final passers = district.indoor
      ? <Passerby>[]
      : <Passerby>[
          for (var i = 0; i < district.lanes.length; i++)
            Passerby(
              Town.center(district.lanes[i].$1.$1, district.lanes[i].$1.$2),
              Town.center(district.lanes[i].$2.$1, district.lanes[i].$2.$2),
              .07 + (i % 3) * .025,
              const [Color(0xffe58a9a), Color(0xff7fd1b9), Color(0xfff2c879), Color(0xff9aa8ff)][i % 4],
              i * 1.7,
            ),
        ];

  void walkTo(Offset target, {String? spot}) {
    final from = Town.tileAt(player);
    var to = Town.tileAt(target);
    if (townBlocked(to.$1, to.$2)) to = _nearestFree(to);
    final cells = _path(from, to);
    path = [for (final (x, y) in cells) Town.center(x, y)];
    if (spot != null && path.isNotEmpty) path[path.length - 1] = target;
    goingTo = spot;
    arrivedAt = null;
    walking = path.isNotEmpty;
    if (!walking && spot != null) arrivedAt = spot;
  }

  (int, int) _nearestFree((int, int) t) {
    var best = Town.tileAt(player);
    var bestD = 1e9;
    for (var y = 0; y < Town.rows; y++) {
      for (var x = 0; x < Town.cols; x++) {
        if (townBlocked(x, y)) continue;
        final d = pow(x - t.$1, 2) + pow(y - t.$2, 2);
        if (d < bestD) {
          bestD = d.toDouble();
          best = (x, y);
        }
      }
    }
    return best;
  }

  static List<(int, int)> _path((int, int) from, (int, int) to) {
    if (from == to) return [];
    final prev = <(int, int), (int, int)>{};
    final q = Queue<(int, int)>()..add(from);
    final seen = <(int, int)>{from};
    while (q.isNotEmpty) {
      final c = q.removeFirst();
      if (c == to) break;
      for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)]) {
        final n = (c.$1 + dx, c.$2 + dy);
        if (townBlocked(n.$1, n.$2) || seen.contains(n)) continue;
        if (dx != 0 && dy != 0 && (townBlocked(c.$1 + dx, c.$2) || townBlocked(c.$1, c.$2 + dy))) continue;
        seen.add(n);
        prev[n] = c;
        q.add(n);
      }
    }
    if (!prev.containsKey(to)) return [];
    final out = <(int, int)>[];
    var c = to;
    while (c != from) {
      out.add(c);
      c = prev[c]!;
    }
    return out.reversed.toList();
  }

  /// [dt] 초가 흘렀다. 걸은 거리(픽셀)를 돌려준다 (시간을 흐르게 하는 데 쓴다).
  double update(double dt) {
    t += dt;
    for (final pb in passers) {
      pb.t += dt;
    }
    var walked = 0.0;
    final mag = stick.distance;
    if (mag >= .18) {
      // 조이스틱으로 직접 걷는다
      path = [];
      goingTo = null;
      walking = false;
      final dir = stick / mag;
      final before = player;
      player = slideMove(player, dir * speed * min(1.0, mag) * dt, _free, hw: Town.hw, hh: Town.hh);
      walked = (player - before).distance;
      final (h, pos) = facingOf(dir);
      facing = h ? (pos ? Facing.right : Facing.left) : (pos ? Facing.front : Facing.back);
      steering = true;
      walkPhase += dt * 8 * min(1.0, mag + .3);
    } else if (walking) {
      var move = speed * dt;
      while (move > 0 && path.isNotEmpty) {
        final next = path.first;
        final d = next - player;
        final dist = d.distance;
        if (dist <= move) {
          player = next;
          path.removeAt(0);
          move -= dist;
          walked += dist;
        } else {
          final dir = d / dist;
          player += dir * move;
          walked += move;
          move = 0;
          if (dir.dx.abs() > dir.dy.abs() * .6) {
            facing = dir.dx > 0 ? Facing.right : Facing.left;
          } else {
            facing = dir.dy < 0 ? Facing.back : Facing.front;
          }
        }
      }
      walkPhase += dt * 8;
      if (path.isEmpty) {
        walking = false;
        if (goingTo != null) {
          facing = Facing.back;
          arrivedAt = goingTo;
          goingTo = null;
        }
      }
    }
    if (mag < .18) steering = false;
    cam = Offset.lerp(cam, player + const Offset(0, -16), 1 - exp(-dt * 4))!;
    return walked;
  }

  /// 화면(가로 720 x 360)에 보이는 동네 영역.
  Rect get visible {
    final w = screenW / zoom, h = screenH / zoom;
    final b = Town.bounds;
    double fit(double c, double size, double lo, double hi) {
      if (size >= hi - lo) return (lo + hi) / 2 - size / 2;
      return (c - size / 2).clamp(lo, hi - size);
    }

    return Rect.fromLTWH(fit(cam.dx, w, b.left, b.right), fit(cam.dy, h, b.top, b.bottom), w, h);
  }

  Offset toScreen(Offset town) => (town - visible.topLeft) * zoom;
  Offset toTown(Offset screen) => visible.topLeft + screen / zoom;

  /// 걸을 때 그림 이름과 좌우 반전.
  (String, bool) frame() {
    final breathe = (t * 1.3).floor().isEven;
    if (walking || steering) {
      final i = walkPhase.floor() % 4;
      if (facing == Facing.left || facing == Facing.right) return ('walk$i', facing == Facing.left);
      if (facing == Facing.back) return (i.isEven ? 'back0' : 'back1', false);
      return (i.isEven ? 'idle0' : 'idle1', false);
    }
    if (facing == Facing.back) return (breathe ? 'back0' : 'back1', false);
    if (facing == Facing.left || facing == Facing.right) return ('walk0', facing == Facing.left);
    return (breathe ? 'idle0' : 'idle1', false);
  }
}

// ───── 건물 안 ─────

String _floorGround(int gx, int gy) => 'floor';

/// 장소 할 일에 맞는 가구 모양.
String propKind(String placeId, String actionId) {
  if (actionId.startsWith('g_') || actionId == 'f_guitar' || actionId == 'try') return 'rack';
  const person = ['meet', 'minji', 'review', 'friend', 'meetup', 'talk', 'doctor'];
  if (person.any(actionId.contains)) return 'person';
  const shelf = ['groceries', 'medicine', 'library', 'read', 'book', 'browse', 'study'];
  if (shelf.any(actionId.contains)) return 'shelf';
  if (actionId.contains('lecture') || actionId.contains('talkshow')) return 'board';
  const desk = ['work', 'job', 'focus', 'shift', 'code'];
  if (desk.any(actionId.contains)) return 'desk';
  const counter = ['kimbap', 'drink', 'coffee', 'cake', 'lounge', 'checkup', 'pay', 'treat'];
  if (counter.any(actionId.contains)) return 'counter';
  return 'table';
}

/// 장소마다 벽·바닥 색.
(Color, Color) _themeOf(String placeId) => switch (placeId) {
  'cafe' => (const Color(0xff8a6a4e), const Color(0xff6a7a6a)),
  'school' => (const Color(0xff9a8a72), const Color(0xff7a8a9a)),
  'office' => (const Color(0xff7a7e88), const Color(0xff5a6478)),
  'music' => (const Color(0xff6a4e3e), const Color(0xff5a4a6a)),
  'store' => (const Color(0xffb8b4ac), const Color(0xff6a8aa8)),
  'library' => (const Color(0xff8a6a50), const Color(0xff6a5a48)),
  'usedmusic' => (const Color(0xff6a503e), const Color(0xff5a4038)),
  'parttime' => (const Color(0xff9a8468), const Color(0xff5a6a82)),
  'hospital' => (const Color(0xffc8ccd0), const Color(0xff8aa8b8)),
  'venue' => (const Color(0xff3a3040), const Color(0xff2a2236)),
  'company' => (const Color(0xff7a808a), const Color(0xff4a5468)),
  'meetup' => (const Color(0xff6a7a72), const Color(0xff3a5050)),
  _ => (const Color(0xff8a6a4e), const Color(0xff6a5a72)),
};

/// 장소 하나의 안을 걸어 다니는 지도로 만든다. 할 일마다 가구(또는 사람)가 놓이고,
/// 그 앞에 서면 버튼으로 할 수 있다. 왼쪽 벽 앞쪽 끝이 나가는 문.
District interiorFor(String placeId, String name, List<(String, String)> acts) {
  final n = acts.length;
  final right = min(n, 4);
  final left = n - right;
  final cols = max(6, right * 2 + 2);
  final rows = left > 0 ? left * 2 + 4 : 6;
  final (floor, wall) = _themeOf(placeId);
  final props = <Building>[];
  for (var i = 0; i < n; i++) {
    final (id, label) = acts[i];
    final kind = propKind(placeId, id);
    final h = switch (kind) {
      'shelf' => 40.0,
      'rack' => 30.0,
      'board' => 44.0,
      'person' => 24.0,
      'desk' => 22.0,
      'counter' => 20.0,
      _ => 16.0,
    };
    final c = Color.lerp(floor, const Color(0xff2a2030), .35 + (i % 3) * .08)!;
    if (i < right) {
      props.add(Building(id, label, 1 + i * 2, 0, 1, 1, h, 'y', c, c, kind: kind));
    } else {
      props.add(Building(id, label, 0, 1 + (i - right) * 2, 1, 1, h, 'x', c, c, kind: kind));
    }
  }
  return District(
    'in:$placeId',
    name,
    cols,
    rows,
    props,
    _floorGround,
    indoor: true,
    place: placeId,
    exit: (0, rows - 1),
    start: (1, rows - 1),
    floor: floor,
    wallColor: wall,
  );
}

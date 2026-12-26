import 'dart:collection';
import 'dart:math';
import 'dart:ui';

import 'iso.dart' show slideMove, facingOf;

import 'layout.dart' show Facing;

/// 집 밖 동네. 방과 같은 크기의 비스듬한 칸이지만 훨씬 넓고, 사람을 따라 화면이 움직인다.
class Town {
  static const int cols = 14;
  static const int rows = 14;
  static const double hw = 22, hh = 11;
  static const double ox = 330, oy = 140;

  static Offset p(double gx, double gy, [double z = 0]) => Offset(ox + (gx - gy) * hw, oy + (gx + gy) * hh - z);
  static Offset center(int gx, int gy) => p(gx + .5, gy + .5);
  static (int, int) tileAt(Offset s) {
    final a = (s.dx - ox) / hw, b = (s.dy - oy) / hh;
    return (((a + b) / 2).floor(), ((b - a) / 2).floor());
  }

  static bool inside(int gx, int gy) => gx >= 0 && gy >= 0 && gx < cols && gy < rows;

  /// 동네 전체가 그림에서 차지하는 영역.
  static Rect get bounds => Rect.fromLTRB(
    p(0, rows.toDouble()).dx,
    oy - 170,
    p(cols.toDouble(), 0).dx,
    p(cols.toDouble(), rows.toDouble()).dy + 16,
  );

  /// 바닥 종류: 차도, 인도, 풀밭.
  static String ground(int gx, int gy) {
    final roadX = gx == 6 || gx == 7, roadY = gy == 6 || gy == 7;
    if (roadX || roadY) return 'road';
    if (gx == 5 || gx == 8 || gy == 5 || gy == 8) return 'walk';
    if (gx >= 11 && gy >= 9) return 'grass'; // 공원
    return 'walk';
  }
}

/// 동네 건물. 앞면이 front 쪽('y' 면 왼쪽 아래, 'x' 면 오른쪽 아래)이고 문 앞 칸이 [door].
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
  });
  final String id;
  final String name;
  final int gx, gy, w, d;
  final double h;
  final String front;
  final Color wall, roof;

  /// 들어가면 열리는 장소 (people.dart 의 Place id). 집은 null.
  final String? place;

  (int, int) get door => front == 'y' ? (gx + w ~/ 2, gy + d) : (gx + w, gy + d ~/ 2);

  bool covers(int x, int y) => x >= gx && y >= gy && x < gx + w && y < gy + d;

  double get depth => gx + w / 2 + gy + d / 2;
}

const buildings = <Building>[
  Building('home', '우리 집', 1, 1, 3, 3, 92, 'y', Color(0xff9a8a7a), Color(0xff5a4a46)),
  Building('school', '학교 실습실', 9, 0, 3, 4, 104, 'y', Color(0xffc9b89a), Color(0xff7a5a4a), place: 'school'),
  Building('cafe', '빗소리 카페', 1, 9, 3, 2, 66, 'x', Color(0xff7a9a8a), Color(0xff4a5a52), place: 'cafe'),
  Building('store', '편의점', 1, 12, 2, 2, 54, 'x', Color(0xffe4e0d8), Color(0xff4a7aa8), place: 'store'),
  Building('music', '현음 악기점', 12, 1, 2, 2, 60, 'y', Color(0xff6a5a7a), Color(0xff3a2e4a), place: 'music'),
  Building('office', '선배네 회사', 9, 9, 2, 3, 120, 'x', Color(0xff8a96aa), Color(0xff3a4256), place: 'office'),
];

/// 공원 벤치 (앉으면 공원 장소가 열린다).
const parkBench = (12, 11);
const parkBenchStand = (11, 11);
const trees = <(int, int)>[(12, 9), (13, 10), (13, 13), (11, 13), (13, 9), (0, 5), (4, 0), (13, 4), (4, 13)];
const lamps = <(int, int)>[(5, 5), (8, 5), (5, 8), (8, 8), (5, 0), (0, 8), (8, 13), (13, 5)];

/// 길을 막는 칸.
bool townBlocked(int x, int y) {
  if (!Town.inside(x, y)) return true;
  for (final b in buildings) {
    if (b.covers(x, y)) return true;
  }
  if ((x, y) == parkBench) return true;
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
  final (bx, by) = parkBench;
  final c = Town.center(bx, by);
  out.add(
    TownSpot(
      'park',
      '공원 벤치',
      Path()..addRect(Rect.fromCenter(center: c + const Offset(0, -8), width: 40, height: 30)),
      Town.center(parkBenchStand.$1, parkBenchStand.$2),
      bx + by + 1.0,
    ),
  );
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
  TownWalk({(int, int) start = const (2, 5)}) : player = Town.center(start.$1, start.$2);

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
  static const double speed = 70;

  /// 조이스틱 입력 (화면 방향, 길이 0~1).
  Offset stick = Offset.zero;

  bool _free(Offset q) {
    final (x, y) = Town.tileAt(q);
    return !townBlocked(x, y);
  }

  /// 화면 가운데 (사람을 따라간다).
  Offset cam = Town.center(2, 5);
  static const double zoom = 2.2; // 동네 일부만 크게 보이고, 걸으면 따라간다
  static const double screenW = 720, screenH = 360;

  /// 동네에서 사람 그림 크기 (집 안 = 1). 건물·길과 비율을 맞춘다.
  static const double playerScale = .5;

  final passers = <Passerby>[
    Passerby(Town.center(6, 0), Town.center(6, 13), .12, const Color(0xffe58a9a), 0),
    Passerby(Town.center(0, 7), Town.center(13, 7), .09, const Color(0xff7fd1b9), 2),
    Passerby(Town.center(8, 2), Town.center(8, 12), .07, const Color(0xfff2c879), 4),
    Passerby(Town.center(1, 5), Town.center(12, 5), .1, const Color(0xff9aa8ff), 1),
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
      player = slideMove(player, dir * speed * 1.15 * min(1.0, mag) * dt, _free, hw: Town.hw, hh: Town.hh);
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
    const w = screenW / zoom, h = screenH / zoom;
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

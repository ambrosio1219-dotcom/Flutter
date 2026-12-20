import 'dart:math';
import 'dart:ui';

/// 원룸 그림(assets/art/room.png)의 좌표계. 360 x 720 픽셀.
class RoomLayout {
  static const double width = 360;
  static const double height = 720;

  /// 창문 유리 자리 (하늘과 비를 그리는 곳).
  static const Rect windowGlass = Rect.fromLTRB(42, 58, 172, 194);

  /// 모니터 화면.
  static const Rect monitor = Rect.fromLTRB(68, 178, 152, 220);

  /// 걸을 수 있는 바닥.
  static const Rect floor = Rect.fromLTRB(12, 300, 348, 704);

  /// 바닥 안에서 못 들어가는 곳 (가구).
  static const List<Rect> blocked = [
    Rect.fromLTRB(4, 538, 142, 716), // 침대
    Rect.fromLTRB(288, 556, 350, 672), // 화분
    Rect.fromLTRB(284, 428, 342, 494), // 협탁
    Rect.fromLTRB(316, 290, 356, 430), // 플로어 스탠드
    Rect.fromLTRB(14, 296, 64, 352), // 빨래 바구니
    Rect.fromLTRB(150, 426, 214, 458), // 고양이 방석
  ];

  /// 산 소품이 차지한 바닥. 소품을 옮기면 다시 채운다.
  static List<Rect> extra = const [];

  static bool walkable(double x, double y, {bool withDecor = true}) {
    final o = Offset(x, y);
    if (!floor.contains(o)) return false;
    for (final r in blocked) {
      if (r.contains(o)) return false;
    }
    if (withDecor) {
      for (final r in extra) {
        if (r.contains(o)) return false;
      }
    }
    return true;
  }

  /// 소품의 바닥 자리를 길찾기에 반영한다.
  static void setDecorFootprints(List<Rect> rects) {
    extra = rects;
    PathFinder.reset();
  }

  /// 소품을 이 자리에 둘 수 있는지. 가구 위나 물건 앞 서는 자리는 안 된다.
  static bool canPlace(Rect footprint) {
    for (final pt in [
      footprint.bottomLeft,
      footprint.bottomRight,
      footprint.topLeft,
      footprint.topRight,
      footprint.center,
    ]) {
      if (!walkable(pt.dx, pt.dy, withDecor: false)) return false;
    }
    for (final h in hotspots) {
      if (footprint.inflate(6).contains(h.stand)) return false;
    }
    return true;
  }

  static Offset clampToFloor(Offset p) {
    var q = Offset(p.dx.clamp(floor.left + 1, floor.right - 1), p.dy.clamp(floor.top + 1, floor.bottom - 1));
    if (walkable(q.dx, q.dy)) return q;
    // 가장 가까운 걸을 수 있는 칸 찾기
    Offset best = const Offset(180, 360);
    double bestD = double.infinity;
    for (double y = floor.top + 4; y < floor.bottom; y += 6) {
      for (double x = floor.left + 4; x < floor.right; x += 6) {
        if (!walkable(x, y)) continue;
        final d = (Offset(x, y) - q).distanceSquared;
        if (d < bestD) {
          bestD = d;
          best = Offset(x, y);
        }
      }
    }
    return best;
  }
}

enum Facing { front, back, left, right }

/// 눌러서 상호작용하는 물건.
class Hotspot {
  const Hotspot(this.id, this.label, this.tap, this.stand, this.facing);
  final String id;
  final String label;
  final Rect tap;
  final Offset stand;
  final Facing facing;
}

const hotspots = <Hotspot>[
  Hotspot('cat', '고양이', Rect.fromLTRB(156, 412, 208, 458), Offset(224, 470), Facing.left),
  Hotspot('desk', '책상', Rect.fromLTRB(14, 168, 200, 296), Offset(112, 306), Facing.back),
  Hotspot('coffee', '커피 머신', Rect.fromLTRB(238, 166, 354, 286), Offset(268, 306), Facing.back),
  Hotspot('guitar', '기타', Rect.fromLTRB(200, 188, 238, 318), Offset(208, 322), Facing.front),
  Hotspot('shelf', '책장', Rect.fromLTRB(236, 40, 350, 140), Offset(292, 306), Facing.back),
  Hotspot('window', '창문', Rect.fromLTRB(36, 50, 178, 206), Offset(150, 306), Facing.back),
  Hotspot('bed', '침대', Rect.fromLTRB(8, 544, 138, 710), Offset(154, 640), Facing.left),
  Hotspot('radio', '라디오', Rect.fromLTRB(290, 424, 340, 462), Offset(276, 452), Facing.right),
  Hotspot('lamp', '스탠드', Rect.fromLTRB(318, 290, 354, 428), Offset(306, 410), Facing.right),
  Hotspot('door', '현관', Rect.fromLTRB(226, 686, 310, 720), Offset(268, 694), Facing.front),
  Hotspot('plant', '화분', Rect.fromLTRB(288, 552, 350, 668), Offset(276, 640), Facing.right),
];

Hotspot? hotspotById(String id) {
  for (final h in hotspots) {
    if (h.id == id) return h;
  }
  return null;
}

/// 8px 격자 A* 길찾기.
class PathFinder {
  static const double cell = 8;
  static final int cols = (RoomLayout.width / cell).ceil();
  static final int rows = (RoomLayout.height / cell).ceil();
  static List<bool>? _open;

  static void reset() => _open = null;

  static List<bool> get open => _open ??= List.generate(cols * rows, (i) {
    final x = (i % cols) * cell + cell / 2;
    final y = (i ~/ cols) * cell + cell / 2;
    return RoomLayout.walkable(x, y);
  });

  static int _idx(Offset p) {
    final c = (p.dx / cell).floor().clamp(0, cols - 1);
    final r = (p.dy / cell).floor().clamp(0, rows - 1);
    return r * cols + c;
  }

  static Offset _center(int i) => Offset((i % cols) * cell + cell / 2, (i ~/ cols) * cell + cell / 2);

  /// 시작점에서 끝점까지 거쳐 갈 점들. 끝점은 그대로 넣는다.
  static List<Offset> find(Offset from, Offset to) {
    if (_straight(from, to)) return [to];
    final start = _idx(from), goal = _idx(to);
    if (!open[goal]) return [to];
    final g = <int, double>{start: 0};
    final came = <int, int>{};
    final openSet = <int>{start};
    double h(int i) => (_center(i) - _center(goal)).distance;
    int guard = 0;
    while (openSet.isNotEmpty && guard++ < 6000) {
      int cur = openSet.first;
      double best = double.infinity;
      for (final i in openSet) {
        final f = g[i]! + h(i);
        if (f < best) {
          best = f;
          cur = i;
        }
      }
      if (cur == goal) break;
      openSet.remove(cur);
      final cx = cur % cols, cy = cur ~/ cols;
      for (final d in const [
        [1, 0],
        [-1, 0],
        [0, 1],
        [0, -1],
        [1, 1],
        [1, -1],
        [-1, 1],
        [-1, -1],
      ]) {
        final nx = cx + d[0], ny = cy + d[1];
        if (nx < 0 || ny < 0 || nx >= cols || ny >= rows) continue;
        final n = ny * cols + nx;
        if (!open[n]) continue;
        if (d[0] != 0 && d[1] != 0 && (!open[cy * cols + nx] || !open[ny * cols + cx])) continue;
        final cost = g[cur]! + (d[0] != 0 && d[1] != 0 ? 1.414 : 1);
        if (cost < (g[n] ?? double.infinity)) {
          g[n] = cost;
          came[n] = cur;
          openSet.add(n);
        }
      }
    }
    if (!came.containsKey(goal)) return [to];
    final cells = <int>[];
    var c = goal;
    while (c != start) {
      cells.add(c);
      c = came[c]!;
    }
    final pts = cells.reversed.map(_center).toList();
    pts[pts.length - 1] = to;
    // 직선으로 갈 수 있는 점은 건너뛰기
    final out = <Offset>[];
    var anchor = from;
    for (var i = 0; i < pts.length; i++) {
      final next = i + 1 < pts.length ? pts[i + 1] : null;
      if (next != null && _straight(anchor, next)) continue;
      out.add(pts[i]);
      anchor = pts[i];
    }
    return out;
  }

  static bool _straight(Offset a, Offset b) {
    final d = (b - a).distance;
    final steps = max(1, (d / 4).ceil());
    for (var i = 0; i <= steps; i++) {
      final p = Offset.lerp(a, b, i / steps)!;
      if (!RoomLayout.walkable(p.dx, p.dy)) return false;
    }
    return true;
  }
}

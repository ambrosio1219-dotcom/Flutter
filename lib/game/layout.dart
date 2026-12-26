import 'dart:ui';

import 'iso.dart';
import 'iso_painter.dart';

/// 방 그림의 좌표계. 가로로 든 폰에 맞춘 720 x 360 가상 픽셀 화면 안에 비스듬한 방([Iso])을 그린다.
class RoomLayout {
  static const double width = 720;
  static const double height = 360;

  /// 지금 방의 가구 배치. 게임 화면이 저장에서 불러와 바꿔 끼운다.
  static RoomPlan plan = RoomPlan();

  static void setPlan(RoomPlan p) {
    plan = p;
    PathFinder.reset();
  }

  /// 창유리를 감싸는 사각형 (하늘·낙서).
  static Rect get windowGlass => IsoPainter.glassRect;

  /// 모니터 화면 가운데.
  static Offset get monitorCenter => IsoPainter(plan, _still).monitorCenter;

  static final _still = IsoState(
    t: 0,
    level: 0,
    monitorOn: false,
    typing: 0,
    lampOn: false,
    guitarOut: false,
    musicOn: false,
    sleeping: false,
    treats: false,
  );

  /// 걸을 수 있는 바닥인지 (방 안이고 가구가 없는 칸).
  static bool walkable(double x, double y) {
    final (gx, gy) = Iso.toGrid(Offset(x, y));
    if (gx < .05 || gy < .05 || gx > Iso.cols - .05 || gy > Iso.rows - .05) return false;
    return !plan.isBlocked(gx.floor(), gy.floor());
  }

  /// 가장 가까운 빈 칸 가운데로 옮긴다.
  static Offset clampToFloor(Offset p) {
    final (tx, ty) = Iso.tileAt(p);
    if (Iso.inside(tx, ty) && !plan.isBlocked(tx, ty)) return Iso.center(tx, ty);
    Offset best = Iso.center(doorFeature.standX, doorFeature.standY);
    var bestD = double.infinity;
    for (var y = 0; y < Iso.rows; y++) {
      for (var x = 0; x < Iso.cols; x++) {
        if (plan.isBlocked(x, y)) continue;
        final d = (Iso.center(x, y) - p).distanceSquared;
        if (d < bestD) {
          bestD = d;
          best = Iso.center(x, y);
        }
      }
    }
    return best;
  }
}

enum Facing { front, back, left, right }

/// 눌러서 상호작용하는 물건.
class Hotspot {
  const Hotspot(this.id, this.label, this.tap, this.stand, this.facing, {this.shape, this.depth = 0});
  final String id;
  final String label;
  final Rect tap;
  final Offset stand;
  final Facing facing;

  /// 실제 모양 (비스듬한 상자의 테두리). 없으면 [tap] 사각형.
  final Path? shape;

  /// 앞쪽일수록 큰 값. 겹친 곳을 누르면 앞의 것이 눌린다.
  final double depth;

  bool hit(Offset at) => shape?.contains(at) ?? tap.contains(at);
}

/// 그 점을 누르면 눌리는 물건 (겹치면 앞의 것).
Hotspot? hotspotAt(Offset at) {
  Hotspot? best;
  for (final h in hotspots) {
    if (h.hit(at) && (best == null || h.depth > best.depth)) best = h;
  }
  return best;
}

/// 방에서 누를 수 있는 물건들. 가구를 옮기면 자리도 따라 바뀐다.
List<Hotspot> get hotspots => [
  for (final h in RoomLayout.plan.hotspots)
    Hotspot(h.id, h.label, h.tap, h.stand, Facing.back, shape: h.shape, depth: h.depth),
];

Hotspot? hotspotById(String id) {
  for (final h in hotspots) {
    if (h.id == id) return h;
  }
  return null;
}

/// 칸 단위 길찾기. 칸 가운데를 따라 걷고, 마지막 점은 그대로 넣는다.
class PathFinder {
  static void reset() {}

  static List<Offset> find(Offset from, Offset to) {
    final a = Iso.tileAt(from), b = Iso.tileAt(to);
    if (a == b) return [to];
    final start = Iso.inside(a.$1, a.$2) && !RoomLayout.plan.isBlocked(a.$1, a.$2)
        ? a
        : Iso.tileAt(RoomLayout.clampToFloor(from));
    final cells = isoPath(RoomLayout.plan, start, b);
    if (cells.isEmpty) return []; // 갈 수 없는 곳: 벽이나 가구를 뚫고 가지 않는다
    final pts = [for (final (x, y) in cells) Iso.center(x, y)];
    pts[pts.length - 1] = to;
    return pts;
  }
}

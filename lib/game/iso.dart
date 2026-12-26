import 'dart:collection';
import 'dart:math';
import 'dart:ui';

/// 비스듬히 내려다보는(아이소메트릭) 방의 칸.
///
/// 칸 (gx, gy) 는 방 그림 좌표(360 x 720)에서 마름모 하나다. gx 는 화면 오른쪽 아래로,
/// gy 는 왼쪽 아래로 늘어난다. 맨 위 꼭짓점 (0,0) 쪽 두 변에 벽이 선다.
/// 왼쪽 벽은 gx = 0 변, 오른쪽 벽은 gy = 0 변이다.
class Iso {
  static const int cols = 10; // gx
  static const int rows = 10; // gy
  static const double hw = 22; // 칸 가로 반
  static const double hh = 11; // 칸 세로 반
  static const double wallH = 104;
  static const double ox = 180; // (0,0) 꼭짓점 x
  static const double oy = 318; // (0,0) 꼭짓점 y

  static Offset p(double gx, double gy, [double z = 0]) => Offset(ox + (gx - gy) * hw, oy + (gx + gy) * hh - z);

  /// 칸 가운데 바닥.
  static Offset center(int gx, int gy) => p(gx + .5, gy + .5);

  /// 화면 점 → 칸 좌표 (소수).
  static (double, double) toGrid(Offset s) {
    final a = (s.dx - ox) / hw;
    final b = (s.dy - oy) / hh;
    return ((a + b) / 2, (b - a) / 2);
  }

  static (int, int) tileAt(Offset s) {
    final (gx, gy) = toGrid(s);
    return (gx.floor(), gy.floor());
  }

  static bool inside(int gx, int gy) => gx >= 0 && gy >= 0 && gx < cols && gy < rows;

  /// 방 전체가 화면에서 차지하는 영역.
  static Rect get bounds => Rect.fromLTRB(
    p(0, rows.toDouble()).dx,
    oy - wallH,
    p(cols.toDouble(), 0).dx,
    p(cols.toDouble(), rows.toDouble()).dy,
  );
}

/// 놓을 수 있는 가구 종류.
class FurnitureDef {
  const FurnitureDef(
    this.id,
    this.name,
    this.w,
    this.d,
    this.h, {
    this.hotspot,
    this.label,
    this.solid = true,
    this.hitInset = 0,
    this.hitHeight,
  });
  final String id;
  final String name;

  /// 돌리지 않았을 때 차지하는 칸 (gx 방향, gy 방향).
  final int w, d;

  /// 대략의 높이 (눌러지는 영역을 잡을 때 쓴다).
  final double h;

  /// 눌렀을 때 하는 일 (물건 id). 없으면 그냥 놓인 가구.
  final String? hotspot;
  final String? label;

  /// 사람이 지나갈 수 없는지.
  final bool solid;

  /// 누르는 영역: 바닥 칸에서 안쪽으로 줄이는 비율(가는 물건일수록 크다)과 높이.
  /// 그림보다 넓게 잡으면 옆 바닥을 눌러도 물건 쪽으로 걸어가 버린다.
  final double hitInset;
  final double? hitHeight;
  double get hitH => hitHeight ?? h;
}

const furnitureDefs = <FurnitureDef>[
  FurnitureDef('desk', '책상', 2, 1, 46, hotspot: 'desk', label: '책상'),
  FurnitureDef('guitar', '기타 스탠드', 1, 1, 56, hotspot: 'guitar', label: '기타', hitInset: .22),
  FurnitureDef('shelf', '책장', 2, 1, 84, hotspot: 'shelf', label: '책장'),
  FurnitureDef('coffee', '조리대', 2, 1, 50, hotspot: 'coffee', label: '커피 머신'),
  FurnitureDef('bed', '침대', 2, 3, 26, hotspot: 'bed', label: '침대', hitHeight: 20),
  FurnitureDef('radio', '협탁', 1, 1, 34, hotspot: 'radio', label: '라디오', hitInset: .14, hitHeight: 30),
  FurnitureDef('lamp', '스탠드', 1, 1, 70, hotspot: 'lamp', label: '스탠드', hitInset: .28),
  FurnitureDef('plant', '화분', 1, 1, 52, hotspot: 'plant', label: '화분', hitInset: .2, hitHeight: 46),
  FurnitureDef('catbed', '고양이 방석', 1, 1, 22, hotspot: 'cat', label: '고양이', hitInset: .08, hitHeight: 17),
  FurnitureDef('basket', '빨래 바구니', 1, 1, 24),
  FurnitureDef('rug', '러그', 3, 2, 1, solid: false),
];

FurnitureDef? furnitureById(String id) {
  for (final f in furnitureDefs) {
    if (f.id == id) return f;
  }
  return null;
}

/// 가구 하나가 놓인 자리. [rot] 0이면 앞면이 gy+ 쪽(왼쪽 아래), 1이면 gx+ 쪽(오른쪽 아래).
class Placement {
  const Placement(this.gx, this.gy, this.rot);
  final int gx, gy, rot;

  Placement moved(int x, int y) => Placement(x, y, rot);
  Placement turned() => Placement(gx, gy, 1 - rot);

  List<int> toJson() => [gx, gy, rot];
  static Placement? fromJson(Object? v) {
    if (v is! List || v.length < 3) return null;
    return Placement((v[0] as num).toInt(), (v[1] as num).toInt(), (v[2] as num).toInt() & 1);
  }

  @override
  bool operator ==(Object other) => other is Placement && other.gx == gx && other.gy == gy && other.rot == rot;
  @override
  int get hashCode => Object.hash(gx, gy, rot);
}

/// 벽에 붙은 고정된 것: 창문과 현관.
class WallFeature {
  const WallFeature(this.id, this.label, this.gy0, this.gy1, this.z0, this.z1, this.standX, this.standY);
  final String id;
  final String label;

  /// 왼쪽 벽(gx = 0)에서 차지하는 gy 구간과 높이.
  final double gy0, gy1, z0, z1;
  final int standX, standY;
}

const windowFeature = WallFeature('window', '창문', 1.4, 3.6, 34, 88, 0, 2);
const bathFeature = WallFeature('bath', '욕실', 4.7, 6.0, 0, 72, 0, 5);
const doorFeature = WallFeature('door', '현관', 7.5, 9.1, 0, 74, 0, 8);

/// 방 안 가구 배치. 저장할 때는 [toJson]으로 칸만 남긴다.
class RoomPlan {
  RoomPlan([Map<String, Placement>? init]) : placements = {...(init ?? defaults)};

  final Map<String, Placement> placements;

  /// 처음 이사 왔을 때의 배치.
  static const defaults = <String, Placement>{
    'desk': Placement(1, 0, 0),
    'guitar': Placement(3, 0, 0),
    'shelf': Placement(5, 0, 0),
    'coffee': Placement(8, 0, 0),
    'basket': Placement(0, 0, 0),
    'bed': Placement(5, 8, 1),
    'lamp': Placement(9, 1, 0),
    'radio': Placement(9, 4, 0),
    'plant': Placement(9, 8, 0),
    'catbed': Placement(5, 5, 0),
    'rug': Placement(2, 4, 0),
  };

  /// 방이 8x8 이던 때의 처음 배치. 예전 저장에서 안 옮긴 가구는 새 자리로 옮겨 준다.
  static const oldDefaults = <String, (int, int, int)>{
    'desk': (1, 0, 0),
    'guitar': (3, 0, 0),
    'shelf': (4, 0, 0),
    'coffee': (6, 0, 0),
    'basket': (0, 0, 0),
    'bed': (3, 6, 1),
    'lamp': (7, 1, 0),
    'radio': (7, 3, 0),
    'plant': (7, 6, 0),
    'catbed': (4, 4, 0),
    'rug': (1, 3, 0),
  };

  /// 산 소품(1칸짜리)이 처음 놓일 후보 자리.
  static const decorHomes = <(int, int)>[(6, 2), (2, 2), (7, 5), (1, 6), (3, 6), (7, 3), (4, 2), (8, 7)];

  static (int, int) sizeOf(FurnitureDef f, int rot) => rot == 0 ? (f.w, f.d) : (f.d, f.w);

  /// 가구 [id] 의 종류. 산 소품은 'decor:책' 처럼 붙여 1칸 가구로 다룬다.
  static FurnitureDef defOf(String id) {
    if (id.startsWith('decor:')) return FurnitureDef(id, id.substring(6), 1, 1, 30, solid: id != 'decor:yarn');
    return furnitureById(id)!;
  }

  Iterable<(int, int)> tilesOf(String id, [Placement? at]) sync* {
    final pl = at ?? placements[id];
    if (pl == null) return;
    final (sw, sd) = sizeOf(defOf(id), pl.rot);
    for (var x = pl.gx; x < pl.gx + sw; x++) {
      for (var y = pl.gy; y < pl.gy + sd; y++) {
        yield (x, y);
      }
    }
  }

  /// 가구 앞에 서는 칸.
  static (int, int) standTile(FurnitureDef f, Placement pl) {
    final (sw, sd) = sizeOf(f, pl.rot);
    if (pl.rot == 0) return (pl.gx + (sw - 1) ~/ 2, pl.gy + sd);
    return (pl.gx + sw, pl.gy + (sd - 1) ~/ 2);
  }

  List<bool>? _blocked;

  /// 사람이 못 지나가는 칸 (가구가 놓인 칸).
  List<bool> get blocked => _blocked ??= _computeBlocked(placements);

  static List<bool> _computeBlocked(Map<String, Placement> pls, {String? skip}) {
    final out = List.filled(Iso.cols * Iso.rows, false);
    for (final e in pls.entries) {
      if (e.key == skip) continue;
      final f = defOf(e.key);
      if (!f.solid) continue;
      final (sw, sd) = sizeOf(f, e.value.rot);
      for (var x = e.value.gx; x < e.value.gx + sw; x++) {
        for (var y = e.value.gy; y < e.value.gy + sd; y++) {
          if (Iso.inside(x, y)) out[y * Iso.cols + x] = true;
        }
      }
    }
    return out;
  }

  void _changed() {
    _blocked = null;
    _hotspots = null;
  }

  bool isBlocked(int gx, int gy) => !Iso.inside(gx, gy) || blocked[gy * Iso.cols + gx];

  /// [id] 를 [at] 에 둘 수 있는지: 방 안, 다른 가구와 안 겹침, 모든 물건 앞자리가 비고 현관에서 걸어갈 수 있음.
  bool canPlace(String id, Placement at) {
    final f = defOf(id);
    final (sw, sd) = sizeOf(f, at.rot);
    if (at.gx < 0 || at.gy < 0 || at.gx + sw > Iso.cols || at.gy + sd > Iso.rows) return false;
    final trial = {...placements, id: at};
    // 겹침: 바닥에 까는 러그끼리만 겹칠 수 없고, 러그 위에는 가구를 둘 수 있다.
    final mine = {for (final t in tilesOf(id, at)) t};
    for (final e in placements.entries) {
      if (e.key == id) continue;
      final other = defOf(e.key);
      if (f.solid != other.solid) continue;
      for (final t in tilesOf(e.key)) {
        if (mine.contains(t)) return false;
      }
    }
    return _reachable(trial);
  }

  static bool _reachable(Map<String, Placement> pls) {
    final blocked = _computeBlocked(pls);
    bool free(int x, int y) => Iso.inside(x, y) && !blocked[y * Iso.cols + x];
    final need = <(int, int)>[(windowFeature.standX, windowFeature.standY), (doorFeature.standX, doorFeature.standY)];
    for (final e in pls.entries) {
      final f = defOf(e.key);
      if (f.hotspot == null) continue;
      need.add(standTile(f, e.value));
    }
    for (final (x, y) in need) {
      if (!free(x, y)) return false;
    }
    final start = (doorFeature.standX, doorFeature.standY);
    final seen = <(int, int)>{start};
    final q = Queue<(int, int)>()..add(start);
    while (q.isNotEmpty) {
      final (x, y) = q.removeFirst();
      for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        final n = (x + dx, y + dy);
        if (!free(n.$1, n.$2) || seen.contains(n)) continue;
        seen.add(n);
        q.add(n);
      }
    }
    return need.every(seen.contains);
  }

  bool place(String id, Placement at) {
    if (!canPlace(id, at)) return false;
    placements[id] = at;
    _changed();
    return true;
  }

  /// 산 소품을 빈자리에 놓는다. 이미 있으면 그대로.
  void ensureDecor(String decorId) {
    final id = 'decor:$decorId';
    if (placements.containsKey(id)) return;
    final tries = [
      ...decorHomes,
      for (var y = 0; y < Iso.rows; y++)
        for (var x = 0; x < Iso.cols; x++) (x, y),
    ];
    for (final (x, y) in tries) {
      if (place(id, Placement(x, y, 0))) return;
    }
  }

  /// 가구를 처음 자리(안 되면 빈자리)에 놓는다. 이미 있으면 그대로.
  void ensure(String id) {
    if (placements.containsKey(id)) return;
    final home = defaults[id];
    if (home != null && place(id, home)) return;
    for (final rot in const [0, 1]) {
      for (var y = 0; y < Iso.rows; y++) {
        for (var x = 0; x < Iso.cols; x++) {
          if (place(id, Placement(x, y, rot))) return;
        }
      }
    }
  }

  void remove(String id) {
    if (placements.remove(id) != null) _changed();
  }

  void removeMissingDecor(Iterable<String> owned) {
    placements.removeWhere((k, _) => k.startsWith('decor:') && !owned.contains(k.substring(6)));
    _changed();
  }

  /// 물건 앞에 서서 누르는 곳들 (가구 + 창문 + 현관).
  List<PlanHotspot>? _hotspots;
  List<PlanHotspot> get hotspots => _hotspots ??= _computeHotspots();

  List<PlanHotspot> _computeHotspots() {
    final out = <PlanHotspot>[];
    for (final e in placements.entries) {
      final f = defOf(e.key);
      if (f.hotspot == null) continue;
      final (sx, sy) = standTile(f, e.value);
      out.add(
        PlanHotspot(
          f.hotspot!,
          f.label ?? f.name,
          boundsOf(e.key),
          Iso.center(sx, sy),
          e.key,
          shape: shapeOf(e.key),
          depth: depthOf(e.key),
        ),
      );
    }
    for (final w in [windowFeature, bathFeature, doorFeature]) {
      final a = Iso.p(0, w.gy0, w.z1), b = Iso.p(0, w.gy1, w.z0);
      final shape = Path()
        ..moveTo(Iso.p(0, w.gy0 - .1, w.z0 - 4).dx, Iso.p(0, w.gy0 - .1, w.z0 - 4).dy)
        ..lineTo(Iso.p(0, w.gy1 + .1, w.z0 - 4).dx, Iso.p(0, w.gy1 + .1, w.z0 - 4).dy)
        ..lineTo(Iso.p(0, w.gy1 + .1, w.z1 + 6).dx, Iso.p(0, w.gy1 + .1, w.z1 + 6).dy)
        ..lineTo(Iso.p(0, w.gy0 - .1, w.z1 + 6).dx, Iso.p(0, w.gy0 - .1, w.z1 + 6).dy)
        ..close();
      out.add(
        PlanHotspot(
          w.id,
          w.label,
          Rect.fromLTRB(b.dx, a.dy - 6, a.dx, b.dy + 6),
          Iso.center(w.standX, w.standY),
          null,
          shape: shape,
          depth: -1,
        ),
      );
    }
    return out;
  }

  /// 가구가 화면에서 차지하는 대략의 사각형 (누르는 영역).
  Rect boundsOf(String id) {
    final pl = placements[id]!;
    final f = defOf(id);
    final (sw, sd) = sizeOf(f, pl.rot);
    final x0 = pl.gx.toDouble(), y0 = pl.gy.toDouble(), x1 = x0 + sw, y1 = y0 + sd;
    final left = Iso.p(x0, y1).dx, right = Iso.p(x1, y0).dx;
    final top = Iso.p(x0, y0, f.h).dy, bottom = Iso.p(x1, y1).dy;
    return Rect.fromLTRB(left, top, right, bottom);
  }

  /// 가구 상자의 화면 테두리 (누르는 모양).
  Path shapeOf(String id) {
    final pl = placements[id]!;
    final f = defOf(id);
    final (sw, sd) = sizeOf(f, pl.rot);
    final ins = f.hitInset;
    final x0 = pl.gx + ins, y0 = pl.gy + ins, x1 = pl.gx + sw - ins, y1 = pl.gy + sd - ins;
    final h = f.hitH + 4;
    var pts = [Iso.p(x0, y1), Iso.p(x1, y1), Iso.p(x1, y0), Iso.p(x1, y0, h), Iso.p(x0, y0, h), Iso.p(x0, y1, h)];
    // 옆 가구와 맞닿은 테두리에서 서로 겹치지 않게 조금 안으로 줄인다.
    final mid = pts.reduce((a, b) => a + b) / pts.length.toDouble();
    pts = [for (final q in pts) q + (mid - q) / (mid - q).distance * 3];
    final path = Path()..moveTo(pts[0].dx, pts[0].dy);
    for (final q in pts.skip(1)) {
      path.lineTo(q.dx, q.dy);
    }
    return path..close();
  }

  /// 그리기 순서 기준 (앞쪽 아래 꼭짓점의 깊이).
  double depthOf(String id) {
    final pl = placements[id]!;
    final (sw, sd) = sizeOf(defOf(id), pl.rot);
    return (pl.gx + sw + pl.gy + sd).toDouble();
  }

  Map<String, Object> toJson() => {'v': 2, for (final e in placements.entries) e.key: e.value.toJson()};

  /// 저장된 배치를 불러온다. 빠졌거나 잘못된 가구는 처음 자리로.
  static RoomPlan fromJson(Object? j) {
    final plan = RoomPlan();
    if (j is! Map) return plan;
    final loaded = <String, Placement>{};
    for (final e in j.entries) {
      final id = e.key as String;
      if (!id.startsWith('decor:') && furnitureById(id) == null) continue;
      final pl = Placement.fromJson(e.value);
      if (pl == null) continue;
      final old = oldDefaults[id];
      if (j['v'] == null && old != null && (pl.gx, pl.gy, pl.rot) == old) continue; // 안 옮긴 가구는 새 처음 자리로
      loaded[id] = pl;
    }
    final merged = {...defaults, ...loaded};
    // 불러온 배치가 규칙에 안 맞으면(예전 판 등) 처음 배치로 돌아간다.
    if (!_reachable(merged) || _overlaps(merged)) {
      return RoomPlan()
        ..placements.addAll({
          for (final e in loaded.entries)
            if (e.key.startsWith('decor:')) e.key: e.value,
        })
        .._fixDecor();
    }
    return RoomPlan(merged);
  }

  void _fixDecor() {
    final ids = placements.keys.where((k) => k.startsWith('decor:')).toList();
    for (final id in ids) {
      placements.remove(id);
    }
    _changed();
    for (final id in ids) {
      ensureDecor(id.substring(6));
    }
  }

  static bool _overlaps(Map<String, Placement> pls) {
    final seen = <(int, int, bool)>{};
    for (final e in pls.entries) {
      final f = defOf(e.key);
      final (sw, sd) = sizeOf(f, e.value.rot);
      if (e.value.gx < 0 || e.value.gy < 0 || e.value.gx + sw > Iso.cols || e.value.gy + sd > Iso.rows) return true;
      for (var x = e.value.gx; x < e.value.gx + sw; x++) {
        for (var y = e.value.gy; y < e.value.gy + sd; y++) {
          if (!seen.add((x, y, f.solid))) return true;
        }
      }
    }
    return false;
  }
}

/// 방에서 누를 수 있는 곳.
class PlanHotspot {
  const PlanHotspot(this.id, this.label, this.tap, this.stand, this.furniture, {this.shape, this.depth = 0});
  final Path? shape;
  final double depth;
  final String id;
  final String label;
  final Rect tap;
  final Offset stand;

  /// 어느 가구에 딸린 곳인지 (창문·현관은 null).
  final String? furniture;
}

/// 방 안에서 칸 사이를 걷는 길 (4방향 + 대각선, 모서리 끼임 막기).
List<(int, int)> isoPath(RoomPlan plan, (int, int) from, (int, int) to) {
  if (from == to) return [];
  final cols = Iso.cols;
  int idx((int, int) t) => t.$2 * cols + t.$1;
  bool free(int x, int y) => !plan.isBlocked(x, y);
  final g = <int, double>{idx(from): 0};
  final came = <int, int>{};
  final open = <int>{idx(from)};
  double h(int i) => sqrt(pow(i % cols - to.$1, 2) + pow(i ~/ cols - to.$2, 2));
  var guard = 0;
  while (open.isNotEmpty && guard++ < 2000) {
    var cur = open.first;
    var best = double.infinity;
    for (final i in open) {
      final f = g[i]! + h(i);
      if (f < best) {
        best = f;
        cur = i;
      }
    }
    if (cur == idx(to)) break;
    open.remove(cur);
    final cx = cur % cols, cy = cur ~/ cols;
    for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)]) {
      final nx = cx + dx, ny = cy + dy;
      if (!free(nx, ny)) continue;
      if (dx != 0 && dy != 0 && (!free(cx + dx, cy) || !free(cx, cy + dy))) continue;
      final n = ny * cols + nx;
      final cost = g[cur]! + (dx != 0 && dy != 0 ? 1.414 : 1);
      if (cost < (g[n] ?? double.infinity)) {
        g[n] = cost;
        came[n] = cur;
        open.add(n);
      }
    }
  }
  if (!came.containsKey(idx(to))) return [];
  final out = <(int, int)>[];
  var c = idx(to);
  while (c != idx(from)) {
    out.add((c % cols, c ~/ cols));
    c = came[c]!;
  }
  return out.reversed.toList();
}

/// 가구 [id] 의 자기 좌표(앞이 ly+ 쪽) 한 점을 방 그림 좌표로. 가구가 없으면 null.
Offset? furniturePoint(RoomPlan plan, String id, double lx, double ly, [double z = 0]) {
  final pl = plan.placements[id];
  if (pl == null) return null;
  return pl.rot == 0 ? Iso.p(pl.gx + lx, pl.gy + ly, z) : Iso.p(pl.gx + ly, pl.gy + lx, z);
}

/// 조이스틱으로 [v] 만큼 움직인다. 막히면 비스듬한 두 축을 따라 미끄러진다
/// (벽이 화면에서 비스듬하니, 화면 가로·세로가 아니라 칸 방향으로 미끄러져야 자연스럽다).
Offset slideMove(Offset from, Offset v, bool Function(Offset) ok, {double hw = Iso.hw, double hh = Iso.hh}) {
  if (v == Offset.zero) return from;
  if (ok(from + v)) return from + v;
  final a = Offset(hw, hh) / Offset(hw, hh).distance; // gx 방향
  final b = Offset(-hw, hh) / Offset(-hw, hh).distance; // gy 방향
  Offset? best;
  for (final ax in [a, b]) {
    final along = ax * (v.dx * ax.dx + v.dy * ax.dy);
    if (along.distance < .01) continue;
    if (ok(from + along) && (best == null || along.distance > best.distance)) best = along;
  }
  return best == null ? from : from + best;
}

/// 조이스틱 방향으로 바라보는 쪽.
(bool horizontal, bool positive) facingOf(Offset dir) {
  if (dir.dx.abs() > dir.dy.abs() * .6) return (true, dir.dx > 0);
  return (false, dir.dy > 0);
}

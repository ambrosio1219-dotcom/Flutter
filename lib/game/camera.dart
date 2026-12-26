import 'dart:math';
import 'dart:ui';

import 'iso.dart';
import 'layout.dart';

/// 물건 앞에 섰을 때 다가가는 시점. [center]는 방 좌표, [zoom]은 배율.
class CamView {
  const CamView(this.center, this.zoom);
  final Offset center;
  final double zoom;
}

/// 물건마다 다가가는 배율. 가까이 보는 자리는 그 물건이 지금 놓인 곳이다.
const camZoom = <String, double>{
  'desk': 2.1,
  'window': 2.0,
  'coffee': 2.1,
  'guitar': 2.3,
  'shelf': 1.9,
  'cat': 2.4,
  'bed': 1.8,
  'radio': 2.4,
  'lamp': 2.0,
  'door': 2.0,
  'bath': 2.0,
  'plant': 2.2,
};

/// 물건 [id] 앞의 시점. 물건과 그 앞에 선 사람이 같이 보이게 가운데를 잡는다.
CamView? camViewFor(String id) {
  final h = hotspotById(id);
  final z = camZoom[id];
  if (h == null || z == null) return null;
  final c = Offset.lerp(h.tap.center, h.stand + const Offset(0, -20), .35)!;
  return CamView(c, z);
}

/// 지금 시점. 목표로 부드럽게 다가간다.
class Camera {
  Offset center = const Offset(RoomLayout.width / 2, RoomLayout.height / 2);
  double zoom = 1;

  /// 다가갈 물건 id. null이면 방 전체.
  String? focus;

  /// 시점 전환을 쓰는지 (설정).
  bool enabled = true;

  /// 평소에는 사람을 따라가며 조금 가까이 본다. [follow]는 사람 발밑.
  Offset follow = const Offset(RoomLayout.width / 2, RoomLayout.height / 2);
  static const double baseZoom = 1.35;

  /// 방 전체를 보여 줄지 (가구 옮기기).
  bool overview = false;

  CamView get target {
    final v = focus == null || !enabled ? null : camViewFor(focus!);
    if (v != null) return v;
    if (overview) return CamView(Iso.bounds.center, overviewZoom);
    return CamView(follow + const Offset(0, -24), baseZoom);
  }

  /// 시점이 거의 목표에 닿았는지.
  bool get settled {
    final t = target;
    return (zoom - t.zoom).abs() < .02 && (center - t.center).distance < 1.5;
  }

  void update(double dt) {
    final t = target;
    // 지수 감쇠로 부드럽게. 0.6초쯤이면 거의 닿는다.
    final k = 1 - exp(-dt * 5.2);
    zoom += (t.zoom - zoom) * k;
    center = Offset.lerp(center, t.center, k)!;
    if ((zoom - t.zoom).abs() < .001) zoom = t.zoom;
  }

  /// 바로 목표 시점으로 옮긴다 (불러오기, 시험).
  void snap() {
    final t = target;
    zoom = t.zoom;
    center = t.center;
  }

  /// 가구 꾸밀 때 방 전체가 한눈에 들어오는 배율.
  static double get overviewZoom => min(1.0, RoomLayout.width / (Iso.bounds.width + 16));

  /// 화면에 보이는 방의 영역. 방 밖이 보이지 않게 가장자리에서 멈춘다.
  Rect get visible {
    final w = RoomLayout.width / zoom, h = RoomLayout.height / zoom;
    // 방 밖의 빈 곳이 너무 보이지 않게, 방(조금 여유를 둔) 안에서 멈춘다. 방보다 넓게 보이면 가운데로.
    final area = Iso.bounds.inflate(18);
    double fit(double c, double size, double lo, double hi) {
      if (size >= hi - lo) return (lo + hi) / 2 - size / 2;
      return (c - size / 2).clamp(lo, hi - size);
    }

    return Rect.fromLTWH(fit(center.dx, w, area.left, area.right), fit(center.dy, h, area.top, area.bottom), w, h);
  }

  /// 방 좌표 → 화면(360x720 가상) 좌표.
  Offset toScreen(Offset room) {
    final v = visible;
    return (room - v.topLeft) * zoom;
  }

  Rect rectToScreen(Rect room) => Rect.fromPoints(toScreen(room.topLeft), toScreen(room.bottomRight));

  /// 화면 좌표 → 방 좌표.
  Offset toRoom(Offset screen) => visible.topLeft + screen / zoom;

  /// 얼마나 다가갔는지 0~1 (가장자리 어둡게 하기에 쓴다).
  double get closeness => ((zoom - baseZoom) / .6).clamp(0.0, 1.0);
}

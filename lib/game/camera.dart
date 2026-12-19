import 'dart:math';
import 'dart:ui';

import 'layout.dart';

/// 물건 앞에 섰을 때 다가가는 시점. [center]는 방 좌표, [zoom]은 배율.
class CamView {
  const CamView(this.center, this.zoom);
  final Offset center;
  final double zoom;
}

/// 물건마다 보기 좋은 시점. 화면이 세로로 길어서 위아래 여유를 넉넉히 둔다.
const camViews = <String, CamView>{
  'desk': CamView(Offset(112, 236), 1.75),
  'window': CamView(Offset(108, 150), 1.8),
  'coffee': CamView(Offset(292, 232), 1.75),
  'guitar': CamView(Offset(214, 262), 1.8),
  'shelf': CamView(Offset(292, 150), 1.7),
  'cat': CamView(Offset(200, 440), 1.9),
  'bed': CamView(Offset(92, 612), 1.6),
  'radio': CamView(Offset(306, 446), 1.85),
  'lamp': CamView(Offset(318, 372), 1.6),
  'door': CamView(Offset(266, 640), 1.6),
  'plant': CamView(Offset(304, 600), 1.7),
};

/// 지금 시점. 목표로 부드럽게 다가간다.
class Camera {
  Offset center = const Offset(RoomLayout.width / 2, RoomLayout.height / 2);
  double zoom = 1;

  /// 다가갈 물건 id. null이면 방 전체.
  String? focus;

  /// 시점 전환을 쓰는지 (설정).
  bool enabled = true;

  CamView get target {
    final v = focus == null || !enabled ? null : camViews[focus];
    return v ?? const CamView(Offset(RoomLayout.width / 2, RoomLayout.height / 2), 1);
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

  /// 화면에 보이는 방의 영역. 방 밖이 보이지 않게 가장자리에서 멈춘다.
  Rect get visible {
    final w = RoomLayout.width / zoom, h = RoomLayout.height / zoom;
    final left = (center.dx - w / 2).clamp(0.0, RoomLayout.width - w);
    final top = (center.dy - h / 2).clamp(0.0, RoomLayout.height - h);
    return Rect.fromLTWH(left, top, w, h);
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
  double get closeness => ((zoom - 1) / .8).clamp(0.0, 1.0);
}

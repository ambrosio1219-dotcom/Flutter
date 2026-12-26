import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/game/iso.dart';
import 'package:dev_life/game/layout.dart';

void main() {
  test('처음 배치는 규칙에 맞고, 모든 물건 앞까지 걸어갈 수 있다', () {
    final plan = RoomPlan();
    for (final e in plan.placements.entries) {
      expect(plan.canPlace(e.key, e.value), isTrue, reason: e.key);
    }
    expect(plan.hotspots.map((h) => h.id).toSet(), containsAll(['desk', 'bed', 'window', 'door', 'cat', 'guitar']));
  });

  test('칸 좌표와 화면 좌표는 서로 되돌아간다', () {
    for (final (x, y) in const [(0, 0), (3, 5), (7, 7)]) {
      expect(Iso.tileAt(Iso.center(x, y)), (x, y));
    }
  });

  test('가구는 다른 가구와 겹치거나 현관 길을 막는 자리에 못 둔다', () {
    final plan = RoomPlan();
    expect(plan.place('plant', const Placement(1, 0, 0)), isFalse, reason: '책상과 겹침');
    expect(plan.place('plant', const Placement(0, 8, 0)), isFalse, reason: '현관 앞자리');
    expect(plan.place('plant', const Placement(-1, 3, 0)), isFalse, reason: '방 밖');
    expect(plan.place('plant', const Placement(5, 2, 0)), isTrue);
    expect(plan.placements['plant'], const Placement(5, 2, 0));
  });

  test('러그 위에는 가구를 둘 수 있다', () {
    final plan = RoomPlan();
    final rug = plan.placements['rug']!;
    expect(plan.place('plant', Placement(rug.gx + 2, rug.gy, 0)), isTrue);
  });

  test('가구를 돌리면 차지하는 칸이 바뀐다', () {
    final plan = RoomPlan();
    expect(plan.place('radio', const Placement(7, 3, 0)), isTrue);
    final before = plan.tilesOf('bed').toSet();
    final bed = plan.placements['bed']!;
    plan.placements['bed'] = bed.turned();
    final after = plan.tilesOf('bed').toSet();
    expect(after, isNot(before));
    expect(after.length, before.length);
  });

  test('저장한 배치를 그대로 불러오고, 망가진 배치는 처음 배치로 돌아간다', () {
    final plan = RoomPlan()..place('plant', const Placement(5, 2, 0));
    plan.ensureDecor('beanbag');
    final back = RoomPlan.fromJson(plan.toJson());
    expect(back.placements, plan.placements);
    final broken = RoomPlan.fromJson({
      'desk': [0, 8, 0], // 현관을 막음
      'decor:books': [2, 2, 0],
    });
    expect(broken.placements['desk'], RoomPlan.defaults['desk']);
    expect(broken.placements.containsKey('decor:books'), isTrue);
    expect(RoomPlan.fromJson('예전 저장').placements, RoomPlan.defaults);
  });

  test('길찾기는 가구를 돌아간다', () {
    final plan = RoomPlan();
    final path = isoPath(plan, (0, 6), (6, 1));
    expect(path.last, (6, 1));
    for (final (x, y) in path) {
      expect(plan.isBlocked(x, y), isFalse);
    }
  });

  test('예전 8칸 방 저장: 안 옮긴 가구는 넓은 방의 새 자리로, 옮긴 가구는 그대로', () {
    final old = RoomPlan.fromJson({
      'desk': [1, 0, 0],
      'bed': [3, 6, 1],
      'plant': [2, 1, 0], // 직접 옮긴 자리
    });
    expect(old.placements['bed'], RoomPlan.defaults['bed']);
    expect(old.placements['plant'], const Placement(2, 1, 0));
  });

  test('바닥 빈 칸 가운데를 누르면 그 칸으로 걷고, 가구는 그림 위를 눌러야 눌린다', () {
    final plan = RoomPlan();
    RoomLayout.setPlan(plan);
    var floorTaps = 0, stolen = 0;
    for (var y = 0; y < Iso.rows; y++) {
      for (var x = 0; x < Iso.cols; x++) {
        if (plan.isBlocked(x, y)) continue;
        floorTaps++;
        if (hotspotAt(Iso.center(x, y)) != null) stolen++;
      }
    }
    // 키 큰 가구 바로 뒤 몇 칸만 가려진다
    expect(stolen, lessThanOrEqualTo(floorTaps ~/ 10));
    // 가는 물건(스탠드) 옆 바닥은 스탠드로 안 간다
    final lamp = plan.placements['lamp']!;
    expect(hotspotAt(Iso.center(lamp.gx, lamp.gy + 1))?.id, isNot('lamp'));
    // 물건 그림 위를 누르면 그 물건
    expect(hotspotAt(Iso.p(lamp.gx + .5, lamp.gy + .5, 40))?.id, 'lamp');
  });
}

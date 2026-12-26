import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/game/camera.dart';
import 'package:dev_life/game/iso.dart';
import 'package:dev_life/game/layout.dart';
import 'package:dev_life/game/world.dart';
import 'package:dev_life/model/settings.dart';

void main() {
  test('모든 물건에 다가가는 시점이 있고, 그 물건과 서는 자리가 화면 안에 보인다', () {
    for (final h in hotspots) {
      expect(camViewFor(h.id), isNotNull, reason: h.id);
      final cam = Camera()..focus = h.id;
      cam.snap();
      final v = cam.visible;
      final area = Iso.bounds.inflate(18.001);
      expect(v.left, greaterThanOrEqualTo(area.left));
      expect(v.right, lessThanOrEqualTo(area.right));
      expect(v.contains(h.tap.center), isTrue, reason: '${h.id} 물건이 화면 밖');
      expect(v.contains(h.stand), isTrue, reason: '${h.id} 서는 자리가 화면 밖');
      // 다가간 화면에서도 바닥 한 곳은 눌러서 돌아올 수 있어야 한다
      expect(v.overlaps(Iso.bounds), isTrue, reason: h.id);
    }
  });

  test('화면 좌표와 방 좌표는 서로 되돌아간다', () {
    final cam = Camera()..focus = 'desk';
    cam.snap();
    const room = Offset(120, 250);
    final back = cam.toRoom(cam.toScreen(room));
    expect((back - room).distance, lessThan(1e-6));
  });

  test('시점은 목표로 부드럽게 다가가고, 끄면 방 전체로 돌아온다', () {
    final cam = Camera()..focus = 'window';
    cam.update(.1);
    expect(cam.zoom, greaterThan(1));
    expect(cam.zoom, lessThan(camZoom['window']!));
    for (var i = 0; i < 40; i++) {
      cam.update(.05);
    }
    expect(cam.settled, isTrue);
    cam.enabled = false;
    for (var i = 0; i < 40; i++) {
      cam.update(.05);
    }
    expect(cam.zoom, closeTo(Camera.baseZoom, .01));
  });

  test('다른 곳으로 걸어가면 시점이 풀린다', () {
    final w = World();
    w.cam.focus = 'cat';
    w.walkTo(Iso.center(5, 6));
    expect(w.cam.focus, isNull);
  });

  test('화살표는 늘 은은하게 보이고, 가까이 가면 또렷해진다', () {
    final w = World()..showMarkers = true;
    final desk = hotspotById('desk')!;
    w.player = Iso.center(6, 7);
    final far = w.markerAlpha(desk);
    expect(far, greaterThan(.2));
    expect(far, lessThan(.6));
    w.player = desk.stand + const Offset(10, 0);
    expect(w.markerAlpha(desk), greaterThan(.9));
    // "움직일 때만"이면 멀리 서 있을 땐 안 보인다
    w.arrowsAlways = false;
    w.player = Iso.center(6, 7);
    expect(w.markerAlpha(desk), 0);
    w.movedGlow = 1.6;
    expect(w.markerAlpha(desk), greaterThan(.6));
  });

  test('창문 낙서는 유리 안에만 그려지고, 마치면 김과 함께 사라진다', () {
    final w = World();
    w.startDoodle();
    final g = RoomLayout.windowGlass;
    w.doodleAt(g.center - const Offset(8, 0), newStroke: true);
    w.doodleAt(g.center + const Offset(8, 0));
    w.doodleAt(const Offset(300, 600)); // 유리 밖
    expect(w.strokes.single.length, greaterThan(5));
    // 유리 안의 비율 좌표로 저장된다
    expect(w.strokes.single.every((p) => p.dx >= 0 && p.dx <= 1 && p.dy >= 0 && p.dy <= 1), isTrue);
    w.doodling = false;
    for (var i = 0; i < 300; i++) {
      w.update(.1);
    }
    expect(w.fog, 0);
    expect(w.strokes, isEmpty);
  });

  test('눈높이 장면은 천천히 나타나고, 나오면 사라진다', () {
    final w = World();
    w.enterPov('cat');
    expect(w.inPov, isTrue);
    for (var i = 0; i < 20; i++) {
      w.update(.05);
    }
    expect(w.povAlpha, 1);
    w.exitPov();
    for (var i = 0; i < 20; i++) {
      w.update(.05);
    }
    expect(w.povAlpha, 0);
    expect(w.povScene, isNull);
  });

  test('설정은 저장했다가 그대로 불러온다', () {
    final s = Settings()
      ..sfx = .35
      ..music = false
      ..rain = 0
      ..closeUp = false
      ..arrowsAlways = false
      ..daySpeed = 1.5;
    final r = Settings.decode(s.encode());
    expect(r.sfx, .35);
    expect(r.music, isFalse);
    expect(r.rain, 0);
    expect(r.closeUp, isFalse);
    expect(r.arrowsAlways, isFalse);
    expect(r.daySpeed, 1.5);
    expect(Settings.decode('망가진 값').sfx, Settings().sfx);
  });

  test('가구 꾸밀 때는 넓어진 방 전체가 한 화면에 들어온다', () {
    final cam = Camera()..overview = true;
    cam.snap();
    final v = cam.visible;
    expect(v.left, lessThanOrEqualTo(Iso.bounds.left));
    expect(v.right, greaterThanOrEqualTo(Iso.bounds.right));
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/game/people.dart';
import 'package:dev_life/game/town.dart';

void main() {
  test('동네의 모든 건물 문과 벤치까지 걸어갈 수 있다', () {
    for (final s in townSpots()) {
      final w = TownWalk();
      w.walkTo(s.stand, spot: s.id);
      for (var i = 0; i < 2000 && w.walking; i++) {
        w.update(.05);
      }
      expect(w.arrivedAt, s.id, reason: s.id);
      expect((w.player - s.stand).distance, lessThan(1), reason: s.id);
    }
  });

  test('건물이 차지한 칸은 못 지나가고, 문 앞 칸은 비어 있다', () {
    for (final b in buildings) {
      expect(townBlocked(b.gx, b.gy), isTrue, reason: b.id);
      final (dx, dy) = b.door;
      expect(townBlocked(dx, dy), isFalse, reason: '${b.id} 문 앞');
      if (b.place != null) expect(places.any((p) => p.id == b.place), isTrue, reason: b.id);
    }
    expect(places.any((p) => p.id == 'park'), isTrue);
  });

  test('화면 좌표와 동네 좌표는 서로 되돌아간다', () {
    final w = TownWalk();
    final at = Town.center(6, 9);
    expect((w.toTown(w.toScreen(at)) - at).distance, lessThan(1e-6));
    expect(Town.tileAt(Town.center(10, 3)), (10, 3));
  });

  test('조이스틱으로 동네를 걷고, 건물 벽은 뚫고 지나가지 않는다', () {
    final w = TownWalk();
    final start = w.player;
    w.stick = const Offset(1, 0);
    var walked = 0.0;
    for (var i = 0; i < 300; i++) {
      walked += w.update(1 / 30);
    }
    expect(walked, greaterThan(20));
    expect(w.player, isNot(start));
    final (x, y) = Town.tileAt(w.player);
    expect(townBlocked(x, y), isFalse);
    w.stick = Offset.zero;
    w.update(.1);
    expect(w.steering, isFalse);
  });
}

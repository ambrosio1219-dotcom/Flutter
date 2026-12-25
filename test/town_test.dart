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
}

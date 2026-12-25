import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/game/decor.dart';
import 'package:dev_life/game/iso.dart';
import 'package:dev_life/game/layout.dart';
import 'package:dev_life/model/progress.dart';

void main() {
  test('진행 상황을 저장하고 다시 읽는다', () {
    final p = Progress()
      ..day = 3
      ..money = 42
      ..condition = 55
      ..sideProject = 2
      ..inspire = 2
      ..seenIntro = true;
    p.addStat(Stat.back, 7);
    p.solved.add('sql_join');
    p.learned.add('sql_join');
    p.wrong['bug_index'] = 2;
    final q = Progress.decode(p.encode());
    expect(q.day, 3);
    expect(q.money, 42);
    expect(q.condition, 55);
    expect(q.stats[Stat.back], 7);
    expect(q.solved, contains('sql_join'));
    expect(q.wrong['bug_index'], 2);
    expect(q.sideProject, 2);
    expect(q.seenIntro, isTrue);
  });

  test('깨진 저장 데이터는 새 게임으로', () {
    expect(Progress.decode('{oops').day, 1);
    expect(Progress.decode(null).day, 1);
  });

  test('새 하루와 컨디션', () {
    final p = Progress()..condition = 20;
    p.newDay(slept: true);
    expect(p.day, 2);
    expect(p.minute, DayClock.startMinute);
    expect(p.condition, greaterThanOrEqualTo(70));
    p.changeCondition(500);
    expect(p.condition, 100);
    p.changeCondition(-500);
    expect(p.condition, 0);
    expect(p.focusBonus, .5);
  });

  test('경력은 성장 점수를 따라 오른다', () {
    final p = Progress();
    expect(p.career.title, careers.first.title);
    p.addStat(Stat.algo, careers[1].need);
    expect(p.career.title, careers[1].title);
  });

  test('앱을 닫아 둔 동안 수입은 8시간까지', () {
    final p = Progress()
      ..lastSeenMs = 1
      ..sideProject = 1;
    expect(p.idleIncome(1 + 3600000), 6);
    expect(p.idleIncome(1 + 3600000 * 30), 48);
    p.sideProject = 0;
    expect(p.idleIncome(1 + 3600000), 0);
  });

  test('시계 글씨', () {
    expect(DayClock.format(8 * 60), contains('8'));
    expect(DayClock.daylight(13 * 60), greaterThan(DayClock.daylight(23 * 60)));
  });

  test('방의 모든 물건까지 걸어갈 수 있다', () {
    RoomLayout.setPlan(RoomPlan());
    final start = Iso.center(3, 5);
    expect(RoomLayout.walkable(start.dx, start.dy), isTrue);
    for (final h in hotspots) {
      final path = PathFinder.find(start, h.stand);
      expect(path, isNotEmpty, reason: h.id);
      expect(path.last, h.stand, reason: h.id);
      expect(RoomLayout.walkable(h.stand.dx, h.stand.dy), isTrue, reason: '${h.id} 서는 자리');
    }
  });

  test('소품은 빈 칸에 놓이고, 저장하면 가구 배치가 남는다', () {
    final plan = RoomPlan();
    for (final d in decorItems) {
      if (d.wall) continue;
      plan.ensureDecor(d.id);
      expect(plan.placements.containsKey('decor:${d.id}'), isTrue, reason: d.id);
    }
    final p = Progress()..furni = plan.toJson();
    final back = RoomPlan.fromJson(Progress.decode(p.encode()).furni);
    expect(back.placements, plan.placements);
  });

  test('소품을 다 놓아도 모든 물건까지 걸어갈 수 있다', () {
    final plan = RoomPlan();
    for (final d in decorItems) {
      if (!d.wall) plan.ensureDecor(d.id);
    }
    RoomLayout.setPlan(plan);
    addTearDown(() => RoomLayout.setPlan(RoomPlan()));
    for (final h in hotspots) {
      final path = PathFinder.find(Iso.center(doorFeature.standX, doorFeature.standY), h.stand);
      expect(path.last, h.stand, reason: h.id);
      for (final pt in path) {
        expect(RoomLayout.walkable(pt.dx, pt.dy), isTrue, reason: '${h.id} $pt');
      }
    }
  });
}

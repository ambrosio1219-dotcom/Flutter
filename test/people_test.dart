import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/game/career_path.dart';
import 'package:dev_life/game/economy.dart';
import 'package:dev_life/game/life.dart';
import 'package:dev_life/game/people.dart';
import 'package:dev_life/game/town.dart';
import 'package:dev_life/model/progress.dart';

void main() {
  test('조사: 받침에 맞게 붙는다', () {
    expect(jo('서연', '과', '와'), '서연과');
    expect(jo('준호', '과', '와'), '준호와');
    expect(jo('태민', '이', '가'), '태민이');
    expect(jo('하나', '을', '를'), '하나를');
  });

  group('이어지는 관계', () {
    test('학교에서 동기를 차례로 만난다', () {
      final p = Progress();
      expect(metPeers(p), isEmpty);
      expect(hasMet(p, 'minji'), isTrue);
      expect(nextStranger(p)!.id, 'junho');
      expect(meet(p, 'junho'), isTrue);
      expect(meet(p, 'junho'), isFalse);
      expect(bondOf(p, 'junho'), 10);
      expect(nextStranger(p)!.id, 'seoyeon');
    });

    test('문턱을 넘으면 이야기가 한 번만 열리고 효과가 생긴다', () {
      final p = Progress();
      meet(p, 'junho');
      final back = p.stats[Stat.back]!;
      final b1 = addBond(p, 'junho', 5); // 15
      expect(b1.map((b) => b.key), ['junho:1']);
      expect(p.stats[Stat.back], back + 1);
      expect(addBond(p, 'junho', 1), isEmpty);
      final many = addBond(p, 'junho', 80); // 96: 2,3,4 단계
      expect(many.map((b) => b.step), [2, 3, 4]);
      expect(p.flags, contains('junho_cofounder'));
      expect(bondLabel(p, 'junho'), '둘도 없는 사이');
      // 떨어졌다가 다시 올라도 같은 이야기는 다시 안 나온다.
      addBond(p, 'junho', -90);
      expect(addBond(p, 'junho', 90), isEmpty);
    });

    test('민지 선배 3단계 이야기가 회사를 연다', () {
      final p = Progress();
      expect(officeOpen(p), isFalse);
      expect(placeUnlocked(p, 'office'), isFalse);
      addBond(p, 'minji', 50);
      expect(p.flags, contains('referral'));
      expect(placeUnlocked(p, 'office'), isTrue);
    });

    test('모든 사람의 모든 이야기가 있고 실행된다', () {
      for (final x in people) {
        for (var s = 1; s <= 4; s++) {
          final b = storyFor(x.id, s);
          expect(b, isNotNull, reason: '${x.id}:$s');
          final p = Progress()..apps.clear();
          b!.apply(p);
          expect(b.text, isNotEmpty);
          expect(b.gift, isNotEmpty);
        }
      }
    });

    test('대화는 하루 한 번만 친해진다', () {
      final p = Progress()..day = 4;
      meet(p, 'taemin');
      final (t1, _) = talk(p, 'taemin', 0, Random(1));
      expect(t1, isNotEmpty);
      final after = bondOf(p, 'taemin');
      expect(after, greaterThan(10));
      talk(p, 'taemin', 1, Random(2));
      expect(bondOf(p, 'taemin'), after);
      p.day++;
      talk(p, 'taemin', 2, Random(3));
      expect(bondOf(p, 'taemin'), greaterThan(after));
      for (final x in people) {
        for (var i = 0; i < talkTopics.length; i++) {
          expect(talk(Progress(), x.id, i, Random(i)).$1, isNotEmpty);
        }
      }
    });
  });

  group('팀 프로젝트', () {
    Progress withPeers() {
      final p = Progress()..day = 5;
      for (final x in peers) {
        meet(p, x.id);
      }
      return p;
    }

    test('동기를 만나야 팀을 꾸릴 수 있다', () {
      expect(canStartTeam(Progress()), isFalse);
      expect(canStartTeam(withPeers()), isTrue);
    });

    test('하루하루 진행되고 발표 날에 결과가 난다', () {
      final p = withPeers();
      startTeam(p, 'class', Role.plan, {'junho': Role.dev, 'hana': Role.test, 'seoyeon': Role.design});
      expect(canStartTeam(p), isFalse);
      expect(teamDaysLeft(p), 6);
      expect(teamDay(p, Random(1)), isNull); // 시작한 날은 아직
      final r = Random(7);
      while (!teamDue(p)) {
        p.day++;
        expect(teamDay(p, r), isNotNull);
      }
      expect(p.team!.points, greaterThan(40));
      expect(teamWorkHour(p), greaterThan(0));
      final (msg, _) = teamMeeting(p);
      expect(msg, contains('회의'));
      expect(teamMeeting(p).$1, contains('이미'));
      final coins = p.money;
      final (result, _) = finishTeam(p);
      expect(result, contains('결과'));
      expect(p.team, isNull);
      expect(p.teamResults, hasLength(1));
      expect(p.money, greaterThan(coins));
      expect(checkAchievements(p).map((a) => a.id), contains('team1'));
    });

    test('개발자가 없으면 느리고, 성실한 팀이 등급이 좋다', () {
      int run(Map<String, Role> m, Role me) {
        final p = withPeers();
        startTeam(p, 'class', me, m);
        final r = Random(3);
        for (var d = 0; d < 6; d++) {
          p.day++;
          teamDay(p, r);
        }
        return p.team!.points;
      }

      final good = run({'junho': Role.dev, 'hana': Role.test}, Role.plan);
      final bad = run({'taemin': Role.test, 'seoyeon': Role.plan}, Role.design);
      expect(good, greaterThan(bad));
    });

    test('등급 계산', () {
      final p = withPeers();
      startTeam(p, 'jam', Role.dev, {'junho': Role.test});
      p.team!.points = 90;
      p.team!.quality = 20;
      expect(gradeOf(p.team!), 'A');
      p.team!.points = 5;
      p.team!.quality = -5;
      expect(gradeOf(p.team!), 'D');
    });
  });

  group('집 밖으로', () {
    test('장소마다 여는 시간이 있다', () {
      final school = placeById('school');
      expect(placeOpenAt(school, 8 * 60), isFalse);
      expect(placeOpenAt(school, 10 * 60), isTrue);
      expect(placeOpenAt(school, 18 * 60), isFalse);
    });

    test('모든 장소의 모든 할 일이 실행된다', () {
      for (final pl in places) {
        for (final a in pl.actions) {
          final p = Progress()
            ..money = 100
            ..day = 6
            ..guitar = 'f_guitar'
            ..guitarXp = 100
            ..sickDays = 1;
          if (a.id == 'teammeet') {
            meet(p, 'junho');
            startTeam(p, 'jam', Role.dev, {'junho': Role.test});
          }
          expect(a.when?.call(p) ?? true, isTrue, reason: '${pl.id}/${a.id}');
          final (text, _) = a.apply(p, Random(2));
          expect(text, isNotEmpty, reason: '${pl.id}/${a.id}');
          expect(p.money, greaterThanOrEqualTo(0));
          expect(p.condition, inInclusiveRange(0, 100));
        }
      }
    });

    test('구역은 조건을 채우면 열리고, 한 번 열리면 계속 열려 있다', () {
      final p = Progress()..money = 10;
      expect(zoneOpen(p, 'home'), isTrue);
      expect(zoneOpen(p, 'campus'), isFalse);
      p.money = 60;
      expect(zoneOpen(p, 'campus'), isTrue);
      p.money = 0;
      expect(zoneOpen(p, 'campus'), isTrue);
      expect(zoneOpen(p, 'downtown'), isFalse);
      p.guitarXp = 30;
      expect(zoneOpen(p, 'downtown'), isTrue);
      expect(zoneOpen(p, 'itpark'), isFalse);
      busHere = 'campus';
      final bus = placeById('bus');
      expect(bus.actions.firstWhere((a) => a.id == 'campus').when!(p), isFalse);
      expect(bus.actions.firstWhere((a) => a.id == 'home').when!(p), isTrue);
      expect(bus.actions.firstWhere((a) => a.id == 'itpark').why!(p), contains('신입'));
      busHere = 'home';
    });

    test('구역마다 건물이 장소와 이어지고, 실내 지도가 만들어진다', () {
      for (final d in districts) {
        for (final b in d.buildings) {
          if (b.place == null || b.place == 'home') continue;
          final pl = placeById(b.place!);
          expect(pl.id, b.place, reason: '${d.id}/${b.id}');
          final room = interiorFor(pl.id, pl.name, [for (final a in pl.actions) (a.id, a.label)]);
          expect(room.indoor, isTrue);
          expect(room.buildings, hasLength(pl.actions.length));
          for (final prop in room.buildings) {
            final (x, y) = prop.door;
            expect(x >= 0 && y >= 0 && x < room.cols && y < room.rows, isTrue, reason: '${pl.id}/${prop.id}');
          }
        }
      }
    });

    test('카페는 돈이 없으면 못 쓰고, 선배는 사흘에 한 번 온다', () {
      final p = Progress()..money = 0;
      final focus = placeById('cafe').actions.firstWhere((a) => a.id == 'focus');
      expect(focus.apply(p, Random(1)).$1, contains('6코인'));
      expect(p.money, 0);
      final m = placeById('cafe').actions.firstWhere((a) => a.id == 'minji');
      expect(m.when!(Progress()..day = 3), isTrue);
      expect(m.when!(Progress()..day = 4), isFalse);
    });

    test('학교에서 네 번 만나면 동기를 다 만난다', () {
      final p = Progress();
      final meetA = placeById('school').actions.firstWhere((a) => a.id == 'meet');
      for (var i = 0; i < 5; i++) {
        meetA.apply(p, Random(i));
      }
      expect(metPeers(p), hasLength(4));
      expect(checkAchievements(p).map((a) => a.id), contains('friend1'));
    });
  });

  test('저장: 관계·팀·장소 기록이 남고, 옛 저장 파일도 열린다', () {
    final p = Progress()..day = 8;
    meet(p, 'seoyeon');
    addBond(p, 'seoyeon', 30);
    p.talkedDay['seoyeon'] = 8;
    startTeam(p, 'contest', Role.dev, {'seoyeon': Role.design});
    p.team!.points = 33;
    p.teamResults.add('jam:B');
    p.count('cafe', 3);
    final q = Progress.decode(p.encode());
    expect(q.bonds['seoyeon'], bondOf(p, 'seoyeon'));
    expect(q.stories, p.stories);
    expect(q.talkedDay['seoyeon'], 8);
    expect(q.team!.kind, 'contest');
    expect(q.team!.points, 33);
    expect(q.team!.members, {'seoyeon': 'design'});
    expect(q.teamResults, ['jam:B']);
    expect(q.counts['cafe'], 3);

    final old = Progress.decode('{"day":12,"money":40}');
    expect(old.bonds, isEmpty);
    expect(old.team, isNull);
    expect(bondOf(old, 'minji'), 12);
  });

  test('엔딩: 사람들과의 이야기가 길을 바꾼다', () {
    final p = Progress()..day = 48;
    p.addStat(Stat.team, 15);
    expect(pickPath(p, DevPath.startup), isTrue);
    for (final x in ['junho', 'seoyeon']) {
      meet(p, x);
      addBond(p, x, 60);
    }
    p.teamResults.addAll(['jam:A', 'class:B']);
    expect(endingFor(p).id, 'friends_company');

    final q = Progress()..day = 48;
    q.addStat(Stat.back, 35);
    expect(pickPath(q, DevPath.backend), isTrue);
    addBond(q, 'minji', 80);
    expect(endingFor(q).id, 'minji_team');

    final r = Progress()..day = 48;
    for (final x in ['junho', 'seoyeon', 'hana']) {
      meet(r, x);
      addBond(r, x, 55);
    }
    expect(endingFor(r).id, 'good_people');
  });
}

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/game/life.dart';
import 'package:dev_life/game/my_app_sim.dart';
import 'package:dev_life/model/progress.dart';

void main() {
  test('달력: 48일이 한 해, 계절과 행사', () {
    expect(yearOf(1), 1);
    expect(yearOf(48), 1);
    expect(yearOf(49), 2);
    expect(dayInYear(49), 1);
    expect(seasonOf(13), '여름방학');
    expect(calendarToday(17)!.eventId, 'hackathon');
    expect(calendarToday(17 + 48)!.eventId, 'hackathon');
    expect(upcoming(1).first.$1.title, '1학기 중간고사');
    for (final c in calendar) {
      expect(eventById(c.eventId), isNotNull, reason: c.eventId);
    }
  });

  test('모든 사건의 모든 선택지가 실행된다', () {
    for (final e in lifeEvents) {
      for (var i = 0; i < e.choices.length; i++) {
        final p = Progress()
          ..money = 200
          ..day = 10;
        p.addStat(Stat.back, 15);
        final a = startApp(p, ideaChoices(p).first)..progress = 100;
        launch(p, a);
        a.users = 200;
        expect(e.body(p), isNotEmpty);
        final (text, minutes) = e.choices[i].apply(p, Random(i));
        expect(text, isNotEmpty, reason: '${e.id}/$i');
        expect(minutes, greaterThanOrEqualTo(0));
        expect(p.mental, inInclusiveRange(0, 100));
        expect(p.money, greaterThanOrEqualTo(0));
      }
    }
  });

  test('아침 사건: 행사 날엔 행사, 처음 이틀은 조용', () {
    final p = Progress()..day = 6;
    expect(morningEvent(p, Random(1))!.id, 'midterm');
    p.day = 2;
    expect(morningEvent(p, Random(1)), isNull);
    p
      ..day = 8
      ..mental = 20;
    expect(morningEvent(p, Random(1))!.id, 'worry');
  });

  test('밤새면 다음 날 지치고, 멘탈이 바닥나면 번아웃', () {
    final p = Progress()..allNightTonight = true;
    final m = p.mental;
    p.newDay(slept: false);
    expect(p.allNighters, 1);
    expect(p.condition, lessThanOrEqualTo(40));
    expect(p.mental, lessThan(m));
    expect(p.allNightTonight, isFalse);
    p.mental = 20;
    p.allNightTonight = true;
    p.newDay(slept: false);
    expect(p.burnedOut, isTrue);
    expect(p.burnouts, 1);
    expect(p.focusBonus, lessThan(1));
  });

  test('엔딩: 진로와 결과에 따라 달라진다', () {
    expect(endingFor(Progress()).id, 'wander');
    final b = Progress()..path = 'backend';
    expect(endingFor(b).id, 'one_more');
    b.flags.add('job_big');
    expect(endingFor(b).id, 'backend_big');
    final s = Progress()..path = 'startup';
    final a = startApp(s, ideaChoices(s).first)..progress = 100;
    launch(s, a);
    a.users = 2000;
    expect(endingFor(s).id, 'startup_win');
    final tired = Progress()
      ..burnouts = 3
      ..mental = 10;
    expect(endingFor(tired).id, 'rest');
    final p = Progress()..day = 48;
    expect(yearEndsTonight(p), isTrue);
    recordEnding(p);
    expect(p.endings.single, '1:wander');
  });

  test('2단계 기록이 저장되고, 예전 세이브는 기본값으로 읽힌다', () {
    final p = Progress()
      ..mental = 33
      ..burnouts = 2
      ..allNighters = 4
      ..allNightTonight = true;
    p.flags.add('job_small');
    p.endings.add('1:wander');
    rememberEvent(p, 'noise');
    final q = Progress.fromJson(p.toJson());
    expect(q.mental, 33);
    expect(q.burnouts, 2);
    expect(q.allNighters, 4);
    expect(q.allNightTonight, isTrue);
    expect(q.flags, contains('job_small'));
    expect(q.endings, ['1:wander']);
    expect(q.pastEvents, ['noise']);
    final old = Map<String, dynamic>.from(p.toJson())
      ..remove('mental')
      ..remove('flags');
    final o = Progress.fromJson(old);
    expect(o.mental, 70);
    expect(o.flags, isEmpty);
  });
}

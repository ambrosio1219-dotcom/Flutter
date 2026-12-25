import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/game/economy.dart';
import 'package:dev_life/game/survival.dart';
import 'package:dev_life/model/progress.dart';

void main() {
  test('시간이 흐르면 배고프고, 지저분해지고, 피곤해진다', () {
    final p = Progress();
    final h = p.hunger, c = p.hygiene, f = p.fatigue;
    Survival.pass(p, 8 * 60);
    expect(p.hunger, lessThan(h));
    expect(p.hygiene, lessThan(c));
    expect(p.fatigue, greaterThan(f));
  });

  test('정해진 잠자는 시간은 없고, 오래 깨어 있으면 쓰러진다', () {
    final p = Progress()..fatigue = 0;
    Survival.pass(p, 12 * 60);
    expect(Survival.collapsed(p), isFalse);
    Survival.pass(p, 12 * 60);
    expect(Survival.collapsed(p), isTrue);
    Survival.sleep(p, 8);
    expect(p.fatigue, lessThan(10));
  });

  test('먹고 씻으면 채워진다', () {
    final p = Progress()
      ..hunger = 10
      ..hygiene = 5
      ..food = 1
      ..money = 3;
    expect(Survival.eat(p), isTrue);
    expect(p.hunger, greaterThan(50));
    expect(Survival.eat(p), isFalse, reason: '냉장고가 비었다');
    expect(Survival.ramen(p), isTrue);
    expect(p.money, 0);
    expect(Survival.ramen(p), isFalse, reason: '돈이 없다');
    Survival.shower(p);
    expect(p.hygiene, 100);
  });

  test('굶고 지치고 안 씻으면 잘 아프고, 아프면 공부가 덜 된다', () {
    final healthy = Progress();
    final worn = Progress()
      ..hunger = 5
      ..hygiene = 5
      ..fatigue = 90;
    var sickHealthy = 0, sickWorn = 0;
    for (var i = 0; i < 200; i++) {
      healthy.sickDays = 0;
      worn.sickDays = 0;
      if (Survival.rollSick(healthy, Random(i))) sickHealthy++;
      if (Survival.rollSick(worn, Random(i))) sickWorn++;
    }
    expect(sickWorn, greaterThan(sickHealthy * 3));
    final p = Progress()..sickDays = 2;
    expect(p.needsFactor, lessThan(1));
    p.medicine = 1;
    expect(Survival.takeMedicine(p), isTrue);
    expect(p.sickDays, 1);
  });

  test('가난한 시작은 가구가 없거나 낡았고, 사면 생긴다', () {
    final p = Progress()
      ..poorStart = true
      ..money = 200;
    expect(Survival.hasFurniture(p, 'guitar'), isFalse);
    expect(Survival.upgraded(p, 'desk'), isFalse);
    expect(Survival.hasFurniture(p, 'desk'), isTrue, reason: '박스 책상은 있다');
    buy(p, shopItem('f_guitar'));
    buy(p, shopItem('f_desk'));
    expect(Survival.hasFurniture(p, 'guitar'), isTrue);
    expect(Survival.upgraded(p, 'desk'), isTrue);
    expect(cantBuy(p, shopItem('f_desk')), isNotNull);
    // 장보기와 약은 여러 번 산다
    buy(p, shopItem('food5'));
    expect(cantBuy(p, shopItem('food5')), isNull);
    expect(p.food, 8);
    // 예전 저장은 가구를 다 가진 채로
    final old = Progress();
    expect(Survival.hasFurniture(old, 'guitar'), isTrue);
    expect(Survival.upgraded(old, 'bed'), isTrue);
  });

  test('몸 상태는 저장했다가 그대로 불러온다', () {
    final p = Progress()
      ..hunger = 33
      ..hygiene = 44
      ..fatigue = 55
      ..sickDays = 2
      ..food = 4
      ..medicine = 1
      ..poorStart = true;
    final b = Progress.decode(p.encode());
    expect([b.hunger, b.hygiene, b.fatigue], [33, 44, 55]);
    expect([b.sickDays, b.food, b.medicine], [2, 4, 1]);
    expect(b.poorStart, isTrue);
    expect(Progress.decode(Progress().encode()).poorStart, isFalse);
  });
}

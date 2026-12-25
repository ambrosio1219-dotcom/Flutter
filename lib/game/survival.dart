import 'dart:math';

import '../model/progress.dart';

/// 배고픔·위생·피로·질병. 시간이 흐르면 몸이 필요한 것이 생기고, 채우지 않으면 하루가 힘들어진다.
/// 정해진 잠자는 시간은 없다. 안 자면 피로가 쌓여 실수가 늘고 아프기 쉬워지고, 끝내 쓰러진다.
class Survival {
  /// 게임 1분마다 줄고 느는 양.
  static const hungerPerMin = 100 / (16 * 60); // 16시간이면 배가 텅 빈다
  static const hygienePerMin = 100 / (30 * 60);
  static const fatiguePerMin = 100 / (22 * 60); // 22시간 깨어 있으면 쓰러진다

  /// [minutes] 분이 흘렀다 (깨어 있는 동안).
  static void pass(Progress p, double minutes) {
    if (minutes <= 0) return;
    final sickMul = p.sick ? 1.3 : 1.0;
    p.hunger = max(0, p.hunger - hungerPerMin * minutes);
    p.hygiene = max(0, p.hygiene - hygienePerMin * minutes);
    p.fatigue = min(100, p.fatigue + fatiguePerMin * minutes * sickMul);
    // 굶거나 너무 지치면 몸이 상한다 (분당 조금씩)
    if (p.hunger <= 0) p.changeCondition(-(minutes / 20).round());
    if (p.fatigue >= 85) p.changeCondition(-(minutes / 30).round());
  }

  /// 쓰러질 만큼 지쳤는지.
  static bool collapsed(Progress p) => p.fatigue >= 100;

  /// 잠을 잤다 ([hours] 시간). 피로가 풀리고 배는 고파진다.
  static void sleep(Progress p, double hours) {
    p.fatigue = max(0, p.fatigue - hours * 14);
    p.hunger = max(0, p.hunger - hours * 3);
    p.hygiene = max(0, p.hygiene - hours * 1.5);
  }

  /// 아침마다 아플지 정한다. 굶주림·더러움·피로가 쌓일수록 잘 아프다.
  static bool rollSick(Progress p, Random rnd) {
    if (p.sick) {
      p.sickDays--;
      return false;
    }
    var risk = .02;
    if (p.hunger < 25) risk += .12;
    if (p.hygiene < 25) risk += .12;
    if (p.fatigue > 70) risk += .15;
    if (p.allNighters > 0 && p.fatigue > 50) risk += .05;
    if (rnd.nextDouble() < risk) {
      p.sickDays = 2 + rnd.nextInt(2);
      return true;
    }
    return false;
  }

  /// 공부·일의 효율 배수 (배고픔·피로·아픔·더러움).
  static double efficiency(Progress p) => p.needsFactor;

  /// 피곤할수록 문제를 풀 때 실수할 확률 (보기를 잘못 누른 것으로 친다).
  static double mistakeChance(Progress p) => p.fatigue > 70 ? (p.fatigue - 70) / 100 : 0;

  /// 사람을 만날 때 정이 쌓이는 배수 (씻지 않으면 덜 친해진다).
  static double socialMul(Progress p) => p.hygiene < 25 ? .5 : 1;

  // ───── 행동 ─────

  /// 냉장고 음식으로 한 끼. 없으면 false.
  static bool eat(Progress p) {
    if (p.food <= 0) return false;
    p.food--;
    p.hunger = min(100, p.hunger + 45);
    return true;
  }

  /// 라면 (코인 3). 덜 든든하다.
  static const ramenPrice = 3;
  static bool ramen(Progress p) {
    if (p.money < ramenPrice) return false;
    p.money -= ramenPrice;
    p.hunger = min(100, p.hunger + 30);
    return true;
  }

  static void shower(Progress p) {
    p.hygiene = 100;
    p.fatigue = max(0, p.fatigue - 4);
    p.changeMental(2);
  }

  /// 약 먹기: 다음 아침에 낫는다.
  static bool takeMedicine(Progress p) {
    if (p.medicine <= 0 || !p.sick) return false;
    p.medicine--;
    p.sickDays = 1;
    p.changeCondition(10);
    return true;
  }

  /// 지금 몸 상태를 한 줄로 (생각 말풍선).
  static String? complaint(Progress p) {
    if (p.fatigue >= 92) return '눈이 감겨요... 이러다 쓰러지겠어요.';
    if (p.hunger <= 8) return '배가 너무 고파요. 뭐라도 먹어야 해요.';
    if (p.sick) return '몸이 으슬으슬해요. 오늘은 무리하지 말아요.';
    if (p.fatigue >= 80) return '너무 피곤해요. 자고 싶어요.';
    if (p.hunger <= 20) return '배가 고파요.';
    if (p.hygiene <= 15) return '씻어야 할 것 같아요.';
    return null;
  }

  /// 아직 가지고 있지 않은 가구. 가난하게 시작하면 이것들은 사야 생긴다.
  static const buyable = ['lamp', 'plant', 'radio', 'rug', 'guitar'];

  /// 낡은 것으로 시작하는 가구 (사면 좋은 것으로 바뀐다).
  static const upgradable = ['desk', 'bed', 'shelf', 'coffee'];

  /// 가구를 가지고 있는지 (가난한 시작이 아니면 다 있다).
  static bool hasFurniture(Progress p, String id) => !p.poorStart || !buyable.contains(id) || p.owned.contains('f_$id');

  /// 좋은 가구로 바꿨는지 (가난한 시작이 아니면 다 좋은 것).
  static bool upgraded(Progress p, String id) => !p.poorStart || p.owned.contains('f_$id');
}

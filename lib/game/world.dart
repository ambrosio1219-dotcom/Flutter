import 'dart:math';
import 'dart:ui';

import 'layout.dart';

enum Pose { idle, walk, desk, guitar, sleep, look, coffee, pet, out }

/// 떠다니는 작은 효과 (김, 하트, 음표, Zzz, 반짝이).
class Particle {
  Particle(this.kind, this.pos, this.vel, this.life);
  final String kind;
  Offset pos;
  Offset vel;
  double life;
  double age = 0;
}

/// 방 안의 움직임. 그리기와 상관없이 시험할 수 있게 따로 둔다.
class World {
  World({int seed = 7}) : rnd = Random(seed);
  final Random rnd;

  Offset player = const Offset(190, 380);
  List<Offset> path = [];
  Facing facing = Facing.front;
  Pose pose = Pose.idle;
  double walkPhase = 0;
  double t = 0; // 흐른 시간(초)
  double blinkIn = 2.5;
  double blinkFor = 0;
  String? arrivedAt; // 방금 도착한 물건 id
  String? goingTo;

  // 고양이
  bool catAwake = false;
  double catAwakeFor = 0;
  final Offset cat = const Offset(182, 446);

  bool floorLamp = true;

  /// 방에 놓인 소품 (진행 상황의 지도를 그대로 쓴다).
  Map<String, Offset> decor = {};
  bool decorating = false;
  String? dragging;
  bool musicOn = false;
  double typing = 0; // 모니터 코드가 흐르는 정도
  final List<Particle> particles = [];
  final List<Offset> markers = []; // 처음 날에 눌러 볼 곳을 알려 주는 화살표

  static const double speed = 62; // 초당 픽셀

  bool get busy => pose == Pose.desk || pose == Pose.guitar || pose == Pose.sleep || pose == Pose.out;

  /// 바닥의 한 점으로 걸어간다.
  void walkTo(Offset target, {String? hotspot}) {
    if (pose == Pose.sleep || pose == Pose.out) return;
    final to = hotspot == null ? RoomLayout.clampToFloor(target) : target;
    path = PathFinder.find(player, to);
    goingTo = hotspot;
    arrivedAt = null;
    pose = path.isEmpty ? Pose.idle : Pose.walk;
    if (path.isEmpty && hotspot != null) arrivedAt = hotspot;
  }

  /// 물건 쪽으로 걸어간다.
  void goToHotspot(Hotspot h) => walkTo(h.stand, hotspot: h.id);

  /// 지금 하던 동작을 멈추고 서 있는다.
  void standUp() {
    if (pose == Pose.desk) player = const Offset(112, 318);
    if (pose == Pose.guitar) player = const Offset(208, 330);
    if (pose == Pose.sleep) player = const Offset(154, 640);
    pose = Pose.idle;
    facing = Facing.front;
    typing = 0;
  }

  void startPose(Pose p) {
    path = [];
    pose = p;
    if (p == Pose.desk) facing = Facing.back;
  }

  void emit(String kind, Offset at, {int count = 1, double spread = 6}) {
    for (var i = 0; i < count; i++) {
      final jitter = Offset((rnd.nextDouble() - .5) * spread, (rnd.nextDouble() - .5) * spread * .5);
      final up = kind == 'spark' ? -30 - rnd.nextDouble() * 20 : -14 - rnd.nextDouble() * 8;
      particles.add(Particle(kind, at + jitter, Offset((rnd.nextDouble() - .5) * 10, up), kind == 'steam' ? 1.8 : 2.2));
    }
  }

  void petCat() {
    catAwake = true;
    catAwakeFor = 4;
    emit('heart', cat + const Offset(0, -26), count: 3, spread: 18);
  }

  void update(double dt) {
    t += dt;
    // 눈 깜빡임
    blinkIn -= dt;
    if (blinkFor > 0) blinkFor -= dt;
    if (blinkIn <= 0) {
      blinkFor = .14;
      blinkIn = 2 + rnd.nextDouble() * 3;
    }
    // 걷기
    if (pose == Pose.walk) {
      var move = speed * dt;
      while (move > 0 && path.isNotEmpty) {
        final next = path.first;
        final d = next - player;
        final dist = d.distance;
        if (dist <= move) {
          player = next;
          path.removeAt(0);
          move -= dist;
        } else {
          final dir = d / dist;
          player += dir * move;
          move = 0;
          if (dir.dx.abs() > dir.dy.abs() * .6) {
            facing = dir.dx > 0 ? Facing.right : Facing.left;
          } else {
            facing = dir.dy < 0 ? Facing.back : Facing.front;
          }
        }
      }
      walkPhase += dt * 8;
      if (path.isEmpty) {
        pose = Pose.idle;
        if (goingTo != null) {
          final h = hotspotById(goingTo!);
          if (h != null) facing = h.facing;
          arrivedAt = goingTo;
          goingTo = null;
        }
      }
    }
    if (pose == Pose.desk) {
      typing += dt;
    }
    // 고양이
    if (catAwakeFor > 0) {
      catAwakeFor -= dt;
      if (catAwakeFor <= 0) catAwake = false;
    }
    final near = (player - cat).distance < 46;
    if (near && !catAwake) {
      catAwake = true;
      catAwakeFor = 2.5;
    }
    // 이따금 효과
    if (pose == Pose.guitar && rnd.nextDouble() < dt * 2.2) {
      emit('note', player + const Offset(10, -46), spread: 10);
    }
    if (pose == Pose.sleep && rnd.nextDouble() < dt * 0.9) {
      emit('z', const Offset(62, 568));
    }
    if (pose == Pose.coffee && rnd.nextDouble() < dt * 6) {
      emit('steam', const Offset(267, 196), spread: 8);
    }
    for (final p in particles) {
      p.age += dt;
      p.pos += p.vel * dt;
      p.vel = Offset(p.vel.dx + sin(p.age * 4 + p.pos.dy) * 6 * dt, p.vel.dy * (1 - dt * .4));
    }
    particles.removeWhere((p) => p.age >= p.life);
  }

  /// 지금 그릴 캐릭터 그림 이름과 좌우 반전 여부.
  (String, bool) frame() {
    switch (pose) {
      case Pose.walk:
        final i = walkPhase.floor() % 4;
        if (facing == Facing.left || facing == Facing.right) {
          return ('walk$i', facing == Facing.left);
        }
        if (facing == Facing.back) return (i.isEven ? 'back0' : 'back1', false);
        return (i.isEven ? 'idle0' : 'idle1', false);
      case Pose.desk:
        return ((t * 6).floor().isEven ? 'type0' : 'type1', false);
      case Pose.guitar:
        return ((t * 3).floor().isEven ? 'guitar0' : 'guitar1', false);
      case Pose.sleep:
        return ('sleep', false);
      case Pose.out:
        return ('', false);
      default:
        final breathe = (t * 1.3).floor().isEven;
        if (facing == Facing.back) return (breathe ? 'back0' : 'back1', false);
        if (facing == Facing.left || facing == Facing.right) {
          return ('walk0', facing == Facing.left);
        }
        if (blinkFor > 0) return ('blink', false);
        return (breathe ? 'idle0' : 'idle1', false);
    }
  }
}

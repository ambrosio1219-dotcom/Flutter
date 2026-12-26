import 'dart:math';
import 'dart:ui';

import 'camera.dart';
import 'iso.dart';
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

  Offset player = Iso.center(3, 5);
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

  /// 고양이는 방석 위에 있다. 방석을 옮기면 따라간다.
  Offset get cat => furniturePoint(RoomLayout.plan, 'catbed', .5, .55) ?? const Offset(182, 446);

  /// 산 장비 (그림에 보이게).
  Set<String> gear = {};

  /// 좋은 것으로 바꾼 가구 (나머지는 낡은 것으로 그린다).
  Set<String> upgraded = {'desk', 'bed', 'shelf', 'coffee'};

  /// 기타 스탠드에 걸린 기타의 몸통 색.
  int guitarBody = 0xffd08a3a;

  /// 방 단계 (0~2).
  int roomLevel = 0;

  bool floorLamp = true;

  /// 방에 놓인 소품 (진행 상황의 지도를 그대로 쓴다).
  Map<String, Offset> decor = {};
  bool decorating = false;
  String? dragging;
  bool musicOn = false;
  double typing = 0; // 모니터 코드가 흐르는 정도
  final List<Particle> particles = [];

  /// 물건 위 작은 화살표를 그릴지 (방에 들어온 뒤, 창이 안 열렸을 때).
  bool showMarkers = false;

  /// 화살표를 늘 은은하게 보일지 (설정). false면 걸을 때와 가까이 갔을 때만.
  bool arrowsAlways = true;

  /// 아직 안 눌러 본 곳 (첫날). 화살표를 더 또렷하게 통통 튀게 그린다.
  final Set<String> hintIds = {};

  /// 걷고 난 뒤 잠시 화살표를 또렷하게 두는 시간.
  double movedGlow = 0;

  /// 김 서린 창문에 손가락으로 낙서하는 중인지.
  bool doodling = false;

  /// 창문 김의 짙기 0~1. 낙서를 마치면 천천히 걷힌다.
  double fog = 0;

  /// 낙서 선들. 유리 안의 비율 좌표(0~1)로 둬서, 방 창문과 가까이 본 창문 어디에나 그린다.
  final List<List<Offset>> strokes = [];

  /// 캐릭터 눈으로 본 장면. [povTarget]으로 들어가고, [povAlpha]가 1이면 다 보인다.
  String? povTarget;
  String? povScene; // 그리는 중인 장면 (나올 때 사라질 때까지 남는다)
  double povAlpha = 0;
  double _povDelay = 0;
  final List<Particle> povParticles = [];

  bool get inPov => povTarget != null;

  void enterPov(String id, {double delay = .35}) {
    povTarget = id;
    povScene = id;
    _povDelay = delay;
  }

  void exitPov() {
    povTarget = null;
  }

  void emitPov(String kind, Offset at, {int count = 1, double spread = 6}) {
    for (var i = 0; i < count; i++) {
      final jitter = Offset((rnd.nextDouble() - .5) * spread, (rnd.nextDouble() - .5) * spread * .5);
      final up = kind == 'spark' ? -60 - rnd.nextDouble() * 40 : -34 - rnd.nextDouble() * 18;
      povParticles.add(
        Particle(kind, at + jitter, Offset((rnd.nextDouble() - .5) * 24, up), kind == 'steam' ? 2.2 : 2.4),
      );
    }
  }

  void startDoodle() {
    doodling = true;
    fog = 1;
    strokes.clear();
  }

  /// 손가락이 지나간 자리를 이어 붙인다. [glass]는 지금 보이는 창유리 (방 또는 가까이 본 장면).
  void doodleAt(Offset at, {Rect? glass, bool newStroke = false}) {
    glass ??= RoomLayout.windowGlass;
    if (!doodling || !glass.deflate(2).contains(at)) return;
    final u = Offset((at.dx - glass.left) / glass.width, (at.dy - glass.top) / glass.height);
    if (newStroke || strokes.isEmpty) {
      strokes.add([u]);
      return;
    }
    final line = strokes.last;
    final last = line.last;
    final d = Offset((u.dx - last.dx) * glass.width, (u.dy - last.dy) * glass.height).distance;
    if (d < 1) return;
    final n = (d / 1.5).ceil();
    for (var i = 1; i <= n; i++) {
      line.add(Offset.lerp(last, u, i / n)!);
    }
  }

  /// 물건 앞에 서면 그쪽으로 다가가는 시점.
  final Camera cam = Camera();

  /// 걷기와 뛰기 빠르기 (초당 픽셀). 기본은 걷기, 뛰기 버튼을 켜면 뛴다.
  static const double walkSpeed = 36, runSpeed = 66;
  bool run = false;
  double get speed => run ? runSpeed : walkSpeed;

  /// 조이스틱 입력 (화면 방향, 길이 0~1). 손을 떼면 0.
  Offset stick = Offset.zero;
  bool _steering = false;

  /// 조이스틱으로 직접 걷는다. 움직였으면 true.
  bool _steer(double dt) {
    final mag = stick.distance;
    if (mag < .18 || decorating || doodling || inPov) {
      if (_steering) {
        _steering = false;
        if (pose == Pose.walk && path.isEmpty) pose = Pose.idle;
      }
      return false;
    }
    if (pose == Pose.sleep || pose == Pose.out) return false;
    if (pose == Pose.desk || pose == Pose.guitar || pose == Pose.look) standUp();
    _steering = true;
    path = [];
    goingTo = null;
    cam.focus = null;
    final dir = stick / mag;
    final v = dir * speed * min(1.0, mag) * dt;
    player = slideMove(player, v, (q) => RoomLayout.walkable(q.dx, q.dy));
    final (h, pos) = facingOf(dir);
    facing = h ? (pos ? Facing.right : Facing.left) : (pos ? Facing.front : Facing.back);
    pose = Pose.walk;
    walkPhase += dt * 8 * min(1.0, mag + .3);
    return true;
  }

  /// 물건 위 화살표의 진하기 0~1. 늘 은은하게 있다가, 걸을 때와 가까이 가면 또렷해진다.
  double markerAlpha(Hotspot h) {
    if (!showMarkers) return 0;
    final d = (player - h.stand).distance;
    final near = (1 - (d - 30) / 70).clamp(0.0, 1.0);
    final moving = (movedGlow / .6).clamp(0.0, 1.0);
    final base = arrowsAlways ? .38 : 0.0;
    var a = max(base, max(near, moving * .85));
    if (hintIds.contains(h.id)) a = max(a, .9);
    if (cam.focus == h.id) a = 0; // 이미 그 앞에 와 있다
    return a;
  }

  bool get busy => pose == Pose.desk || pose == Pose.guitar || pose == Pose.sleep || pose == Pose.out;

  /// 바닥의 한 점으로 걸어간다.
  void walkTo(Offset target, {String? hotspot}) {
    if (pose == Pose.sleep || pose == Pose.out) return;
    final to = hotspot == null ? RoomLayout.clampToFloor(target) : target;
    if (hotspot != cam.focus) cam.focus = null;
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
    final at = switch (pose) {
      Pose.desk => hotspotById('desk')?.stand,
      Pose.guitar => hotspotById('guitar')?.stand,
      Pose.sleep => hotspotById('bed')?.stand,
      _ => null,
    };
    if (at != null) player = at;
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
    if (_steer(dt)) {
      // 조이스틱으로 걷는 중
    } else if (pose == Pose.walk) {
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
    if (pose == Pose.walk) {
      movedGlow = 1.6;
    } else if (movedGlow > 0) {
      movedGlow -= dt;
    }
    cam.follow = player;
    cam.overview = decorating;
    cam.update(dt);
    // 눈높이 장면으로 들어가고 나오기
    if (povTarget != null) {
      if (_povDelay > 0) {
        _povDelay -= dt;
      } else {
        povAlpha = min(1, povAlpha + dt / .4);
      }
    } else if (povAlpha > 0) {
      povAlpha = max(0, povAlpha - dt / .35);
      if (povAlpha == 0) {
        povScene = null;
        povParticles.clear();
      }
    }
    if (povScene == 'guitar' && pose == Pose.guitar && rnd.nextDouble() < dt * 2.4) {
      emitPov('note', const Offset(230, 440), spread: 60);
    }
    if (povScene == 'coffee' && pose == Pose.coffee && rnd.nextDouble() < dt * 9) {
      emitPov('steam', const Offset(184, 340), spread: 26);
    }
    if (povScene == 'radio' && musicOn && rnd.nextDouble() < dt * 1.2) {
      emitPov('note', const Offset(136, 330), spread: 80);
    }
    for (final p in povParticles) {
      p.age += dt;
      p.pos += p.vel * dt;
      p.vel = Offset(p.vel.dx + sin(p.age * 4 + p.pos.dy) * 14 * dt, p.vel.dy * (1 - dt * .4));
    }
    povParticles.removeWhere((p) => p.age >= p.life);
    if (!doodling && fog > 0) {
      fog -= dt / 24;
      if (fog <= 0) {
        fog = 0;
        strokes.clear();
      }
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
      emit('z', furniturePoint(RoomLayout.plan, 'bed', 1, .5, 30) ?? const Offset(62, 568));
    }
    if (pose == Pose.coffee && rnd.nextDouble() < dt * 6) {
      emit('steam', furniturePoint(RoomLayout.plan, 'coffee', .41, .45, 72) ?? const Offset(267, 196), spread: 8);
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

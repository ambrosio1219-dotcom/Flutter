import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/extensions.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show KeyEventResult;

import '../core/models/game_event.dart';
import '../core/models/run_models.dart';
import '../core/models/skin.dart';
import '../core/models/stage_info.dart';
import 'components/background.dart';
import 'components/effects.dart';
import 'components/hazards.dart';
import 'components/hero_player.dart';
import 'config.dart';

export '../core/models/game_event.dart';

enum GamePhase { playing, paused, cleared, gameOver }

/// 히어로 대시 한 판(스테이지 하나): 생성, 충돌 판정, 클리어/게임오버.
class HeroDashGame extends FlameGame with TapCallbacks, KeyboardEvents {
  HeroDashGame({required this.setup, this.onFinished, this.onEvent, int? seed})
    : stage = StageInfo.byNumber(setup.stageNumber),
      skin = Skin.byId(setup.skinId),
      _rnd = math.Random(seed);

  final RunSetup setup;
  final StageInfo stage;
  final Skin skin;

  /// 한 판이 끝나면 (클리어든 게임오버든) 잠깐 뒤에 불린다.
  final void Function(RunResult result)? onFinished;

  /// 점프·동전·처치 같은 일이 일어날 때마다 불린다.
  final void Function(GameEvent event)? onEvent;
  final math.Random _rnd;

  // 화면(Flutter 위젯)이 지켜보는 값들
  final ValueNotifier<GamePhase> phase = ValueNotifier(GamePhase.playing);
  final ValueNotifier<int> score = ValueNotifier(0);
  final ValueNotifier<int> lives = ValueNotifier(GameConfig.startLives);
  final ValueNotifier<double> progress = ValueNotifier(0);
  final ValueNotifier<String?> banner = ValueNotifier(null);

  /// 지금 이어지고 있는 연속 처치 수 (0이면 콤보 없음).
  final ValueNotifier<int> combo = ValueNotifier(0);

  late final HeroPlayer hero;

  double speed = 0;
  double distance = 0;
  int coins = 0;
  int kills = 0;
  int killScore = 0;
  int heartBonus = 0;
  int bestCombo = 0;
  double _comboTime = 0;
  double _nextSpawnAt = 0;
  double _bannerTime = 0;
  bool _goalPlaced = false;
  double _endTimer = -1;
  RunResult? result;

  // 화면 크기에 맞춘 보이는 영역 (게임 좌표)
  double viewWidth = GameConfig.minWorldWidth;
  double viewHeight = GameConfig.worldHeight;
  double viewTop = 0;

  SpawnMix get mix => GameConfig.spawnMix[stage.number] ?? GameConfig.spawnMix[5]!;

  bool get isRunning => phase.value == GamePhase.playing;
  int get meters => (distance / GameConfig.unitsPerMeter).floor();
  double get goalDistance => stage.goalMeters * GameConfig.unitsPerMeter;

  @override
  Color backgroundColor() => const Color(0xFF3B2A1A);

  @override
  Future<void> onLoad() async {
    camera.viewfinder.anchor = Anchor.topLeft;
    _fitCamera(size);
    hero = HeroPlayer(skin: skin);
    world.add(Background());
    world.add(hero);
    _start();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (isLoaded) _fitCamera(size);
  }

  void _fitCamera(Vector2 size) {
    if (size.x <= 0 || size.y <= 0) return;
    var zoom = size.y / GameConfig.worldHeight;
    if (size.x / zoom < GameConfig.minWorldWidth) {
      zoom = size.x / GameConfig.minWorldWidth;
    }
    viewWidth = size.x / zoom;
    viewHeight = size.y / zoom;
    // 세로가 남으면 땅이 화면 아래쪽에 오도록 위쪽에 여유를 둔다.
    viewTop = -(viewHeight - GameConfig.worldHeight) * 0.75;
    camera.viewfinder
      ..zoom = zoom
      ..position = Vector2(0, viewTop);
  }

  void _start() {
    speed = stage.startSpeed;
    distance = 0;
    _nextSpawnAt = 500;
    _showBanner('STAGE ${stage.number}');
    phase.value = GamePhase.playing;
  }

  void pauseGame() {
    if (phase.value != GamePhase.playing) return;
    phase.value = GamePhase.paused;
    pauseEngine();
  }

  void resumeGame() {
    if (phase.value != GamePhase.paused) return;
    phase.value = GamePhase.playing;
    resumeEngine();
  }

  void _finish(bool cleared) {
    phase.value = cleared ? GamePhase.cleared : GamePhase.gameOver;
    _showBanner(cleared ? 'STAGE CLEAR!' : 'GAME OVER');
    if (cleared) {
      heartBonus = lives.value * GameConfig.heartBonusPoints;
      _updateScore();
    }
    onEvent?.call(cleared ? GameEvent.clear : GameEvent.gameOver);
    result = RunResult(
      setup: setup,
      cleared: cleared,
      score: score.value,
      meters: math.min(meters, stage.goalMeters),
      coins: coins,
      kills: kills,
      heartBonus: heartBonus,
      bestCombo: bestCombo,
    );
    _endTimer = 1.4;
  }

  /// 바로 끝낸다 (테스트와 개발 확인용).
  void debugFinish({required bool cleared}) => _finish(cleared);

  void _showBanner(String text) {
    banner.value = text;
    _bannerTime = 1.6;
  }

  // ---------- 입력 ----------

  void onAction() {
    if (phase.value != GamePhase.playing) return;
    switch (hero.action()) {
      case HeroMove.jump:
        onEvent?.call(GameEvent.jump);
      case HeroMove.dash:
        onEvent?.call(GameEvent.dash);
      case null:
        break;
    }
  }

  void _updateScore() {
    score.value = meters + coins * GameConfig.coinPoints + killScore + heartBonus;
  }

  @override
  void onTapDown(TapDownEvent event) => onAction();

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (event is KeyDownEvent) {
      final k = event.logicalKey;
      if (k == LogicalKeyboardKey.space || k == LogicalKeyboardKey.arrowUp || k == LogicalKeyboardKey.keyX) {
        onAction();
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.escape || k == LogicalKeyboardKey.keyP) {
        phase.value == GamePhase.paused ? resumeGame() : pauseGame();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  // ---------- 매 프레임 ----------

  @override
  void update(double dt) {
    // 한 프레임이 길게 튀어도 벽을 뚫지 않게 자른다.
    final step = math.min(dt, 1 / 30);
    super.update(step);

    if (_bannerTime > 0) {
      _bannerTime -= step;
      if (_bannerTime <= 0 && phase.value == GamePhase.playing) banner.value = null;
    }

    if (_endTimer > 0) {
      _endTimer -= step;
      if (phase.value == GamePhase.gameOver) speed = math.max(0, speed - 700 * step);
      if (_endTimer <= 0 && result != null) onFinished?.call(result!);
      return;
    }

    if (!isRunning) return;

    distance += speed * step;
    // 달리는 동안 조금씩 빨라진다 (끝에서 시작의 1.15배).
    speed = stage.startSpeed * (1 + 0.15 * (distance / goalDistance).clamp(0, 1));
    progress.value = (distance / goalDistance).clamp(0, 1);

    if (_comboTime > 0) {
      _comboTime -= step;
      if (_comboTime <= 0) combo.value = 0;
    }

    _spawn();
    _collide();
    _updateScore();

    if (distance >= goalDistance) {
      _finish(true);
    }
  }

  void _spawn() {
    // 결승 깃발: 주인공 위치에 딱 goalDistance에서 닿도록 놓는다.
    final remain = goalDistance - distance;
    if (!_goalPlaced && remain < viewWidth) {
      _goalPlaced = true;
      world.add(GoalFlag(GameConfig.heroX + remain));
    }
    if (distance < _nextSpawnAt || remain < viewWidth + 200) return;

    final x = viewWidth + 40;
    final m = mix;
    final p = progress.value;
    var roll = _rnd.nextInt(m.total);

    if ((roll -= m.rock) < 0) {
      world.add(Rock(x));
      if (_rnd.nextBool()) _coinArc(x + 22, 5);
    } else if ((roll -= m.spikes) < 0) {
      world.add(Spikes(x));
      // 가시 위로 동전을 놓아 뛰어넘을 길을 알려 준다.
      _coinArc(x + 42, 4);
    } else if ((roll -= m.slime) < 0) {
      world.add(Slime(x));
      if (_rnd.nextDouble() < m.doubleSlime) world.add(Slime(x + 70));
    } else if ((roll -= m.bat) < 0) {
      // 낮은 박쥐는 서 있으면 부딪히고, 높은 박쥐는 점프하면 부딪힌다. 둘 다 대시로 쓰러뜨린다.
      final high = _rnd.nextDouble() < m.highBat;
      world.add(Bat(x, high ? GameConfig.highBatHeight : GameConfig.lowBatHeight));
      if (high) _coinRow(x - 20, GameConfig.groundY - 30, 3);
    } else {
      _coinRow(x, GameConfig.groundY - 30 - _rnd.nextInt(3) * 50.0, 5);
    }

    // 다음 생성까지의 거리: 점프 한 번에 날아가는 거리보다 넉넉하게.
    // 스테이지 앞부분은 여유 있게, 깃발에 가까울수록 촘촘하게.
    final airDistance = (speed + 70) * 0.8;
    final minGap = math.max(380.0, airDistance + 140);
    final spread = (320 - math.min(stage.number * 30.0, 180)) * (1 - 0.4 * p);
    _nextSpawnAt = distance + minGap + _rnd.nextDouble() * spread;
  }

  void _coinArc(double cx, int n) {
    for (var i = 0; i < n; i++) {
      final f = i / (n - 1);
      final x = cx - 70 + f * 140;
      final y = GameConfig.groundY - 80 - math.sin(f * math.pi) * 70;
      world.add(Coin(x, y));
    }
  }

  void _coinRow(double x, double y, int n) {
    for (var i = 0; i < n; i++) {
      world.add(Coin(x + i * 34, y));
    }
  }

  void _collide() {
    final body = hero.hitbox;
    final attack = hero.isDashing ? hero.attackBox : null;

    for (final c in world.children.whereType<Coin>().toList()) {
      if (!c.taken && c.hitbox.overlaps(body)) {
        c.taken = true;
        coins++;
        onEvent?.call(GameEvent.coin);
        c.removeFromParent();
      }
    }

    for (final h in world.children.whereType<Hazard>().toList()) {
      if (h.dead) continue;
      final box = h.hitbox;

      if (h.killable && attack != null && box.overlaps(attack)) {
        _kill(h);
        continue;
      }
      if (!box.overlaps(body)) continue;

      final stomp = h.killable && hero.isFalling && body.bottom - box.top < 22;
      if (stomp) {
        _kill(h);
        hero.bounce();
        continue;
      }
      if (hero.isDashing || hero.invulnerable > 0) continue;

      lives.value -= 1;
      hero.hurt();
      combo.value = 0;
      _comboTime = 0;
      onEvent?.call(GameEvent.hurt);
      add(_Shake(camera, viewTop));
      if (lives.value <= 0) {
        _finish(false);
        return;
      }
    }
  }

  void _kill(Hazard h) {
    h.dead = true;
    kills++;
    combo.value += 1;
    _comboTime = GameConfig.comboWindow;
    bestCombo = math.max(bestCombo, combo.value);
    final mult = math.min(combo.value, GameConfig.maxComboMultiplier);
    final points = GameConfig.killPoints * mult;
    killScore += points;
    onEvent?.call(GameEvent.kill);
    world.add(Burst(at: h.hitbox.center.toVector2(), color: h.burstColor));
    world.add(
      FloatingText(
        mult > 1 ? '+$points x$mult' : '+$points',
        h.hitbox.topCenter.toVector2() - Vector2(0, 10),
        color: const Color(0xFFFFEB3B),
      ),
    );
    h.removeFromParent();
  }
}

/// 다쳤을 때 화면을 잠깐 흔든다.
class _Shake extends Component {
  _Shake(this.camera, this.baseY);
  final CameraComponent camera;
  final double baseY;
  double _t = 0.25;
  final _rnd = math.Random();

  @override
  void update(double dt) {
    _t -= dt;
    if (_t <= 0) {
      camera.viewfinder.position = Vector2(0, baseY);
      removeFromParent();
      return;
    }
    camera.viewfinder.position = Vector2((_rnd.nextDouble() - 0.5) * 10, baseY + (_rnd.nextDouble() - 0.5) * 10);
  }
}

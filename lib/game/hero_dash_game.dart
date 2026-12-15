import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show KeyEventResult;
import 'package:flame/extensions.dart';

import 'components/background.dart';
import 'components/effects.dart';
import 'components/hazards.dart';
import 'components/hero_player.dart';
import 'config.dart';
import 'storage.dart';

enum GamePhase { menu, playing, paused, gameOver }

/// 히어로 대시 본체: 상태, 생성기, 충돌 판정.
class HeroDashGame extends FlameGame with TapCallbacks, KeyboardEvents {
  HeroDashGame({ScoreStorage? storage, int? seed})
      : storage = storage ?? ScoreStorage(),
        _rnd = math.Random(seed);

  final ScoreStorage storage;
  final math.Random _rnd;

  // 화면(Flutter 위젯)이 지켜보는 값들
  final ValueNotifier<GamePhase> phase = ValueNotifier(GamePhase.menu);
  final ValueNotifier<int> score = ValueNotifier(0);
  final ValueNotifier<int> lives = ValueNotifier(GameConfig.startLives);
  final ValueNotifier<int> stage = ValueNotifier(1);
  final ValueNotifier<int> best = ValueNotifier(0);
  final ValueNotifier<String?> banner = ValueNotifier(null);

  late final HeroPlayer hero;

  double speed = GameConfig.startSpeed;
  double distance = 0;
  int coins = 0;
  int kills = 0;
  bool newBest = false;
  double _nextSpawnAt = 0;
  double _bannerTime = 0;

  // 화면 크기에 맞춘 보이는 영역 (게임 좌표)
  double viewWidth = GameConfig.minWorldWidth;
  double viewHeight = GameConfig.worldHeight;
  double viewTop = 0;

  bool get isRunning => phase.value == GamePhase.playing;
  int get meters => (distance / GameConfig.unitsPerMeter).floor();

  @override
  Color backgroundColor() => const Color(0xFF3B2A1A);

  @override
  Future<void> onLoad() async {
    camera.viewfinder.anchor = Anchor.topLeft;
    _fitCamera(size);
    hero = HeroPlayer();
    world.add(Background());
    world.add(hero);
    best.value = await storage.loadBest();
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

  // ---------- 상태 전환 ----------

  void startGame() {
    world.children.whereType<Scroller>().toList().forEach((c) => c.removeFromParent());
    world.children.whereType<Burst>().toList().forEach((c) => c.removeFromParent());
    world.children.whereType<FloatingText>().toList().forEach((c) => c.removeFromParent());
    hero.reset();
    speed = GameConfig.startSpeed;
    distance = 0;
    coins = 0;
    kills = 0;
    newBest = false;
    score.value = 0;
    lives.value = GameConfig.startLives;
    stage.value = 1;
    _nextSpawnAt = 500;
    _showBanner('STAGE 1');
    phase.value = GamePhase.playing;
    resumeEngine();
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

  Future<void> _gameOver() async {
    phase.value = GamePhase.gameOver;
    if (score.value > best.value) {
      newBest = true;
      best.value = score.value;
      await storage.saveBest(score.value);
    }
  }

  void _showBanner(String text) {
    banner.value = text;
    _bannerTime = 1.6;
  }

  // ---------- 입력 ----------

  void onAction() {
    switch (phase.value) {
      case GamePhase.playing:
        hero.action();
      case GamePhase.menu:
        startGame();
      case GamePhase.paused:
      case GamePhase.gameOver:
        break;
    }
  }

  @override
  void onTapDown(TapDownEvent event) => onAction();

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (event is KeyDownEvent) {
      final k = event.logicalKey;
      if (k == LogicalKeyboardKey.space ||
          k == LogicalKeyboardKey.arrowUp ||
          k == LogicalKeyboardKey.keyX) {
        if (phase.value == GamePhase.gameOver) {
          startGame();
        } else {
          onAction();
        }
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
    // 탭이 멈춘 뒤 한 프레임이 길게 튀어도 벽을 뚫지 않게 자른다.
    final step = math.min(dt, 1 / 30);
    super.update(step);

    if (_bannerTime > 0) {
      _bannerTime -= step;
      if (_bannerTime <= 0) banner.value = null;
    }

    if (phase.value == GamePhase.gameOver) {
      // 쓰러진 뒤에는 화면이 천천히 멈춘다.
      speed = math.max(0, speed - 700 * step);
      return;
    }
    if (!isRunning) return;

    distance += speed * step;
    _updateStage();
    _spawn();
    _collide();
    score.value = meters + coins * GameConfig.coinPoints + kills * GameConfig.killPoints;
  }

  void _updateStage() {
    final s = meters ~/ GameConfig.stageLengthMeters + 1;
    if (s != stage.value) {
      stage.value = s;
      speed = math.min(
        GameConfig.startSpeed + (s - 1) * GameConfig.speedPerStage,
        GameConfig.maxSpeed,
      );
      _showBanner('STAGE $s');
      lives.value = math.min(lives.value + 1, GameConfig.startLives);
    }
  }

  void _spawn() {
    if (distance < _nextSpawnAt) return;
    final x = viewWidth + 40;
    final st = stage.value;
    final roll = _rnd.nextDouble();

    if (roll < 0.26) {
      world.add(Rock(x));
      if (_rnd.nextBool()) _coinArc(x + 22, 5);
    } else if (roll < 0.42 && st >= 1) {
      world.add(Spikes(x));
    } else if (roll < 0.66) {
      world.add(Slime(x));
      if (st >= 3 && _rnd.nextDouble() < 0.4) world.add(Slime(x + 70));
    } else if (roll < 0.86) {
      // 낮은 박쥐는 서 있으면 부딪히고, 높은 박쥐는 점프하면 부딪힌다.
      final low = _rnd.nextBool();
      world.add(Bat(x, low ? 66 : 150));
    } else {
      _coinRow(x, GameConfig.groundY - 30 - _rnd.nextInt(3) * 50.0, 5);
    }

    // 다음 생성까지의 거리: 점프 한 번에 날아가는 거리보다 넉넉하게.
    final airDistance = speed * 0.8;
    final minGap = math.max(380.0, airDistance + 140);
    final gap = minGap + _rnd.nextDouble() * (300 - math.min(st * 25.0, 180));
    _nextSpawnAt = distance + gap;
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
        c.removeFromParent();
      }
    }

    for (final h in world.children.whereType<Hazard>().toList()) {
      if (h.dead) continue;
      final box = h.hitbox;

      if (h.killable && attack != null && box.overlaps(attack)) {
        _kill(h, '+${GameConfig.killPoints}');
        continue;
      }
      if (!box.overlaps(body)) continue;

      final stomp = h.killable && hero.isFalling && body.bottom - box.top < 22;
      if (stomp) {
        _kill(h, '+${GameConfig.killPoints}');
        hero.bounce();
        continue;
      }
      if (hero.isDashing || hero.invulnerable > 0) continue;

      lives.value -= 1;
      hero.hurt();
      add(_Shake(camera, viewTop));
      if (lives.value <= 0) {
        _gameOver();
        return;
      }
    }
  }

  void _kill(Hazard h, String label) {
    h.dead = true;
    kills++;
    world.add(Burst(at: h.hitbox.center.toVector2(), color: h.burstColor));
    world.add(FloatingText(label, h.hitbox.topCenter.toVector2() - Vector2(0, 10),
        color: const Color(0xFFFFEB3B)));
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

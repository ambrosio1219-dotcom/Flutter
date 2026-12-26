import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../audio/sound.dart';
import '../ai/generator.dart';
import '../learn/content.dart';
import '../model/progress.dart';
import '../model/settings.dart';
import '../ui/settings_view.dart';
import '../model/store.dart';
import '../ai/diary.dart';
import '../ui/monitor.dart';
import 'career_path.dart';
import 'economy.dart';
import 'life.dart';
import 'my_app_sim.dart';
import 'people.dart';
import '../ui/learn_views.dart';
import '../ui/notebook.dart';
import 'decor.dart';
import '../ui/pixel.dart';
import '../ui/faces.dart';
import '../ui/creator.dart';
import '../ui/guitar_view.dart';
import '../ui/joystick.dart';
import '../ui/guitar_icon.dart';
import '../model/look.dart';
import 'assets.dart';
import 'guide.dart';
import 'guitar.dart';
import 'iso.dart';
import 'layout.dart';
import 'scene_painter.dart';
import 'survival.dart';
import 'town.dart';
import 'town_painter.dart';
import 'weather.dart';
import 'world.dart';

enum Panel { none, desk, problem, concept, notebook, summary, settings, event, ending, place, guitar }

class TimedActivity {
  TimedActivity(this.seconds, this.done);
  double seconds;
  final VoidCallback done;
}

class _MenuItem {
  const _MenuItem(this.label, this.action);
  final String label;
  final VoidCallback action;
}

/// 게임 화면 전체. 원룸 한 칸이 곧 첫 화면이다.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.audio = true, this.initial, this.persist = true});
  final bool audio;
  final Progress? initial;
  final bool persist;

  @override
  State<GameScreen> createState() => GameScreenState();
}

class GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  GameArt? art;
  Progress p = Progress();
  final World world = World();
  final ValueNotifier<int> frame = ValueNotifier(0);
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  bool started = false;

  /// 이어할 저장이 있는지, 캐릭터 만들기 중인지, 새 게임 확인 중인지.
  bool hasSave = false;
  bool creating = false;
  bool confirmNew = false;
  double clock = DayClock.startMinute.toDouble();
  Panel panel = Panel.none;

  /// 모니터에서 열린 앱 (null 이면 바탕화면).
  String? monitorApp;

  /// 지금 풀고 있는 외주 의뢰.
  Job? activeJob;

  /// 아침 사건과 그 결과.
  LifeEvent? event;
  String? eventResult;

  /// 한 해 끝의 엔딩.
  Ending? ending;

  /// 지금 나가 있는 장소와 방금 한 일의 결과.
  String? place;
  String? placeResult;

  /// 방으로 돌아오면 보여 줄 이야기 카드들 (친해져서 열린 이야기, 팀 발표).
  final List<LifeEvent> eventQueue = [];

  /// 오늘 하루가 끝나는 시각. 밤새면 새벽 3시까지.
  /// 정해진 잠자는 시간은 없다. 밤을 새우면 새벽 6시에 다음 날로 넘어간다.
  int get _dayEnd => 30 * 60;

  /// 몸 상태(배고픔·위생·피로)를 마지막으로 계산한 시각.
  double _needAt = 0;

  /// 집 밖 동네에 나와 있으면 걷는 상태. null 이면 방 안.
  TownWalk? town;
  double _complainIn = 20;

  // ───── 초반 알림 가이드 ─────
  /// 알림 카드가 펼쳐져 있는지.
  bool _guideOpen = false;

  /// 다음 알림이 뜨기까지 남은 시간 (0 이하면 이미 떴다).
  double _guideWait = 1.5;
  double _guideOpenFor = 0;
  double _walkAcc = 0, _runAcc = 0;
  Offset? _lastPos;
  double _time = 0;

  // ───── 새 게임 인트로 (잠에서 깨어나기) ─────
  int introStep = -1;
  double introT = 0;

  /// 눈꺼풀: 0 감음, 1 뜸.
  double _lids = 0;

  double _weatherIn = 0;

  /// 장면 픽셀 판의 촘촘함 (가상 좌표 1당 픽셀 수).
  double _pixDensity = 1.5;

  /// 가상 좌표 1이 실제 화면에서 몇 px인지.
  double _physPerUnit = 3;

  /// 주소 끝에 ?fps 를 붙이면 화면 위에 초당 프레임 수를 보여 준다 (성능 확인용).
  final bool _showFps = Uri.base.queryParameters.containsKey('fps');
  int _fpsFrames = 0;
  double _fpsAcc = 0, _fps = 0;

  /// 장면을 작은 판에 그리고 엔진이 흐림 없이 키우게 한다 (화면마다 이미지를 따로 만들지 않는다).
  Widget _pixelated(Widget paint) {
    final q = _physPerUnit / _pixDensity;
    if (q <= 1.05 || Uri.base.queryParameters['px'] == '0') return paint;
    return Align(
      alignment: Alignment.topLeft,
      child: Transform.scale(
        scale: q,
        alignment: Alignment.topLeft,
        filterQuality: FilterQuality.none,
        child: SizedBox(width: RoomLayout.width / q, height: RoomLayout.height / q, child: paint),
      ),
    );
  }

  /// 폰을 눕히라는 안내를 이번에 이미 보여 줬는지.
  bool rotateHintShown = false;

  /// 잠깐 떠오르는 업적 알림.
  String? toast;
  double toastLeft = 0;
  Problem? problem;
  Concept? concept;
  String? menuFor;
  String? thought;
  double thoughtLeft = 0;
  TimedActivity? act;
  double fade = 0; // 화면 어둡게 (낮잠·산책)
  double fadeTarget = 0;
  double saveIn = 20;
  int coffeeToday = 0;
  int petInspiredToday = 0;
  bool duckToday = false;
  final Set<String> visited = {};
  String? careerUp;
  bool sleptTonight = false;
  Settings settings = Settings();

  /// 눈높이 장면이 다 보인 뒤에 할 일 (물건 id).
  String? pendingArrive;

  /// 물건 앞에서 아무것도 안 하고 있는 시간. 길어지면 방 전체로 돌아온다.
  double focusIdle = 0;

  static const _firstDayHints = ['desk', 'coffee', 'cat', 'shelf', 'bed'];

  @override
  void initState() {
    super.initState();
    Sound.i.enabled = widget.audio;
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_tick)..start();
    _load();
  }

  Future<void> _load() async {
    final a = await GameArt.load();
    final st = widget.persist ? await SettingsStore.load() : Settings();
    Progress loaded;
    var saved = false;
    if (widget.initial != null) {
      loaded = widget.initial!;
      saved = true;
    } else {
      try {
        saved = await ProgressStore.exists();
        loaded = await ProgressStore.load();
      } catch (_) {
        loaded = Progress();
      }
    }
    await a.applyLook(loaded.look);
    if (!mounted) return;
    setState(() {
      hasSave = saved;
      art = a;
      p = loaded;
      settings = st;
      _applySettings();
      world.decor = p.decor;
      RoomLayout.setPlan(RoomPlan.fromJson(p.furni));
      _applyFootprints();
      if (!RoomLayout.walkable(world.player.dx, world.player.dy)) world.player = RoomLayout.clampToFloor(world.player);
      _prepareRoom();
      if (!p.seenIntro && p.day == 1 && p.guideStep < 0) p.minute = 19 * 60; // 첫날은 이사 온 날 밤
      clock = p.minute.toDouble();
      world.startPose(Pose.desk); // 첫 화면: 책상에서 코딩 중
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    frame.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) _save();
  }

  Future<void> _save() async {
    if (!widget.persist || art == null) return;
    p.minute = clock.floor();
    p.lastSeenMs = DateTime.now().millisecondsSinceEpoch;
    try {
      await ProgressStore.save(p);
    } catch (_) {}
  }

  // ───────── 직접 움직이기 ─────────

  /// 조이스틱 입력 (화면 방향, 길이 0~1).
  Offset _pad = Offset.zero;

  /// 뛰기 버튼 (기본은 걷기).
  bool _running = false;

  /// 조이스틱으로 움직일 수 있는 때.
  bool get _canSteer =>
      started &&
      !creating &&
      panel == Panel.none &&
      act == null &&
      !world.decorating &&
      !world.doodling &&
      !world.inPov &&
      world.povAlpha <= 0 &&
      pendingArrive == null &&
      world.pose != Pose.sleep &&
      (town != null || world.pose != Pose.out);

  /// 컴퓨터에서는 방향키나 WASD 로도 걷는다.
  Offset _keyVector() {
    final k = HardwareKeyboard.instance.logicalKeysPressed;
    var x = 0.0, y = 0.0;
    if (k.contains(LogicalKeyboardKey.arrowLeft) || k.contains(LogicalKeyboardKey.keyA)) x -= 1;
    if (k.contains(LogicalKeyboardKey.arrowRight) || k.contains(LogicalKeyboardKey.keyD)) x += 1;
    if (k.contains(LogicalKeyboardKey.arrowUp) || k.contains(LogicalKeyboardKey.keyW)) y -= 1;
    if (k.contains(LogicalKeyboardKey.arrowDown) || k.contains(LogicalKeyboardKey.keyS)) y += 1;
    return Offset(x, y);
  }

  void _applyStick() {
    var v = _pad + _keyVector();
    if (v.distance > 1) v = v / v.distance;
    if (!_canSteer) v = Offset.zero;
    if (v.distance >= .18 && menuFor != null) setState(() => menuFor = null);
    world.stick = town == null ? v : Offset.zero;
    town?.stick = v;
    final k = HardwareKeyboard.instance.logicalKeysPressed;
    final run = _running || k.contains(LogicalKeyboardKey.shiftLeft) || k.contains(LogicalKeyboardKey.shiftRight);
    world.run = run;
    town?.run = run;
  }

  /// 물건 앞에 섰을 때 버튼에 쓰는 말.
  static const _actLabels = {
    'desk': '책상에 앉기',
    'guitar': '기타 들기',
    'shelf': '책장 보기',
    'coffee': '부엌 쓰기',
    'bed': '침대 쓰기',
    'radio': '라디오 켜기',
    'lamp': '스탠드 켜고 끄기',
    'plant': '화분 돌보기',
    'cat': '고양이 쓰다듬기',
    'window': '창밖 보기',
    'bath': '욕실 들어가기',
    'door': '현관으로 나가기',
  };

  /// 근처에 있는 물건 (집 안). 그 물건 앞자리에서 한 칸쯤 안이면 버튼이 뜬다.
  Hotspot? nearHotspot() {
    if (town != null || !_canSteer || menuFor != null) return null;
    // 앞자리에 가깝거나, 그 가구 바로 옆 칸에 서 있으면 '근처'다.
    final (px, py) = Iso.tileAt(world.player);
    String? bestId;
    var bd = 36.0;
    for (final h in RoomLayout.plan.hotspots) {
      var d = (h.stand - world.player).distance;
      final f = h.furniture;
      if (f != null) {
        for (final (tx, ty) in RoomLayout.plan.tilesOf(f)) {
          if ((tx - px).abs() <= 1 && (ty - py).abs() <= 1) d = min(d, 30);
        }
      }
      if (d < bd) {
        bd = d;
        bestId = h.id;
      }
    }
    return bestId == null ? null : hotspotById(bestId);
  }

  /// 근처에 있는 동네 장소.
  TownSpot? nearSpot() {
    final tw = town;
    if (tw == null || !_canSteer) return null;
    TownSpot? best;
    var bd = 30.0;
    for (final sp in townSpots()) {
      final d = (sp.stand - tw.player).distance;
      if (d < bd) {
        bd = d;
        best = sp;
      }
    }
    return best;
  }

  void _useNear() {
    Sound.i.play('tap', volume: .35);
    final sp = nearSpot();
    if (sp != null) {
      town!.walkTo(sp.stand, spot: sp.id);
      return;
    }
    final h = nearHotspot();
    if (h != null) world.goToHotspot(h);
  }

  List<Widget> _controls() => [
    Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: 170,
      child: ValueListenableBuilder(
        valueListenable: frame,
        builder: (context, _, _) {
          if (!_canSteer) return const SizedBox.shrink();
          final sp = nearSpot();
          final h = sp == null ? nearHotspot() : null;
          final label = sp != null
              ? (switch (sp.id) {
                  'home' => '집에 들어가기',
                  'park' => '벤치에 앉기',
                  'bus' => '버스 타기',
                  'exit' => '밖으로 나가기',
                  'busking' => '버스킹 하기',
                  _ => district.indoor ? _propLabel(sp.id, sp.label) : '${sp.label} 들어가기',
                })
              : (h != null ? (_actLabels[h.id] ?? '${h.label} 살펴보기') : null);
          return Stack(
            children: [
              Positioned(left: 14, bottom: 26, child: Joystick(onChange: (v) => _pad = v)),
              Positioned(
                right: 14,
                bottom: 18,
                child: Semantics(
                  button: true,
                  toggled: _running,
                  label: '뛰기',
                  child: PixelButton(
                    label: _running ? '뛰는 중' : '뛰기',
                    size: 11,
                    fill: _running ? Pal.green : Pal.paperDark,
                    onTap: () => setState(() => _running = !_running),
                  ),
                ),
              ),
              if (label != null)
                Positioned(
                  right: 14,
                  bottom: 62,
                  child: Semantics(
                    button: true,
                    label: label,
                    child: PixelButton(label: label, onTap: _useNear, size: 12),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  ];

  // ───────── 시간 ─────────

  void _tick(Duration elapsed) {
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, .1);
    _last = elapsed;
    _time += dt;
    if (_showFps) {
      _fpsFrames++;
      _fpsAcc += dt;
      if (_fpsAcc >= .5) {
        _fps = _fpsFrames / _fpsAcc;
        _fpsFrames = 0;
        _fpsAcc = 0;
      }
    }
    if (art == null) return;
    world.musicOn = started && Sound.i.enabled && Sound.i.musicOn;
    world.gear = p.owned;
    world.roomLevel = p.roomLevel;
    world.guitarBody = _guitarModel().body;
    _applyStick();
    world.update(dt);
    final tw = town;
    if (tw != null) {
      tw.update(dt);
      final spot = tw.arrivedAt;
      if (spot != null && panel == Panel.none && act == null) {
        tw.arrivedAt = null;
        _arriveTown(spot);
      }
    }
    _guideTick(dt);
    _introTick(dt);
    // 날씨: 1초마다 비 세기를 맞춘다
    _weatherIn -= dt;
    if (_weatherIn <= 0) {
      _weatherIn = 1;
      final r = started ? Weather.rainAt(p.day, clock) : .6;
      if ((r - rainNow).abs() > .01 || (r == 0) != (rainNow == 0)) {
        rainNow = r;
        Sound.i.weather = r == 0 ? 0 : (.4 + r * .8);
        Sound.i.setRainVolume(world.pose == Pose.sleep ? 1.6 : 1);
      }
    }
    if (started) {
      if (panel == Panel.none && act == null && world.pose != Pose.sleep && !world.decorating && !world.doodling) {
        clock += dt * DayClock.minutesPerSecond * settings.daySpeed;
        if (clock >= 26 * 60 && !p.allNightTonight) {
          // 새벽 2시가 넘도록 깨어 있으면 밤샘이 된다.
          p.allNightTonight = true;
          _toast('새벽 2시. 오늘은 밤을 새우는 중이에요');
        }
        if (clock >= _dayEnd) {
          clock = _dayEnd - 1.0;
          _endDay(slept: false);
        }
      }
      _passNeeds(dt);
      if (act != null) {
        act!.seconds -= dt;
        if (act!.seconds <= 0) {
          final a = act!;
          act = null;
          a.done();
          setState(() {});
        }
      }
      if (toastLeft > 0) {
        toastLeft -= dt;
        if (toastLeft <= 0) setState(() => toast = null);
      }
      if (thoughtLeft > 0) {
        thoughtLeft -= dt;
        if (thoughtLeft <= 0) setState(() => thought = null);
      }
      // 할 일이 끝나고 말풍선도 사라지면 잠시 뒤 방 전체로 돌아온다.
      final idleThere =
          (world.inPov || world.cam.focus != null) &&
          menuFor == null &&
          act == null &&
          thought == null &&
          panel == Panel.none &&
          pendingArrive == null &&
          !world.doodling &&
          (world.pose == Pose.idle);
      if (idleThere) {
        focusIdle += dt;
        if (focusIdle > 1.6) _leavePov();
      } else {
        focusIdle = 0;
      }
      // 눈높이 장면이 다 보이면 그 물건을 쓴다
      if (pendingArrive != null && world.povAlpha >= .99) {
        final id = pendingArrive!;
        pendingArrive = null;
        _doArrive(id);
      }
      final arrived = world.arrivedAt;
      if (arrived != null) {
        world.arrivedAt = null;
        _arrive(arrived);
      }
      saveIn -= dt;
      if (saveIn <= 0) {
        saveIn = 20;
        _save();
      }
    }
    if (fade != fadeTarget) {
      final step = dt * 2.2;
      fade = (fade - fadeTarget).abs() < step ? fadeTarget : fade + (fadeTarget > fade ? step : -step);
    }
    frame.value++;
  }

  void _spend(int minutes) {
    clock = min(_dayEnd - 1.0, clock + minutes);
    p.minute = clock.floor();
  }

  /// 흐른 시간만큼 배고픔·위생·피로가 바뀐다. 너무 지치면 쓰러진다.
  void _passNeeds(double dt) {
    // 새 날 아침이거나 불러오기처럼 시계가 크게 바뀌었으면 그 사이는 세지 않는다.
    if (clock < _needAt || clock - _needAt > 8 * 60) _needAt = clock;
    final d = clock - _needAt;
    if (d >= 1) {
      if (world.pose == Pose.sleep) {
        Survival.sleep(p, d / 60);
      } else {
        Survival.pass(p, d);
      }
      _needAt = clock;
    }
    if (panel != Panel.none || act != null || world.pose == Pose.sleep) return;
    if (Survival.collapsed(p)) {
      _collapse();
      return;
    }
    _complainIn -= dt;
    if (_complainIn <= 0) {
      _complainIn = 25;
      final c = Survival.complaint(p);
      if (c != null && thought == null) _say(c);
    }
  }

  /// 피로가 끝까지 차서 그 자리에 쓰러져 잠든다.
  void _collapse() {
    p.changeCondition(-20);
    p.changeMental(-10);
    p.flags.add('collapsed');
    _toast('너무 지쳐서 쓰러지듯 잠들었어요');
    _endDay(slept: true);
  }

  void _say(String text, {double seconds = 3.2}) {
    setState(() {
      thought = text;
      thoughtLeft = seconds;
    });
  }

  void _refreshMarkers() {
    world.showMarkers = started;
    world.hintIds.clear();
    if (p.day != 1) return;
    for (final id in _firstDayHints) {
      if (!visited.contains(id)) world.hintIds.add(id);
    }
  }

  void _applySettings() {
    Sound.i.sfxVolume = settings.sfx;
    Sound.i.rainLevel = settings.rain;
    Sound.i.setRainVolume(world.pose == Pose.sleep ? 1.6 : 1);
    Sound.i.setMusic(settings.music);
    world.cam.enabled = settings.closeUp;
    if (!settings.closeUp && world.inPov) {
      world.exitPov();
      world.cam.focus = null;
    }
    world.arrowsAlways = settings.arrowsAlways;
  }

  void _settingsChanged() {
    setState(_applySettings);
    if (widget.persist) SettingsStore.save(settings);
  }

  void _openSettings() {
    if (!started || world.decorating) return;
    Sound.i.play('page', volume: .4);
    setState(() {
      menuFor = null;
      panel = Panel.settings;
    });
  }

  Future<void> _resetProgress() async {
    // 처음부터: 캐릭터부터 다시 만든다. 다 만들면 지금 저장이 새것으로 바뀐다.
    setState(() {
      panel = Panel.none;
      started = false;
      creating = true;
      world.cam.focus = null;
      world.exitPov();
      world.startPose(Pose.desk);
    });
  }

  /// 새 게임: 만든 캐릭터로 이사 온 첫날 밤부터.
  Future<void> _beginNew(Look look) async {
    // 새 게임은 가진 게 거의 없이 시작한다 (박스 책상, 낡은 노트북, 바닥 매트리스).
    final fresh = Progress()
      ..look = look
      ..poorStart = true
      ..money = 10
      ..food = 3
      ..guideStep = 0
      ..hunger = 45
      ..hygiene = 35
      ..fatigue = 15;
    await art!.applyLook(look);
    if (!mounted) return;
    setState(() {
      creating = false;
      confirmNew = false;
      hasSave = true;
      p = fresh;
      world.decor = p.decor;
      RoomLayout.setPlan(RoomPlan.fromJson(p.furni));
      _applyFootprints();
      if (!RoomLayout.walkable(world.player.dx, world.player.dy)) world.player = RoomLayout.clampToFloor(world.player);
      clock = p.minute.toDouble();
      coffeeToday = 0;
      petInspiredToday = 0;
      duckToday = false;
      visited.clear();
      panel = Panel.none;
      world.cam.focus = null;
      world.exitPov();
      pendingArrive = null;
      world.standUp();
      world.player = Iso.center(3, 5);
      fresh.minute = 8 * 60; // 이사 온 다음 날 아침, 알람에 깨어난다
      clock = fresh.minute.toDouble();
      eventQueue.clear();
      event = null;
      ending = null;
      place = null;
    });
    _prepareRoom();
    _start();
    await _save();
  }

  Future<void> _continue() async {
    await art!.applyLook(p.look);
    if (!mounted) return;
    _start();
  }

  void _openTitleSettings() {
    Sound.i.play('page', volume: .4);
    setState(() => panel = Panel.settings);
  }

  // ───────── 초반 알림 가이드 ─────────

  /// 지금 진행 중인 가이드 알림 (없으면 null).
  GuideStep? get _guide =>
      settings.guide && p.guideStep >= 0 && p.guideStep < guideSteps.length ? guideSteps[p.guideStep] : null;

  /// 무언가 했다는 신호. 지금 알림의 할 일이면 끝내고 다음 알림을 준비한다.
  void _guideHit(String kind, String what) {
    final g = _guide;
    if (g == null || !g.hit(kind, what)) return;
    p.guideStep++;
    if (g.reward > 0) p.earn(g.reward);
    Sound.i.play('coin', volume: .4);
    _guideOpen = false;
    _guideWait = 2.4;
    _walkAcc = 0;
    _runAcc = 0;
    _toast(g.reward > 0 ? '완료! ${g.done} +${g.reward}코인' : '완료! ${g.done}');
    _save();
  }

  void _guideTick(double dt) {
    final g = _guide;
    if (g == null || !started || introStep >= 0) return;
    final pos = town?.player ?? world.player;
    final last = _lastPos;
    if (last != null) {
      final d = (pos - last).distance;
      if (d < 30) {
        _walkAcc += d;
        if (_running) _runAcc += d;
      }
    }
    _lastPos = pos;
    if (g.id == 'walk' && _walkAcc > 70) _guideHit('walked', '');
    if (g.id == 'run' && _runAcc > 50) _guideHit('ran', '');
    if (_guideOpen) {
      _guideOpenFor -= dt;
      if (_guideOpenFor <= 0) setState(() => _guideOpen = false);
    } else if (_guideWait > 0 && panel == Panel.none && act == null && menuFor == null) {
      _guideWait -= dt;
      if (_guideWait <= 0 && toast != null && toastLeft > .8) {
        _guideWait = .2; // 완료 알림이 거의 사라질 때 다음 알림
      } else if (_guideWait <= 0) {
        Sound.i.play('page', volume: .5);
        setState(() {
          _guideOpen = true;
          _guideOpenFor = 8;
        });
      }
    }
  }

  /// 가이드 화살표가 가리킬 화면 자리.
  Offset? _guideTargetScreen(GuideStep g) {
    final t = g.target;
    if (t == null) return null;
    final tw = town;
    if (t.startsWith('spot:')) {
      if (tw == null || district.indoor) return null;
      final id = t.substring(5);
      final sp = townSpots().where((x) => x.id == id).toList();
      if (sp.isEmpty) return null;
      return tw.toScreen(sp.first.stand + const Offset(0, -24));
    }
    if (tw != null || world.inPov || world.decorating) return null;
    final h = hotspotById(t);
    if (h == null) return null;
    return world.cam.rectToScreen(h.tap).topCenter;
  }

  List<Widget> _guideViews() {
    final g = _guide;
    if (g == null || _guideWait > 0 || panel != Panel.none || world.decorating) return const [];
    final (icon, color) = guideSenders[g.from] ?? ('!', 0xff2a2230);
    Widget badge(double size) => Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Color(color),
        border: Border.all(color: Pal.ink),
      ),
      child: Text(icon, style: px(size * .5, bold: true, color: const Color(0xfff6eedd))),
    );
    return [
      Positioned.fill(
        child: IgnorePointer(
          child: ValueListenableBuilder(
            valueListenable: frame,
            builder: (context, _, _) {
              final at = _guideTargetScreen(g);
              if (at == null || menuFor != null) return const SizedBox.shrink();
              return CustomPaint(painter: _GuideArrow(at, _time));
            },
          ),
        ),
      ),
      if (_guideOpen)
        Positioned(
          top: 8,
          left: 176,
          right: 176,
          child: GestureDetector(
            onTap: () => setState(() => _guideOpen = false),
            child: Semantics(
              button: true,
              label: '알림 ${g.title}',
              child: PixelBox(
                fill: Pal.paper,
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    badge(26),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${g.from} · 지금', style: px(9, color: Pal.inkSoft, height: 1.2)),
                          Text(g.title, style: px(13, bold: true, height: 1.3)),
                          Text(g.body, style: px(10, height: 1.4)),
                          const SizedBox(height: 3),
                          Text('할 일 · ${g.todo}', style: px(10, bold: true, color: Pal.teal, height: 1.35)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        )
      else
        Positioned(
          left: 8,
          top: 50,
          child: GestureDetector(
            onTap: () => setState(() {
              _guideOpen = true;
              _guideOpenFor = 8;
            }),
            child: Semantics(
              button: true,
              label: '할 일 ${g.todo}',
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 250),
                child: PixelBox(
                  fill: Pal.note,
                  padding: const EdgeInsets.fromLTRB(5, 4, 7, 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      badge(16),
                      const SizedBox(width: 5),
                      Flexible(child: Text(g.todo, style: px(10, bold: true, height: 1.3))),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
    ];
  }

  // ───────── 새 게임 인트로 ─────────

  static const _introLines = [
    '삐비빅— 삐비빅— 삐비빅—',
    '...으음. 벌써 아침이야?',
    '낯선 천장. 아, 어제 이 원룸으로 이사 왔지.',
    '책상 위 낡은 노트북. 어젯밤 켜 둔 코드가 그대로 떠 있어요.',
    '그래. 나는 개발자다.',
    '아직은 컴공 학생이지만, 오늘부터 하루씩. 진짜 개발자가 되어 보자.',
  ];

  void _startIntro() {
    world.player = _standOf('bed');
    world.startPose(Pose.sleep);
    world.cam.focus = 'bed';
    introT = 0;
    _lids = 0;
    Sound.i.play('tap', volume: .6);
    setState(() => introStep = 0);
  }

  void _introNext() {
    if (introStep < 0) return;
    if (introT < .35) return; // 빨리 두 번 누르면 넘어가지 않게
    Sound.i.play('page', volume: .35);
    final next = introStep + 1;
    if (next >= _introLines.length) {
      _endIntro();
      return;
    }
    if (next == 3) world.cam.focus = 'desk';
    if (next == 4) world.cam.focus = null;
    setState(() {
      introStep = next;
      introT = 0;
    });
  }

  void _endIntro() {
    if (introStep < 0) return;
    world.cam.focus = null;
    world.standUp();
    world.player = _standOf('bed');
    world.facing = Facing.front;
    _lids = 1;
    _guideWait = 1.4;
    setState(() => introStep = -1);
    _say('좋아, 일단 일어나자.', seconds: 2.6);
    _save();
  }

  void _introTick(double dt) {
    if (introStep < 0) return;
    introT += dt;
    final target = switch (introStep) {
      0 => 0.0,
      1 => introT < .5 ? .25 : (introT < .7 ? .05 : .45), // 한 번 깜빡
      _ => 1.0,
    };
    _lids += (target - _lids) * (1 - exp(-dt * 3.2));
  }

  Widget _introView() {
    final line = _introLines[introStep.clamp(0, _introLines.length - 1)];
    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _introNext,
        child: ValueListenableBuilder(
          valueListenable: frame,
          builder: (context, _, _) {
            final shake = introStep == 0 ? sin(_time * 38) * 2.5 : 0.0;
            return Stack(
              children: [
                Positioned.fill(child: CustomPaint(painter: _Eyelids(_lids))),
                if (introStep == 0)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 110,
                    child: Center(
                      child: Transform.translate(
                        offset: Offset(shake, 0),
                        child: PixelBox(
                          fill: const Color(0xff2a2836),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('08:00', style: px(26, bold: true, color: const Color(0xfff6eedd))),
                              Text('알람 · 1교시 전에 일어나기', style: px(10, color: const Color(0xffb8b0c8))),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                if (introStep == 4)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 96,
                    child: Opacity(
                      opacity: (introT * 1.5).clamp(0.0, 1.0),
                      child: Center(
                        child: Text(
                          '나는 개발자다.',
                          style: px(30, bold: true, color: const Color(0xfff6eedd)).copyWith(
                            shadows: const [Shadow(color: Color(0xff1c1826), offset: Offset(2, 2))],
                          ),
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  left: 130,
                  right: 130,
                  bottom: 22,
                  child: PixelBox(
                    fill: Pal.paper,
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(line, style: px(13, height: 1.45)),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Opacity(
                            opacity: .5 + .5 * sin(_time * 4).abs(),
                            child: Text('눌러서 계속 ▼', style: px(9, color: Pal.inkSoft)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 12,
                  child: PixelButton(label: '건너뛰기', onTap: _endIntro, size: 10, fill: Pal.paperDark),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ───────── 입력 ─────────

  void _start() {
    _needAt = clock;
    p.onLog = _guideHit;
    _guideWait = 1.5;
    _guideOpen = false;
    setState(() {
      started = true;
      world.standUp();
      _refreshMarkers();
    });
    Sound.i.start();
    final income = p.idleIncome(DateTime.now().millisecondsSinceEpoch);
    if (income > 0) {
      p.earn(income);
      _say('없는 동안 사이드 프로젝트가 $income코인을 벌었어요.', seconds: 4);
    } else if (!p.seenIntro) {
      p.seenIntro = true;
      if (p.guideStep == 0) {
        _startIntro();
      } else {
        _say('이사 온 첫날 밤. 비가 오네. 뭐부터 해 볼까?', seconds: 4.5);
      }
    } else {
      _say('D${p.day}, ${DayClock.format(clock.floor())}. 천천히 시작하자.');
    }
  }

  /// 화면에서 누른 곳 (360 x 720 가상 좌표).
  void _tapScreen(Offset screen) {
    final tw = town;
    if (tw != null) {
      if (!started || panel != Panel.none || act != null) return;
      final at = tw.toTown(screen);
      final spot = townSpotAt(at);
      Sound.i.play('tap', volume: .3);
      if (spot != null) {
        tw.walkTo(spot.stand, spot: spot.id);
      } else {
        tw.walkTo(at);
      }
      return;
    }
    if (world.inPov || world.povAlpha > 0) {
      // 눈높이 장면에서는 창 낙서 말고는 아래 카드와 돌아가기 버튼으로만 움직인다.
      if (world.doodling) _doodle(screen, newStroke: true);
      return;
    }
    _tapRoom(world.cam.toRoom(screen));
  }

  /// 창문 낙서. 눈높이 장면이면 큰 창, 아니면 방의 작은 창에 그린다.
  void _doodle(Offset screen, {bool newStroke = false}) {
    if (world.povScene == 'window') {
      world.doodleAt(ScenePainter.screenToPov('window', screen), glass: ScenePainter.povGlass, newStroke: newStroke);
    } else {
      world.doodleAt(world.cam.toRoom(screen), newStroke: newStroke);
    }
  }

  /// 눈높이 장면에서 나와 방 전체로 돌아온다.
  void _leavePov() {
    focusIdle = 0;
    pendingArrive = null;
    world.exitPov();
    world.cam.focus = null;
    if (world.pose == Pose.guitar || world.pose == Pose.desk || world.pose == Pose.look) {
      world.standUp();
    }
    if (mounted) setState(() => menuFor = null);
  }

  void _tapRoom(Offset at, {Hotspot? direct}) {
    if (!started) return;
    if (pendingArrive != null) return;
    if (act != null || world.decorating) return;
    if (world.doodling) {
      world.doodleAt(at, newStroke: true);
      return;
    }
    if (menuFor != null) {
      setState(() => menuFor = null);
    }
    if (world.pose == Pose.sleep || world.pose == Pose.out) return;
    if (world.pose == Pose.guitar || world.pose == Pose.desk) {
      world.standUp();
    }
    Sound.i.play('tap', volume: .35);
    final h = direct ?? hotspotAt(at);
    if (h != null) {
      world.goToHotspot(h);
      return;
    }
    world.walkTo(at);
  }

  /// 물건 앞에 서는 자리 (가구를 옮기면 바뀐다).
  Offset _standOf(String id) => hotspotById(id)?.stand ?? Iso.center(3, 5);

  void _arrive(String id) {
    visited.add(id);
    _refreshMarkers();
    if (id == 'desk') {
      world.player = _standOf('desk');
      world.startPose(Pose.desk);
    }
    if (settings.closeUp && art?.pov[id] != null) {
      // 물건 쪽으로 다가가다가, 캐릭터 눈으로 본 장면으로 바뀐다.
      world.cam.focus = id;
      world.enterPov(id);
      pendingArrive = id;
    } else {
      _doArrive(id);
    }
  }

  void _doArrive(String id) {
    switch (id) {
      case 'desk':
        setState(() => panel = Panel.desk);
        Sound.i.play('page', volume: .4);
      case 'shelf':
        setState(() => panel = Panel.notebook);
        Sound.i.play('page', volume: .5);
      case 'radio':
        Sound.i.nextTrack().then((name) => _say('라디오: $name'));
        if (!Sound.i.enabled) _say('라디오가 잔잔하게 흘러요.');
      case 'lamp':
        world.floorLamp = !world.floorLamp;
        Sound.i.play('tap', volume: .5);
        _say(world.floorLamp ? '스탠드를 켰어요. 포근해요.' : '스탠드를 껐어요.');
      default:
        setState(() => menuFor = id);
    }
  }

  List<_MenuItem> _menu(String id) {
    final late = clock >= 21 * 60;
    switch (id) {
      case 'coffee':
        return [
          if (Survival.upgraded(p, 'coffee')) _MenuItem('커피 내리기 · 15분', _coffee),
          _MenuItem(
            p.food > 0 ? '밥 해 먹기 · 30분 (냉장고 ${p.food}끼)' : '냉장고가 비었어요 (모니터 상점에서 장보기)',
            p.food > 0 ? _eat : () => setState(() => menuFor = null),
          ),
          _MenuItem('라면 끓이기 · ${Survival.ramenPrice}코인 · 15분', _ramen),
        ];
      case 'bath':
        return [
          _MenuItem('샤워하기 · 20분', _shower),
          if (p.sick && p.medicine > 0) _MenuItem('감기약 먹기 (${p.medicine}개)', _medicine),
        ];
      case 'guitar':
        return [_MenuItem('기타 연주하기', _openGuitar), _MenuItem('가볍게 몇 곡 · 30분', _guitar)];
      case 'bed':
        return [if (late || p.fatigue >= 60) _MenuItem('잠자기 · 아침까지', _sleep), _MenuItem('낮잠 · 1시간 30분', _nap)];
      case 'window':
        return [_MenuItem('비 구경하기 · 10분', _watchRain), _MenuItem('김 서린 유리에 낙서하기', _startDoodle)];
      case 'door':
        return [_MenuItem('밖으로 나가기 · 동네를 걸어요', _goTown)];
      case 'plant':
        return [_MenuItem('물 주기', _water)];
      case 'cat':
        return [_MenuItem('쓰다듬기', _pet), _MenuItem('고양이에게 고민 말하기', _duckTalk)];
    }
    return const [];
  }

  // ───────── 쉬는 활동 ─────────

  void _rest(int condition, {bool inspire = true}) {
    p.changeCondition((condition * restBonus(p)).round());
    p.todayRest++;
    if (inspire) p.gainInspire();
  }

  void _coffee() {
    setState(() => menuFor = null);
    world.startPose(Pose.coffee);
    world.facing = Facing.back;
    Sound.i.play('coffee');
    act = TimedActivity(2.6, () {
      coffeeToday++;
      p.coffeeCount++;
      world.pose = Pose.idle;
      world.facing = Facing.front;
      _spend(15);
      if (coffeeToday > 3) {
        p.changeCondition(-6);
        _say('오늘 $coffeeToday잔째... 심장이 두근거려요. 물을 마실까.');
      } else {
        _rest(12 + coffeeExtra(p));
        p.log('coffee');
        p.changeMental(2);
        _say(_pick(const ['따뜻하다. 머리가 맑아졌어요. 영감 +1', '원두 향이 좋아요. 영감 +1', '한 모금. 아까 막힌 부분이 떠올라요. 영감 +1']));
      }
      _save();
    });
  }

  void _eat() {
    setState(() => menuFor = null);
    if (!Survival.eat(p)) return;
    world.startPose(Pose.coffee);
    world.facing = Facing.back;
    Sound.i.play('coffee', volume: .5);
    act = TimedActivity(2.4, () {
      world.pose = Pose.idle;
      world.facing = Facing.front;
      _spend(30);
      p.log('eat');
      p.changeMental(2);
      _say(_pick(const ['따뜻한 밥 한 끼. 든든해요.', '계란 하나 얹었더니 맛있어요.', '배가 부르니 기분도 좋아요.']));
      _save();
    });
  }

  void _ramen() {
    setState(() => menuFor = null);
    if (!Survival.ramen(p)) {
      _say('라면 살 돈도 없어요... 외주를 하나 해 볼까.');
      return;
    }
    world.startPose(Pose.coffee);
    world.facing = Facing.back;
    Sound.i.play('coffee', volume: .5);
    act = TimedActivity(2, () {
      world.pose = Pose.idle;
      world.facing = Facing.front;
      _spend(15);
      p.log('ramen');
      _say(_pick(const ['후루룩. 국물까지 다 마셨어요.', '라면은 언제나 맛있어요. 내일은 밥을 먹어야지.']));
      _save();
    });
  }

  void _shower() {
    setState(() => menuFor = null);
    world.pose = Pose.out;
    fadeTarget = .7;
    Sound.i.play('door', volume: .4);
    act = TimedActivity(2.4, () {
      fadeTarget = 0;
      world.pose = Pose.idle;
      world.player = _standOf('bath');
      world.facing = Facing.front;
      Survival.shower(p);
      _spend(20);
      p.log('shower');
      _say(_pick(const ['개운해요. 새사람이 된 기분이에요.', '따뜻한 물에 피로가 조금 풀렸어요.']));
      _save();
    });
  }

  void _medicine() {
    setState(() => menuFor = null);
    if (Survival.takeMedicine(p)) _say('감기약을 먹었어요. 푹 자면 내일은 나을 거예요.');
    _save();
  }

  /// 기타를 들고 직접 연주한다 (코드 스트로크, 연습곡, 리프).
  void _openGuitar() {
    setState(() {
      menuFor = null;
      world.player = _standOf('guitar');
      world.startPose(Pose.guitar);
      panel = Panel.guitar;
    });
  }

  GuitarModel? _guitarOf(String id) {
    for (final g in guitarModels) {
      if (g.id == id) return g;
    }
    return null;
  }

  /// 지금 드는 기타. 고른 게 없으면 가진 것 중 가장 좋은 것.
  GuitarModel _guitarModel() {
    if (p.guitar.isNotEmpty && (owns(p, p.guitar))) return guitarModel(p.guitar);
    GuitarModel best = guitarModels.first;
    for (final g in guitarModels) {
      if (owns(p, g.id)) best = g;
    }
    return best;
  }

  void _closeGuitar(int seconds, int xpGain, String summary, Set<String> techs) {
    final before = guitarLevelOf(p.guitarXp);
    final firstTech = techs.difference(p.techniques);
    p.techniques.addAll(techs);
    p.guitarXp += xpGain;
    p.guitarCount++;
    p.log('guitar');
    final minutes = (seconds * 1.5).round().clamp(10, 120);
    p.changeMental(4 + min(6, xpGain));
    _rest(6 + min(8, seconds ~/ 20));
    _spend(minutes);
    world.standUp();
    setState(() => panel = Panel.none);
    _leavePov();
    final after = guitarLevelOf(p.guitarXp);
    _say(
      after > before
          ? '$summary 기타 실력이 Lv.$after가 됐어요!'
          : (firstTech.isNotEmpty
                ? '$summary 새로 익힌 주법: ${firstTech.map((t) => techniqueNames[t]).join(', ')}'
                : summary),
      seconds: 3.8,
    );
    _checkAch();
    _save();
  }

  void _guitar() {
    setState(() => menuFor = null);
    world.player = _standOf('guitar');
    world.startPose(Pose.guitar);
    Sound.i.play('guitar', volume: .6);
    p.guitarCount++;
    p.log('guitar');
    p.changeMental(8);
    _rest(10);
    _spend(30);
    _say('창밖 빗소리에 맞춰 코드를 짚어요. 영감 +1', seconds: 3.5);
    _save();
  }

  void _nap() {
    setState(() => menuFor = null);
    world.cam.focus = 'bed';
    world.startPose(Pose.sleep);
    fadeTarget = .55;
    Sound.i.play('sleep', volume: .5);
    Sound.i.setRainVolume(1.6);
    act = TimedActivity(3.6, () {
      fadeTarget = 0;
      world.standUp();
      Sound.i.setRainVolume(1);
      _spend(90);
      _needAt = clock;
      Survival.sleep(p, 1.5);
      _rest(25);
      p.log('nap');
      p.changeMental(3);
      _say('푹 잤다. 개운해요. 컨디션 +25');
      _save();
    });
  }

  void _sleep() {
    setState(() => menuFor = null);
    world.cam.focus = 'bed';
    world.startPose(Pose.sleep);
    fadeTarget = .85;
    Sound.i.play('sleep', volume: .5);
    act = TimedActivity(2.4, () => _endDay(slept: true));
  }

  void _watchRain() {
    setState(() => menuFor = null);
    world.facing = Facing.back;
    world.pose = Pose.look;
    act = TimedActivity(3, () {
      world.pose = Pose.idle;
      _spend(10);
      _rest(5);
      p.log('rain');
      p.changeMental(4);
      _say(_pick(const ['빗방울이 유리에 줄을 그어요. 영감 +1', '건너편 창문에도 누가 코딩하고 있나 봐요. 영감 +1', '빗소리를 듣다 보니 마음이 차분해졌어요. 영감 +1']));
    });
  }

  void _startDoodle() {
    setState(() {
      menuFor = null;
      world.facing = Facing.back;
      world.startDoodle();
    });
    Sound.i.play('tap', volume: .3);
    _say('후~ 하고 불었더니 유리가 뿌예졌어요.', seconds: 2.4);
  }

  void _finishDoodle() {
    final drew = world.strokes.isNotEmpty;
    setState(() => world.doodling = false);
    _spend(10);
    if (drew) {
      _rest(4);
      p.doodles++;
      p.log('doodle');
      p.changeMental(4);
      _checkAch();
      _say(_pick(const ['그림 너머로 비가 보여요. 영감 +1', '내일은 맑았으면. 영감 +1', '김이 걷히면 그림도 사라지겠죠. 영감 +1']));
    } else {
      _say('그냥 멍하니 보고 있었어요.');
    }
    _save();
  }

  List<Widget> _doodleBar() {
    return [
      Positioned(
        left: 150,
        right: 150,
        bottom: 16,
        child: PixelBox(
          fill: Pal.paper,
          padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('김 서린 창문', style: px(13, bold: true)),
                    const SizedBox(height: 2),
                    Text('유리 위를 손가락으로 문질러 그려요.', style: px(10, color: Pal.inkSoft)),
                  ],
                ),
              ),
              PixelButton(
                label: '다시',
                onTap: () => setState(() => world.strokes.clear()),
                size: 11,
                fill: Pal.paperDark,
              ),
              const SizedBox(width: 6),
              PixelButton(label: '다 했어요', onTap: _finishDoodle, size: 11),
            ],
          ),
        ),
      ),
    ];
  }

  void _water() {
    setState(() => menuFor = null);
    world.emit(
      'spark',
      furniturePoint(RoomLayout.plan, 'plant', .5, .5, 40) ?? _standOf('plant'),
      count: 6,
      spread: 20,
    );
    world.emitPov('spark', const Offset(180, 300), count: 10, spread: 160);
    p.changeCondition(2);
    _say('잎이 반짝여요. 너도 쑥쑥 자라라.');
  }

  void _pet() {
    setState(() => menuFor = null);
    world.petCat();
    world.emitPov('heart', const Offset(150, 290), count: 3, spread: 70);
    Sound.i.play('purr');
    p.petCount++;
    p.changeCondition(6 + petExtra(p));
    if (!p.todayLog.contains('pet|')) p.log('pet');
    p.changeMental(6);
    _checkAch();
    if (petInspiredToday < catInspirePerDay(p)) {
      petInspiredToday++;
      p.gainInspire();
      _say('골골골... 고양이가 눈을 감아요. 영감 +1');
    } else {
      _say(_pick(const ['골골골...', '고양이가 손에 머리를 비벼요.', '꼬리가 살랑살랑.']));
    }
  }

  void _duckTalk() {
    setState(() => menuFor = null);
    world.petCat();
    world.emitPov('heart', const Offset(150, 290), count: 2, spread: 50);
    if (!duckToday) {
      duckToday = true;
      p.gainInspire();
      _say('고양이에게 설명하다 보니 답이 보였어요. (러버덕 디버깅) 영감 +1', seconds: 4);
    } else {
      _say('고양이가 하품을 해요. 오늘은 들을 만큼 들었대요.');
    }
  }

  String _pick(List<String> list) => list[world.rnd.nextInt(list.length)];

  // ───────── 하루 끝 ─────────

  void _endDay({required bool slept}) {
    if (panel == Panel.summary) return;
    sleptTonight = slept;
    if (slept) _guideHit('slept', '');
    if (!slept) {
      world.startPose(Pose.sleep);
      fadeTarget = .85;
    }
    world.cam.focus = 'bed';
    setState(() {
      panel = Panel.summary;
      menuFor = null;
    });
  }

  void _nextMorning() {
    // 한 해의 마지막 밤이면 엔딩부터.
    if (yearEndsTonight(p) && ending == null) {
      final e = recordEnding(p);
      _checkAch();
      _save();
      setState(() {
        ending = e;
        panel = Panel.ending;
      });
      Sound.i.play('ok', volume: .6);
      return;
    }
    ending = null;
    p.diary[p.day] = writeDiary(p);
    if (p.diary.length > 30) p.diary.remove(p.diary.keys.reduce(min));
    // 잔 시간만큼 피로가 풀린다 (밤새웠으면 그대로).
    if (sleptTonight) {
      final hours = ((24 + 8) * 60 - clock).clamp(3 * 60, 11 * 60) / 60;
      Survival.sleep(p, hours.toDouble());
    } else {
      Survival.pass(p, 120);
    }
    p.newDay(slept: sleptTonight);
    if (sleptTonight && Survival.upgraded(p, 'bed') && p.poorStart) p.changeCondition(10);
    if (Survival.upgraded(p, 'shelf') && p.poorStart) p.gainInspire();
    final gotSick = Survival.rollSick(p, Random(p.day * 131 + p.allNighters));
    if (p.sick) p.condition = min(p.condition, 50);
    _needAt = p.minute.toDouble();
    final appNews = simulateAppsDay(p, Random(p.day * 7919));
    monitorApp = null;
    activeJob = null;
    clock = p.minute.toDouble();
    coffeeToday = 0;
    petInspiredToday = 0;
    duckToday = false;
    fadeTarget = 0;
    town = null;
    district = homeDistrict;
    busHere = 'home';
    _outside = null;
    world.standUp();
    world.player = _standOf('bed');
    world.cam.focus = null;
    world.exitPov();
    _refreshMarkers();
    setState(() => panel = Panel.none);
    Sound.i.play('ok', volume: .4);
    _say(
      gotSick
          ? 'D${p.day} 아침. 몸이 으슬으슬해요... 감기에 걸렸나 봐요.'
          : (p.sick ? 'D${p.day} 아침. 아직 몸이 무거워요.' : 'D${p.day} 아침. 비는 아직 와요. 오늘도 천천히.'),
    );
    final teamNews = teamDay(p, Random(p.day * 977));
    if (appNews != null) {
      _toast(appNews);
    } else if (teamNews != null) {
      _toast(teamNews);
    }
    // 팀 프로젝트 발표 날이면 그것부터.
    if (teamDue(p)) {
      final t = p.team!;
      final k = teamKindOf(t.kind);
      setState(() {
        event = LifeEvent(
          'team_done',
          '${k.title} 발표 날',
          (p) =>
              '드디어 발표 날이에요. 진행 ${t.points}/${k.target}, 완성도 ${t.quality}. 함께한 ${t.members.keys.map((id) => personById(id).name).join(', ')}도 긴장한 얼굴이에요.',
          [
            EventChoice('발표하러 가기', '결과에 따라 코인과 사이가 달라져요', (p, r) {
              final (text, beats) = finishTeam(p);
              _queueStories(beats);
              return (text, 90);
            }),
          ],
        );
        eventResult = null;
        panel = Panel.event;
      });
      _checkAch();
      _save();
      return;
    }
    // 아침 사건 (달력 행사나 랜덤 사건)
    final ev = morningEvent(p, Random(p.day * 31 + p.pastEvents.length));
    if (ev != null) {
      rememberEvent(p, ev.id);
      setState(() {
        event = ev;
        eventResult = null;
        panel = Panel.event;
      });
    }
    _checkAch();
    _save();
  }

  void _chooseEvent(EventChoice c) {
    final (text, minutes) = c.apply(p, Random(p.day * 131 + p.pastEvents.length));
    if (minutes > 0) _spend(minutes);
    Sound.i.play('ok', volume: .5);
    _checkAch();
    _save();
    setState(() => eventResult = text);
  }

  // ───────── 이야기 카드 ─────────

  void _queueStories(List<StoryBeat> beats) {
    if (beats.isEmpty) return;
    for (final b in beats) {
      final who = personById(b.person);
      eventQueue.add(
        LifeEvent('story:${b.key}', '${jo(who.name, '과', '와')}의 이야기 · ${b.title}', (_) => b.text, [
          EventChoice('고마워', '', (p, r) => (b.gift, 0)),
        ]),
      );
    }
    final first = personById(beats.first.person);
    _toast(
      '${jo(first.name, '과', '와')} 「${bondLabel(p, first.id)}」${jo(bondLabel(p, first.id), '이', '가').substring(bondLabel(p, first.id).length)} 됐어요',
    );
    _checkAch();
    _save();
    _pumpEvents();
  }

  /// 방에 아무 창도 없을 때 기다리던 이야기 카드를 하나 띄운다.
  void _pumpEvents() {
    if (eventQueue.isEmpty || panel != Panel.none || !started) return;
    final e = eventQueue.removeAt(0);
    setState(() {
      event = e;
      eventResult = null;
      panel = Panel.event;
    });
  }

  // ───────── 집 밖으로 ─────────

  void _doPlace(PlaceAction a) {
    if (place == 'bus') {
      _rideBus(a);
      return;
    }
    final pl = placeById(place!);
    final now = clock.floor();
    if (a.when != null && !a.when!(p)) {
      setState(() => placeResult = a.why?.call(p) ?? '지금은 할 수 없어요.');
      return;
    }
    if (now + a.minutes + travelMinutes > _dayEnd) {
      setState(() => placeResult = '그걸 하면 집에 너무 늦게 가요. 오늘은 여기까지.');
      return;
    }
    if (now + a.minutes > pl.closes) {
      setState(() => placeResult = '곧 문 닫을 시간이에요. ${DayClock.format(pl.closes)}에 닫아요.');
      return;
    }
    final (text, beats) = a.apply(p, Random(p.day * 53 + now + a.id.length));
    _spend(a.minutes);
    Sound.i.play('ok', volume: .4);
    setState(() => placeResult = text);
    _guideHit('place', a.id);
    if (beats.isNotEmpty) {
      for (final b in beats) {
        eventQueue.add(
          LifeEvent('story:${b.key}', '${jo(personById(b.person).name, '과', '와')}의 이야기 · ${b.title}', (_) => b.text, [
            EventChoice('고마워', '', (p, r) => (b.gift, 0)),
          ]),
        );
      }
      _toast('${jo(personById(beats.first.person).name, '과', '와')} 더 친해졌어요. 집에 가면 이야기가 열려요');
    }
    _checkAch();
    _save();
  }

  /// 버스를 타고 다른 구역으로.
  void _rideBus(PlaceAction a) {
    if (!(a.when?.call(p) ?? true)) {
      setState(() => placeResult = a.why?.call(p) ?? '지금은 갈 수 없어요.');
      return;
    }
    if (p.money < busFare) {
      setState(() => placeResult = '버스비 $busFare코인이 없어요. 걸어서는 너무 멀어요.');
      return;
    }
    if (clock.floor() + busMinutes + travelMinutes > _dayEnd) {
      setState(() => placeResult = '막차가 끊겼어요. 오늘은 집에 가요.');
      return;
    }
    p.money -= busFare;
    _spend(busMinutes);
    Sound.i.play('door', volume: .4);
    final to = districtById(a.id);
    p.log('go', to.name);
    setState(() {
      place = null;
      placeResult = null;
      panel = Panel.none;
    });
    fadeTarget = 1;
    act = TimedActivity(1.2, () {
      fadeTarget = 0;
      district = to;
      busHere = to.id;
      setState(() => town = TownWalk()..facing = Facing.front);
      _say(to.id == 'home' ? '우리 동네로 돌아왔어요. 익숙한 골목.' : '${to.name}에 내렸어요. 처음 보는 거리예요.');
      _save();
    });
  }

  /// 장소에서 나와 동네로 (문 앞에 선다).
  void _leavePlace() {
    if (town == null) {
      _goHome();
      return;
    }
    Sound.i.play('door', volume: .5);
    setState(() {
      place = null;
      placeResult = null;
      panel = Panel.none;
    });
    _save();
  }

  /// 현관을 나서 동네로.
  void _goTown() {
    setState(() => menuFor = null);
    Sound.i.play('door');
    world.pose = Pose.out;
    world.cam.focus = null;
    world.exitPov();
    fadeTarget = 1;
    act = TimedActivity(1.2, () {
      fadeTarget = 0;
      p.log('go', '동네');
      district = homeDistrict;
      _outside = null;
      setState(() => town = TownWalk(start: buildings.first.door));
      final tw = town!;
      tw.facing = Facing.front;
      tw.walkTo(Town.center(3, 6));
      final wet = Weather.rainAt(p.day, clock) > 0;
      _say(
        wet
            ? (clock >= 21 * 60 ? '밤 공기가 차가워요. 우산을 꼭 쥐었어요.' : '우산을 펴고 나왔어요. 어디로 갈까?')
            : (clock >= 21 * 60 ? '밤 공기가 선선해요. 별이 몇 개 보여요.' : '비가 그친 동네. 공기가 맑아요. 어디로 갈까?'),
      );
    });
  }

  /// 건물 안 가구 앞 버튼 글.
  String _propLabel(String id, String label) {
    final g = guitarModels.where((m) => m.id == id);
    if (g.isNotEmpty) {
      final m = g.first;
      return owns(p, m.id) ? '${m.name} 들기' : '${m.name} 사기 · ${m.price}코인';
    }
    return label;
  }

  /// 건물 안으로 들어가기 전 동네와 문 자리.
  (District, (int, int))? _outside;

  /// 건물 문을 열고 들어간다: 안을 걸어 다니는 공간.
  void _enterInterior(Place pl, (int, int) door) {
    Sound.i.play('door', volume: .5);
    p.log('go', pl.name);
    fadeTarget = 1;
    act = TimedActivity(.8, () {
      fadeTarget = 0;
      _outside = (district, door);
      district = interiorFor(pl.id, pl.name, [
        // 사람은 그날 있을 때만 서 있다.
        for (final a in pl.actions)
          if (a.when == null || !const {'minji', 'teammeet'}.contains(a.id) || a.when!(p)) (a.id, a.label),
      ]);
      setState(() {
        place = pl.id;
        placeResult = null;
        town = TownWalk()..facing = Facing.back;
      });
      _say(pl.blurb);
    });
  }

  /// 건물에서 나와 문 앞 동네로.
  void _exitInterior() {
    final out = _outside;
    Sound.i.play('door', volume: .5);
    fadeTarget = 1;
    act = TimedActivity(.8, () {
      fadeTarget = 0;
      district = out?.$1 ?? homeDistrict;
      _outside = null;
      setState(() {
        place = null;
        placeResult = null;
        town = TownWalk(start: out?.$2)..facing = Facing.front;
      });
      _save();
    });
  }

  /// 건물 안에서 가구(할 일) 앞에 닿았다.
  void _arriveProp(String id) {
    if (id == 'exit') {
      _exitInterior();
      return;
    }
    final pl = placeById(district.place!);
    final a = pl.actions.where((x) => x.id == id);
    if (a.isEmpty) return;
    place = pl.id;
    _doPlace(a.first);
    final r = placeResult;
    placeResult = null;
    if (r != null) _say(r);
  }

  /// 동네에서 건물 문 앞에 닿았다.
  void _arriveTown(String id) {
    if (district.indoor) {
      _arriveProp(id);
      return;
    }
    if (id == 'home') {
      _enterHome();
      return;
    }
    if (id == 'bus') {
      _guideHit('busstop', '');
      busHere = district.id;
      Sound.i.play('ok', volume: .3);
      setState(() {
        place = 'bus';
        placeResult = placeById('bus').blurb;
        panel = Panel.place;
      });
      return;
    }
    if (id == 'busking') {
      final pl = placeById('busking');
      if (!placeOpenAt(pl, clock.floor())) {
        _say('버스킹은 ${placeHours(pl)}에 할 수 있어요. 지금은 사람이 없어요.');
        return;
      }
      place = 'busking';
      _doPlace(pl.actions.first);
      final r = placeResult;
      place = null;
      placeResult = null;
      if (r != null) _say(r);
      return;
    }
    final placeId = id == 'park' ? 'park' : buildings.firstWhere((b) => b.id == id).place!;
    final pl = placeById(placeId);
    if (!placeUnlocked(p, placeId)) {
      _say('출입증이 없어요. 선배 추천이나 인턴이 되면 들어갈 수 있어요.');
      return;
    }
    if (!placeOpenAt(pl, clock.floor())) {
      _say('${pl.name}은(는) ${placeHours(pl)}에 열어요. 지금은 닫혀 있어요.');
      return;
    }
    if (placeId != 'park') {
      _enterInterior(pl, buildings.firstWhere((b) => b.id == id).door);
      return;
    }
    Sound.i.play('door', volume: .5);
    p.log('go', pl.name);
    setState(() {
      place = placeId;
      placeResult = pl.blurb;
      panel = Panel.place;
    });
    _save();
  }

  /// 동네에서 집으로 들어온다.
  void _enterHome() {
    Sound.i.play('door', volume: .5);
    fadeTarget = 1;
    act = TimedActivity(1, () {
      fadeTarget = 0;
      setState(() => town = null);
      _guideHit('home', '');
      _applyFootprints(); // 밖에서 산 가구(기타 등)를 방에 들인다
      world.pose = Pose.idle;
      world.player = _standOf('door');
      world.facing = Facing.front;
      world.cam.snap();
      _say('다녀왔습니다. 고양이가 마중 나왔어요.');
      _save();
      _pumpEvents();
    });
  }

  void _goHome() {
    _spend(travelMinutes);
    Sound.i.play('door', volume: .5);
    world.pose = Pose.idle;
    world.player = _standOf('door');
    world.facing = Facing.back;
    world.cam.focus = null;
    world.exitPov();
    setState(() {
      place = null;
      placeResult = null;
      panel = Panel.none;
    });
    _say('다녀왔습니다. 고양이가 마중 나왔어요.');
    _save();
    _pumpEvents();
  }

  Widget _placeView() {
    final pl = placeById(place!);
    final img = art!.places[pl.id];
    final now = clock.floor();
    final here = switch (pl.id) {
      'school' => metPeers(p),
      'cafe' => minjiAtCafe(p) ? [minji] : const <Person>[],
      'office' => [minji],
      _ => const <Person>[],
    };
    return Positioned.fill(
      child: Stack(
        children: [
          // 가로 화면: 왼쪽 반은 장소 그림, 오른쪽 반은 할 일
          Positioned.fill(
            child: ColoredBox(color: pl.id == 'store' ? const Color(0xff3e5a7a) : const Color(0xff3e5a46)),
          ),
          if (img != null)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: RoomLayout.width / 2,
              child: ClipRect(
                child: RawImage(image: img, fit: BoxFit.cover, filterQuality: FilterQuality.none),
              ),
            )
          else if (pl.id == 'bus')
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: RoomLayout.width / 2,
              child: CustomPaint(
                painter: _BusMap(busHere, {
                  for (final z in zones)
                    if (z.id == busHere || zoneOpen(p, z.id)) z.id,
                }),
              ),
            )
          else if (pl.id == 'music')
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: RoomLayout.width / 2,
              child: CustomPaint(painter: GuitarWall({...p.owned})),
            ),
          Positioned(
            left: RoomLayout.width / 2 + 8,
            right: 10,
            top: 8,
            child: PixelBox(
              fill: const Color(0xf0f6eedd),
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(pl.name, style: px(15, bold: true)),
                        Text(
                          '${DayClock.format(now)} · 컨디션 ${p.condition} · 멘탈 ${p.mental} · ${p.money}코인',
                          style: px(10, color: Pal.inkSoft),
                        ),
                      ],
                    ),
                  ),
                  for (final x in here) ...[const SizedBox(width: 3), PersonFace(x, size: 24)],
                ],
              ),
            ),
          ),
          Positioned(
            left: RoomLayout.width / 2 + 8,
            right: 10,
            top: 62,
            bottom: 8,
            child: PixelBox(
              fill: Pal.paper,
              padding: const EdgeInsets.all(10),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (placeResult != null) ...[
                      Text(placeResult!, style: px(12, color: Pal.teal, height: 1.45)),
                      const SizedBox(height: 8),
                    ],
                    for (final a in pl.actions)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Semantics(
                          button: true,
                          label: a.label,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _doPlace(a),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                              decoration: BoxDecoration(
                                color: (a.when?.call(p) ?? true) ? Pal.note : Pal.paperDark,
                                border: Border.all(color: Pal.ink),
                              ),
                              child: Row(
                                children: [
                                  if (_guitarOf(a.id) != null) ...[
                                    SizedBox(
                                      width: 14,
                                      height: 28,
                                      child: CustomPaint(painter: GuitarIcon(_guitarOf(a.id)!)),
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('▶ ${a.label}', style: px(12, bold: true)),
                                        Text(
                                          (a.when?.call(p) ?? true) || a.why == null
                                              ? '${a.minutes}분 · ${a.hint}'
                                              : (a.why!(p).startsWith('지금 여기') ? a.why!(p) : '잠김 · ${a.why!(p)}'),
                                          style: px(9, color: Pal.inkSoft),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    PixelButton(
                      label: town != null ? '밖으로 나가기' : '집으로 돌아가기 · $travelMinutes분',
                      expand: true,
                      fill: Pal.paperDark,
                      onTap: _leavePlace,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _eventCard() {
    final e = event!;
    return Positioned(
      left: 170,
      right: 170,
      top: 44,
      child: PixelBox(
        fill: Pal.paper,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${seasonOf(p.day)} · ${yearOf(p.day)}년 차 ${dayInYear(p.day)}일', style: px(10, color: Pal.inkSoft)),
            Text(e.title, style: px(16, bold: true)),
            const SizedBox(height: 4),
            Text(e.body(p), style: px(12, height: 1.4)),
            const SizedBox(height: 10),
            if (eventResult == null)
              for (final c in e.choices)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Semantics(
                    button: true,
                    label: c.label,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _chooseEvent(c),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          color: Pal.note,
                          border: Border.all(color: Pal.ink),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('▶ ${c.label}', style: px(12, bold: true)),
                            if (c.hint.isNotEmpty) Text(c.hint, style: px(10, color: Pal.inkSoft)),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
            else ...[
              Text(eventResult!, style: px(12, color: Pal.teal, height: 1.4)),
              const SizedBox(height: 8),
              PixelButton(
                label: '좋아요',
                expand: true,
                onTap: () {
                  setState(() {
                    panel = Panel.none;
                    event = null;
                    eventResult = null;
                  });
                  _pumpEvents();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _endingView() {
    final e = ending!;
    final users = totalUsersOf(p);
    final info = pathInfo(p);
    return Positioned.fill(
      child: Container(
        color: const Color(0xf0141019),
        padding: const EdgeInsets.fromLTRB(180, 24, 180, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${yearOf(p.day)}년 차의 끝', style: px(11, color: Pal.paperDark)),
            const SizedBox(height: 6),
            Text(e.title, style: px(24, color: const Color(0xfffbe7a1), bold: true)),
            const SizedBox(height: 14),
            Text(e.text, style: px(13, color: Pal.paper, height: 1.6)),
            const SizedBox(height: 22),
            Text(
              [
                '진로 ${info?.title ?? '아직 없음'} · ${p.career.title}',
                '푼 문제 ${p.solved.length}개 · 끝낸 외주 ${p.jobsDone}개',
                '번 돈 ${p.totalEarned}코인 · 내 앱 사용자 $users명',
                '밤샘 ${p.allNighters}번 · 번아웃 ${p.burnouts}번',
                '친한 사람 ${people.where((x) => bondOf(p, x.id) >= 35).length}명 · 팀 프로젝트 ${p.teamResults.length}번',
                '모은 엔딩 ${p.endings.length}개',
              ].join('\n'),
              style: px(11, color: Pal.paperDark, height: 1.6),
            ),
            const Spacer(),
            PixelButton(label: '${yearOf(p.day) + 1}년 차 이어서 살기', expand: true, onTap: _nextMorning),
          ],
        ),
      ),
    );
  }

  // ───────── 공부 ─────────

  late final LearnHooks hooks = LearnHooks(
    progress: p,
    solved: _solved,
    wrong: (prob) {
      p.wrong[prob.id] = (p.wrong[prob.id] ?? 0) + 1;
      if (!p.todayLog.contains('wrong|')) p.log('wrong');
      p.changeMental(-2);
    },
    openConcept: (id) => setState(() {
      concept = conceptById(id);
      panel = Panel.concept;
    }),
    sfx: (n) => Sound.i.play(n, volume: .5),
    next: (prob) {
      if (activeJob != null || ProblemGen.isGenerated(prob.id)) {
        // 외주 문제를 끝내면 게시판으로 돌아간다.
        setState(() {
          activeJob = null;
          panel = Panel.desk;
          monitorApp = 'jobs';
        });
        return;
      }
      final left = problemsOf(prob.trunk).where((x) => !p.solved.contains(x.id));
      if (left.isEmpty) {
        setState(() => panel = Panel.desk);
      } else {
        _openProblem(nextProblem(prob.trunk, p.solved));
      }
    },
    learnedConcept: (c) {
      if (p.learned.add(c.id)) {
        p.addStat(trunkInfo(c.trunk).stat, 1);
        _save();
      }
    },
  );

  LearnHooks get _hooks {
    // 진행 상황 객체가 바뀌었을 수 있어 매번 새로 만든다.
    return LearnHooks(
      progress: p,
      solved: hooks.solved,
      wrong: hooks.wrong,
      openConcept: hooks.openConcept,
      sfx: hooks.sfx,
      next: hooks.next,
      learnedConcept: hooks.learnedConcept,
    );
  }

  int _solved(Problem prob, int paid) {
    final before = p.career.title;
    final first = !p.solved.contains(prob.id);
    final gain = first
        ? max(1, (prob.reward(paid) * p.focusBonus * (Survival.upgraded(p, 'desk') ? 1.1 : 1)).round()) +
              traitStudyBonus(p, clock.floor())
        : 1;
    p.addStat(prob.stat, gain);
    // 진로 줄기 문제면 진로 능력치가 1 더 오른다.
    final info = pathInfo(p);
    if (first && info != null && pathTrunk(p, prob.trunk)) p.addStat(info.stat, 1);
    if (first) p.earn(3);
    p.solved.add(prob.id);
    p.todaySolved++;
    p.changeCondition(-studyDrain(p));
    p.changeMental(-studyMentalCost(p));
    final job = activeJob;
    if (job != null && job.problem.id == prob.id && !p.jobsFinished.contains(job.seed)) {
      final pay = jobPay(p, job);
      p.earn(pay);
      p.jobsFinished.add(job.seed);
      p.jobsDone++;
      p.log('job', job.client);
      Sound.i.play('coin', volume: .5);
      _toast('${job.client} 의뢰 완료! +$pay코인');
    } else {
      p.log('solve', prob.title);
    }
    _checkAch();
    _spend(10);
    world.emit('spark', RoomLayout.monitorCenter, count: 8, spread: 40);
    if (p.career.title != before) careerUp = p.career.title;
    _save();
    return gain;
  }

  void _openProblem(Problem prob) {
    setState(() {
      problem = prob;
      panel = Panel.problem;
    });
  }

  /// 화면 사진 도구와 시험에서 쓰는 지름길.
  @visibleForTesting
  void openProblemForTest(String id) {
    world.startPose(Pose.desk);
    _openProblem(problemById(id));
  }

  /// 화면 사진 도구에서 쓰는 지름길.
  @visibleForTesting
  void closePanelForTest() => _closePanel();

  /// 화면 사진 도구에서 쓰는 지름길.
  @visibleForTesting
  void endDayForTest() => _endDay(slept: true);

  // ───────── 방 꾸미기 ─────────

  (int, int)? _grabOffset;

  void _buyDecor(DecorItem item) {
    if (p.decor.containsKey(item.id) || p.money < item.price) return;
    buy(p, shopItem(item.id));
    Sound.i.play('coin', volume: .5);
    _checkAch();
    _save();
    if (item.wall) {
      _closePanel();
      _say('${item.name}을(를) 걸었어요. 방이 한결 포근해요.');
      world.emit('spark', Iso.p(4, 0, 96), count: 10, spread: 60);
      return;
    }
    _applyFootprints();
    _startDecorating(select: 'decor:${item.id}');
  }

  void _startDecorating({String? select}) {
    setState(() {
      panel = Panel.none;
      menuFor = null;
      world.decorating = true;
      world.cam.focus = null;
      world.exitPov();
      world.dragging = select;
      world.path.clear();
      if (world.pose == Pose.walk) world.pose = Pose.idle;
    });
  }

  /// 손가락 아래 가구를 집는다. 겹치면 앞쪽(깊이가 큰) 것, 러그는 다른 게 없을 때만.
  void _dragStart(Offset at) {
    final plan = RoomLayout.plan;
    String? hit;
    var best = -1.0;
    for (final id in plan.placements.keys) {
      if (!plan.boundsOf(id).inflate(4).contains(at)) continue;
      final depth = plan.depthOf(id) + (RoomPlan.defOf(id).solid ? 100 : 0);
      if (depth > best) {
        best = depth;
        hit = id;
      }
    }
    setState(() => world.dragging = hit);
    if (hit == null) {
      _grabOffset = null;
      return;
    }
    final pl = plan.placements[hit]!;
    final (tx, ty) = Iso.tileAt(at);
    _grabOffset = (tx - pl.gx, ty - pl.gy);
    Sound.i.play('tap', volume: .4);
  }

  void _dragMove(Offset at, Offset delta) {
    final id = world.dragging;
    final grab = _grabOffset;
    if (id == null || grab == null) return;
    final plan = RoomLayout.plan;
    final pl = plan.placements[id]!;
    final (tx, ty) = Iso.tileAt(at);
    final to = pl.moved(tx - grab.$1, ty - grab.$2);
    if (to == pl) return;
    // 안 되는 자리면 가로·세로 중 되는 쪽으로만 미끄러진다.
    if (plan.place(id, to) || plan.place(id, pl.moved(to.gx, pl.gy)) || plan.place(id, pl.moved(pl.gx, to.gy))) {
      Sound.i.play('tap', volume: .15);
    }
  }

  void _dragEnd() {
    _grabOffset = null;
  }

  /// 고른 가구를 돌린다. 제자리에서 안 되면 가까운 자리로 옮겨 본다.
  void _rotateSelected() {
    final id = world.dragging;
    if (id == null) return;
    final plan = RoomLayout.plan;
    final pl = plan.placements[id]!;
    final turned = pl.turned();
    for (final (dx, dy) in const [(0, 0), (-1, 0), (0, -1), (-1, -1), (1, 0), (0, 1), (-2, 0), (0, -2)]) {
      if (plan.place(id, turned.moved(pl.gx + dx, pl.gy + dy))) {
        Sound.i.play('ok', volume: .35);
        setState(() {});
        return;
      }
    }
    _toast('여기서는 돌릴 자리가 없어요');
  }

  /// 방 배치를 걷는 길에 반영하고 저장할 자리에 적어 둔다.
  void _applyFootprints() {
    final plan = RoomLayout.plan;
    for (final id in Survival.buyable) {
      if (Survival.hasFurniture(p, id)) {
        plan.ensure(id);
      } else {
        plan.remove(id);
      }
    }
    world.upgraded = {
      for (final id in Survival.upgradable)
        if (Survival.upgraded(p, id)) id,
    };
    for (final e in p.decor.entries) {
      if (!decorById(e.key).wall) plan.ensureDecor(e.key);
    }
    plan.removeMissingDecor(p.decor.keys.where((k) => !decorById(k).wall));
    p.furni = plan.toJson();
    PathFinder.reset();
  }

  void _finishDecorating() {
    _applyFootprints();
    if (!RoomLayout.walkable(world.player.dx, world.player.dy)) {
      world.player = RoomLayout.clampToFloor(world.player);
    }
    setState(() {
      world.decorating = false;
      world.dragging = null;
    });
    Sound.i.play('ok', volume: .5);
    _say('마음에 드는 방이 됐어요.');
    _guideHit('decor', '');
    _save();
  }

  List<Widget> _decorBar() {
    return [
      Positioned(
        left: 130,
        right: 130,
        top: 46,
        child: PixelBox(
          fill: Pal.paper,
          padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('방 꾸미기', style: px(13, bold: true)),
                    const SizedBox(height: 2),
                    Text(
                      world.dragging == null ? '가구를 손가락으로 끌어서 옮겨요.' : '끌어서 옮기고, 돌리기로 방향을 바꿔요.',
                      style: px(10, color: Pal.inkSoft),
                    ),
                  ],
                ),
              ),
              if (world.dragging != null) ...[
                PixelButton(label: '돌리기', onTap: _rotateSelected, size: 11),
                const SizedBox(width: 6),
              ],
              PixelButton(label: '다 했어요', onTap: _finishDecorating, size: 11),
            ],
          ),
        ),
      ),
    ];
  }

  void _sideProject() {
    p.sideProject = min(10, p.sideProject + 1);
    p.earn(5);
    p.addStat(Stat.front, 1);
    p.changeCondition(-8);
    _spend(60);
    Sound.i.play('coin', volume: .5);
    setState(() => panel = Panel.none);
    _leavePov();
    world.standUp();
    _say('사이드 프로젝트 Lv.${p.sideProject}! 커밋 완료. +5코인');
    _save();
  }

  void _closePanel() {
    final wasDesk = panel != Panel.notebook && panel != Panel.settings;
    final wasSettings = panel == Panel.settings;
    if (!wasSettings) _leavePov();
    setState(() {
      panel = Panel.none;
      problem = null;
      concept = null;
      monitorApp = null;
      activeJob = null;
    });
    if (wasDesk && world.pose == Pose.desk) {
      world.standUp();
    }
    if (careerUp != null) {
      final c = careerUp!;
      careerUp = null;
      Sound.i.play('coin');
      world.emit('spark', world.player + const Offset(0, -40), count: 12, spread: 40);
      _say('축하해요! 이제 $c예요.', seconds: 4);
    } else if (p.condition < 35) {
      _say('좀 피곤해요. 커피나 고양이가 필요해.');
    }
    _pumpEvents();
  }

  // ───────── 그리기 ─────────

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: panel == Panel.none && menuFor == null,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (menuFor != null) {
          setState(() => menuFor = null);
        } else if (panel == Panel.problem || panel == Panel.concept) {
          setState(() => panel = Panel.desk);
        } else if (panel == Panel.place) {
          _goHome();
        } else if (panel != Panel.summary) {
          _closePanel();
        }
      },
      child: Container(
        color: const Color(0xff1c1826),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Builder(
              builder: (context) {
                // 픽셀 하나가 실제 화면에서 2px쯤 되게 판의 촘촘함을 정한다.
                final mq = MediaQuery.of(context);
                final fit = min(mq.size.width / RoomLayout.width, mq.size.height / RoomLayout.height);
                _physPerUnit = fit * mq.devicePixelRatio;
                _pixDensity = (_physPerUnit / 2).clamp(1.0, 2.0);
                return const SizedBox.shrink();
              },
            ),
            Center(
              child: FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: RoomLayout.width,
                  height: RoomLayout.height,
                  child: art == null ? _loading() : _stage(),
                ),
              ),
            ),
            // 모니터는 방 화면 밖에서, 실제 모니터처럼 가로로 길게 띄운다.
            if (art != null && _inMonitor) _monitor(),
            // 가로형 게임: 폰을 세로로 들면 돌려 달라고 한다 (웹 미리보기 등).
            if (_portrait(context)) _rotateAsk(),
          ],
        ),
      ),
    );
  }

  /// 그림을 읽는 짧은 동안. 웹 로딩 화면(web/index.html)과 같은 모양으로 이어진다.
  Widget _loading() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 160,
          height: 10,
          decoration: BoxDecoration(
            color: Pal.green,
            border: Border.all(color: Pal.inkSoft, width: 3),
          ),
        ),
        const SizedBox(height: 18),
        Text('방 불을 켜는 중', style: px(13, color: Pal.paper)),
      ],
    ),
  );

  bool _portrait(BuildContext context) {
    final sz = MediaQuery.sizeOf(context);
    return sz.height > sz.width * 1.1;
  }

  Widget _rotateAsk() => Positioned.fill(
    child: Container(
      color: const Color(0xff1c1826),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: 72, height: 72, child: CustomPaint(painter: _PhoneTurn())),
          const SizedBox(height: 18),
          Text(
            '폰을 가로로 돌려 주세요',
            style: px(16, color: Pal.note, bold: true),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            '개발자 키우기는 가로 화면 게임이에요.',
            style: px(12, color: Pal.paper),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );

  /// 동네 건물에 지금 들어갈 수 있는지 (간판 불).
  bool _buildingOpen(String id) {
    final b = buildings.firstWhere((x) => x.id == id);
    if (b.place == null) return true;
    return placeUnlocked(p, b.place!) && placeOpenAt(placeById(b.place!), clock.floor());
  }

  Widget _stage() {
    return ClipRect(
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) => _tapScreen(d.localPosition),
              dragStartBehavior: DragStartBehavior.down,
              onPanStart: world.decorating
                  ? (d) => _dragStart(world.cam.toRoom(d.localPosition))
                  : world.doodling
                  ? (d) => _doodle(d.localPosition, newStroke: true)
                  : null,
              onPanUpdate: world.decorating
                  ? (d) => _dragMove(world.cam.toRoom(d.localPosition), d.delta / world.cam.zoom)
                  : world.doodling
                  ? (d) => _doodle(d.localPosition)
                  : null,
              onPanEnd: world.decorating ? (_) => _dragEnd() : null,
              child: _pixelated(
                CustomPaint(
                  painter: town != null
                      ? TownPainter(art: art!, walk: town!, minute: () => clock, openNow: _buildingOpen, repaint: frame)
                      : ScenePainter(art: art!, world: world, minute: () => clock, repaint: frame),
                ),
              ),
            ),
          ),
          // 화면 어둡게
          Positioned.fill(
            child: IgnorePointer(
              child: ValueListenableBuilder(
                valueListenable: frame,
                builder: (context, _, _) => Container(color: Color.fromRGBO(8, 8, 20, fade)),
              ),
            ),
          ),
          // 화면 읽기 프로그램과 키보드로도 방을 쓸 수 있게 물건마다 버튼 이름을 붙인다.
          if (started &&
              town == null &&
              panel == Panel.none &&
              menuFor == null &&
              !world.decorating &&
              !world.doodling &&
              !world.inPov)
            Positioned.fill(
              child: ValueListenableBuilder(
                valueListenable: frame,
                builder: (context, _, _) => Stack(
                  children: [
                    for (final h in hotspots)
                      Positioned.fromRect(
                        rect: world.cam.rectToScreen(h.tap),
                        child: Semantics(
                          button: true,
                          label: h.label,
                          onTap: () => _tapRoom(h.tap.center, direct: h),
                          child: const SizedBox.expand(),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          if (!started && !creating && panel != Panel.settings) ..._title(),
          if (creating)
            Positioned.fill(
              child: CharacterCreator(
                parts: art!.parts!,
                onDone: _beginNew,
                onCancel: () => setState(() => creating = false),
              ),
            ),
          if (started && !_inMonitor && introStep < 0) _hud(),
          if (started && !_inMonitor && introStep < 0) ..._controls(),
          if (started && !_inMonitor && introStep < 0) ..._guideViews(),
          if (started && panel == Panel.none && !world.decorating && !world.doodling && introStep < 0)
            _settingsButton(),
          if (started && panel == Panel.none && !world.decorating) _bubble(),
          if (world.decorating) ..._decorBar(),
          if (world.doodling) ..._doodleBar(),
          if (started && panel == Panel.none && !world.doodling) _backButton(),
          if (toast != null && !_inMonitor) _toastView(),
          if (introStep >= 0) _introView(),
          if (_showFps)
            Positioned(
              left: 0,
              right: 0,
              bottom: 2,
              child: IgnorePointer(
                child: Center(
                  child: ValueListenableBuilder(
                    valueListenable: frame,
                    builder: (context, _, _) => Text(
                      '${_fps.toStringAsFixed(0)} fps · 판 ${(RoomLayout.width * _pixDensity).round()}px',
                      style: px(10, color: const Color(0xfff2c879)),
                    ),
                  ),
                ),
              ),
            ),
          if (panel == Panel.notebook)
            Positioned(
              left: 170,
              right: 170,
              top: 8,
              bottom: 8,
              child: Notebook(
                progress: p,
                onConcept: (c) => setState(() {
                  concept = c;
                  panel = Panel.concept;
                  world.startPose(Pose.desk);
                  world.player = _standOf('desk');
                }),
                onRetry: (prob) {
                  world.startPose(Pose.desk);
                  world.player = _standOf('desk');
                  _openProblem(prob);
                },
                onClose: _closePanel,
                onBuy: _buyDecor,
                onArrange: _startDecorating,
              ),
            ),
          if (panel == Panel.summary) _summary(),
          if (panel == Panel.place && place != null) _placeView(),
          if (panel == Panel.guitar)
            Positioned.fill(
              child: GuitarView(xp: p.guitarXp, onClose: _closeGuitar, model: _guitarModel(), known: p.techniques),
            ),
          if (panel == Panel.event && event != null) _eventCard(),
          if (panel == Panel.ending && ending != null) _endingView(),
          if (panel == Panel.settings)
            Positioned(
              left: 180,
              right: 180,
              top: 8,
              bottom: 8,
              child: SettingsView(
                showReset: started,
                settings: settings,
                onChanged: _settingsChanged,
                onClose: _closePanel,
                onReset: _resetProgress,
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _title() {
    return [
      Positioned(
        left: 0,
        right: 0,
        top: 6,
        child: IgnorePointer(
          child: Column(
            children: [
              Stack(
                children: [
                  Transform.translate(
                    offset: const Offset(2, 2),
                    child: Text('개발자 키우기', style: px(28, color: const Color(0xff1c1826), bold: true, height: 1.1)),
                  ),
                  Text('개발자 키우기', style: px(28, color: const Color(0xfffff3d6), bold: true, height: 1.1)),
                ],
              ),
            ],
          ),
        ),
      ),
      Positioned(
        left: 240,
        right: 240,
        top: 150,
        child: PixelBox(
          fill: const Color(0xee2a2233),
          border: const Color(0xff12101a),
          padding: const EdgeInsets.all(10),
          child: confirmNew ? _confirmNewBox() : _titleMenu(),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 2,
        child: IgnorePointer(
          child: Text(
            '비 오는 원룸에서, 천천히 자라는 개발자',
            textAlign: TextAlign.center,
            style: px(10, color: const Color(0xccf6eedd)),
          ),
        ),
      ),
    ];
  }

  Widget _titleMenu() {
    final cont = hasSave;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        PixelButton(
          label: '새 게임',
          expand: true,
          onTap: () => setState(() {
            if (cont) {
              confirmNew = true;
            } else {
              creating = true;
            }
          }),
        ),
        const SizedBox(height: 6),
        PixelButton(label: '이어하기', expand: true, fill: Pal.paperDark, onTap: cont ? _continue : null),
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 4),
          child: Text(
            cont ? 'D${p.day} · ${p.career.title} · ${p.money}코인' : '저장된 게임이 없어요',
            textAlign: TextAlign.center,
            style: px(9, color: Pal.paperDark),
          ),
        ),
        PixelButton(label: '설정', expand: true, fill: Pal.paperDark, onTap: _openTitleSettings),
      ],
    );
  }

  Widget _confirmNewBox() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        '새로 시작하면 지금 저장(D${p.day})이 지워져요.',
        textAlign: TextAlign.center,
        style: px(11, color: Pal.note, height: 1.5),
      ),
      const SizedBox(height: 8),
      PixelButton(
        label: '새로 시작하기',
        expand: true,
        fill: Pal.coral,
        onTap: () => setState(() {
          confirmNew = false;
          creating = true;
        }),
      ),
      const SizedBox(height: 6),
      PixelButton(label: '취소', expand: true, fill: Pal.paperDark, onTap: () => setState(() => confirmNew = false)),
    ],
  );

  /// 눈높이 장면에서 방으로 돌아가는 버튼.
  Widget _backButton() {
    return ValueListenableBuilder(
      valueListenable: frame,
      builder: (context, _, _) {
        if (!world.inPov || world.povAlpha < .9 || pendingArrive != null) return const SizedBox.shrink();
        return Positioned(
          left: 12,
          bottom: 16,
          child: Semantics(
            button: true,
            label: '방으로 돌아가기',
            child: PixelButton(label: '돌아가기', onTap: _leavePov, size: 11, fill: Pal.paper),
          ),
        );
      },
    );
  }

  Widget _settingsButton() {
    return Positioned(
      left: 0,
      right: 0,
      top: 8,
      child: Center(
        child: Semantics(
          button: true,
          label: '설정',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _openSettings,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: PixelBox(
                fill: const Color(0xdd2a2233),
                border: const Color(0xff12101a),
                shadow: false,
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomPaint(size: const Size(9, 9), painter: _Gear()),
                    const SizedBox(width: 4),
                    Text('설정', style: px(10, color: Pal.paper, height: 1.2)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 작은 몸 상태 칸 (꽉 차면 좋음).
  Widget _need(String label, double v) {
    final col = v >= 50 ? Pal.teal : (v >= 20 ? Pal.yellow : Pal.coral);
    return Padding(
      padding: const EdgeInsets.only(left: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label ', style: px(9, color: v < 20 ? Pal.coral : Pal.inkSoft, height: 1.1)),
          Container(
            width: 18,
            height: 6,
            decoration: BoxDecoration(
              color: Pal.paperDark,
              border: Border.all(color: Pal.ink),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: (v / 100).clamp(0.0, 1.0),
              child: Container(color: col),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hud() {
    final m = clock.floor();
    return Positioned(
      left: 6,
      right: 6,
      top: 4,
      child: IgnorePointer(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Transform.rotate(
              angle: -.03,
              child: PixelBox(
                fill: Pal.note,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('D${p.day}  ${DayClock.format(m)}', style: px(13, bold: true, height: 1.2)),
                    Text(p.career.title, style: px(10, color: Pal.inkSoft, height: 1.2)),
                  ],
                ),
              ),
            ),
            const Spacer(),
            PixelBox(
              fill: Pal.paper,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('컨디션 ', style: px(10, height: 1.2)),
                      Container(
                        width: 52,
                        height: 7,
                        decoration: BoxDecoration(
                          color: Pal.paperDark,
                          border: Border.all(color: Pal.ink),
                        ),
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: p.condition / 100,
                          child: Container(
                            color: p.condition >= 70 ? Pal.teal : (p.condition >= 35 ? Pal.yellow : Pal.coral),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('멘탈 ', style: px(10, height: 1.2)),
                      Container(
                        width: 52,
                        height: 7,
                        decoration: BoxDecoration(
                          color: Pal.paperDark,
                          border: Border.all(color: Pal.ink),
                        ),
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: p.mental / 100,
                          child: Container(color: p.mental >= 50 ? Pal.blue : (p.burnedOut ? Pal.coral : Pal.yellow)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text('${p.money}코인 · 영감 ${'●' * p.inspire}${'○' * (3 - p.inspire)}', style: px(10, height: 1.2)),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [_need('밥', p.hunger), _need('씻기', p.hygiene), _need('잠', 100 - p.fatigue)],
                  ),
                  if (p.sick) Text('감기 · ${p.sickDays}일', style: px(10, color: Pal.coral, height: 1.3)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bubble() {
    return ValueListenableBuilder(
      valueListenable: frame,
      builder: (context, _, _) {
        final menu = menuFor == null ? const <_MenuItem>[] : _menu(menuFor!);
        if (menu.isEmpty && thought == null) return const SizedBox.shrink();
        if (world.povAlpha > .5) {
          if (world.doodling) return const SizedBox.shrink(); // 낙서 중에는 아래 막대만
          // 캐릭터 눈으로 보는 중: 말풍선 대신 아래쪽 메모 카드
          return Positioned(
            left: 230,
            right: 230,
            bottom: 14,
            child: IgnorePointer(
              ignoring: menu.isEmpty,
              child: Opacity(
                opacity: ((world.povAlpha - .5) * 2).clamp(0.0, 1.0),
                child: PixelBox(
                  fill: menu.isEmpty ? Pal.paper : Pal.note,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: menu.isEmpty
                      ? Text(thought!, style: px(12), textAlign: TextAlign.center)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(hotspotById(menuFor!)?.label ?? '', style: px(10, color: Pal.inkSoft)),
                            for (final it in menu)
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: it.action,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Text('▶ ${it.label}', style: px(13, bold: true)),
                                ),
                              ),
                          ],
                        ),
                ),
              ),
            ),
          );
        }
        // 생각 말풍선은 누르는 걸 막지 않는다 (그 아래 물건도 누를 수 있게).
        final ignore = menu.isEmpty;
        final anchor = town != null
            ? town!.toScreen(town!.player)
            : world.cam.toScreen(
                world.pose == Pose.sleep
                    ? (furniturePoint(RoomLayout.plan, 'bed', 1, .5, 26) ?? world.player)
                    : world.player,
              );
        final headroom = town != null ? 40 * TownWalk.zoom : 66 * world.cam.zoom;
        const w = 196.0;
        final left = (anchor.dx - w / 2).clamp(6.0, RoomLayout.width - w - 6);
        final bottom = RoomLayout.height - anchor.dy + headroom;
        final tailX = (anchor.dx - left - 6).clamp(10.0, w - 20);
        return Positioned(
          left: left,
          width: w,
          bottom: min(bottom, RoomLayout.height - 60),
          child: IgnorePointer(
            ignoring: ignore,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                PixelBox(
                  fill: menu.isEmpty ? Pal.paper : Pal.note,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: menu.isEmpty
                      ? Text(thought!, style: px(11))
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(hotspotById(menuFor!)?.label ?? '', style: px(10, color: Pal.inkSoft)),
                            for (final it in menu)
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: it.action,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: Text('▶ ${it.label}', style: px(12, bold: true)),
                                ),
                              ),
                          ],
                        ),
                ),
                Padding(
                  padding: EdgeInsets.only(left: tailX),
                  child: CustomPaint(size: const Size(12, 6), painter: _Tail(menu.isEmpty ? Pal.paper : Pal.note)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 방 단계 그림을 만들어 둔다 (리모델링 뒤 바로 보이게).
  void _prepareRoom() {
    final a = art;
    if (a == null || p.roomLevel == 0) return;
    a.prepareLevel(p.roomLevel).then((_) {
      if (mounted) setState(() {});
    });
  }

  bool get _inMonitor => panel == Panel.desk || panel == Panel.problem || panel == Panel.concept;

  /// 새로 이룬 업적이 있으면 알림을 띄운다.
  void _checkAch() {
    final got = checkAchievements(p);
    if (got.isEmpty) return;
    for (final a in got) {
      p.log('achieve', a.title);
    }
    Sound.i.play('ok', volume: .5);
    _toast(
      got.length == 1
          ? '업적 「${got.first.title}」 +${got.first.reward}코인'
          : '업적 ${got.length}개 달성! +${got.fold(0, (s, a) => s + a.reward)}코인',
    );
  }

  void _toast(String text) {
    setState(() {
      toast = text;
      toastLeft = 3.2;
    });
  }

  Widget _toastView() {
    return Positioned(
      left: _inMonitor ? 30 : 160,
      right: _inMonitor ? 30 : 160,
      top: _inMonitor ? null : 46,
      bottom: _inMonitor ? 84 : null,
      child: IgnorePointer(
        child: ValueListenableBuilder(
          valueListenable: frame,
          builder: (context, _, _) => Opacity(
            opacity: toastLeft.clamp(0, .4) / .4,
            child: PixelBox(
              fill: const Color(0xfffbe7a1),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Text(toast ?? '', textAlign: TextAlign.center, style: px(12, bold: true)),
            ),
          ),
        ),
      ),
    );
  }

  MonitorHooks get _monitorHooks => MonitorHooks(
    progress: p,
    story: _queueStories,
    clock: () => DayClock.format(clock.floor()),
    openProblem: (prob) {
      activeJob = null;
      _openProblem(prob);
    },
    openJob: (job) {
      activeJob = job;
      _openProblem(job.problem);
    },
    sideProject: _sideProject,
    buy: (it) {
      if (cantBuy(p, it) != null) return;
      buy(p, it);
      Sound.i.play('coin', volume: .5);
      _checkAch();
      _save();
      if (it.isDecor && !decorById(it.id).wall) {
        _applyFootprints();
        _say('${it.name}을(를) 샀어요. 놓을 자리를 골라요.');
        _startDecorating(select: 'decor:${it.id}');
        return;
      }
      if (it.id.startsWith('f_')) {
        _applyFootprints();
        _save();
        _say('${it.name}이(가) 왔어요. 방이 조금 더 방다워졌어요.');
      }
      setState(() {});
      if (it.isDecor) {
        _toast('${it.name}을(를) 벽에 걸었어요.');
      } else if (it.cat == ShopCat.room) {
        _prepareRoom();
        _toast('방이 「${roomNames[p.roomLevel]}」(으)로 바뀌었어요!');
      } else {
        _toast('${it.name} 도착! ${it.effect}');
      }
    },
    reward: (kind, what, coins) {
      if (!p.todayLog.contains('$kind|$what')) p.log(kind, what);
      if (coins > 0) {
        p.earn(coins);
        Sound.i.play('coin', volume: .5);
        _toast('+$coins코인');
      }
      _spend(20);
      _checkAch();
      _save();
      setState(() {});
    },
    log: (kind, what) => p.log(kind, what),
    save: _save,
    sfx: (n) => Sound.i.play(n, volume: .4),
    standUp: _closePanel,
    work: (minutes, cost) {
      if (clock + minutes >= _dayEnd) {
        _toast('오늘은 시간이 모자라요. 내일 이어서 해요.');
        return false;
      }
      _spend(minutes);
      p.changeCondition(-cost);
      _checkAch();
      setState(() {});
      return true;
    },
    notify: _toast,
    minuteNow: () => clock.floor(),
    allNight: () {
      if (p.allNightTonight) return;
      p.allNightTonight = true;
      _toast('밤샘 시작: 새벽 3시까지 할 수 있어요. 내일은 많이 지칠 거예요');
      _save();
      setState(() {});
    },
  );

  Widget _monitor() {
    Widget? overlay;
    String path = '';
    switch (panel) {
      case Panel.problem:
        final prob = problem!;
        path = activeJob != null ? '~/jobs/${activeJob!.client}' : '~/learn/${prob.trunk.name}/${prob.id}';
        overlay = switch (prob) {
          BugProblem b => BugView(key: ValueKey(b.id), problem: b, hooks: _hooks),
          SqlProblem s => SqlView(key: ValueKey(s.id), problem: s, hooks: _hooks),
          ChoiceProblem c => ChoiceView(key: ValueKey(c.id), problem: c, hooks: _hooks),
          _ => const SizedBox.shrink(),
        };
      case Panel.concept:
        final c = concept!;
        path = '~/notes/${c.id}.md';
        overlay = ConceptView(
          key: ValueKey(c.id),
          concept: c,
          hooks: _hooks,
          onPractice: () {
            final list = allProblems.where((x) => x.concept == c.id).toList();
            final open = list.where((x) => !p.solved.contains(x.id)).toList();
            activeJob = null;
            _openProblem((open.isNotEmpty ? open : list).first);
          },
        );
      default:
        break;
    }
    final monitor = MonitorView(
      hooks: _monitorHooks,
      app: monitorApp,
      onApp: (a) {
        setState(() => monitorApp = a);
        if (a != null) _guideHit('app', a);
      },
      overlay: overlay,
      overlayPath: path,
      onOverlayBack: () {
        Sound.i.play('tap', volume: .4);
        setState(() {
          panel = Panel.desk;
          activeJob = null;
          monitorApp ??= 'learn';
        });
      },
    );
    return Positioned.fill(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
        builder: (context, t, child) => Opacity(
          opacity: (t * 1.6).clamp(0, 1),
          child: Transform.scale(scale: .85 + .15 * t, child: child),
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            // 폰을 세로로 들고 있으면 모니터를 옆으로 눕혀 꽉 차게 보여 준다 (폰을 눕히면 바로 보인다).
            final portrait = box.maxHeight > box.maxWidth;
            Widget desk = FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: MonitorView.size.width + 40,
                height: MonitorView.size.height + 34,
                child: Stack(
                  children: [
                    // 모니터 받침과 책상 끝
                    const Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 12,
                      child: ColoredBox(color: Color(0xff8a5e47)),
                    ),
                    const Positioned(
                      left: 0,
                      right: 0,
                      bottom: 12,
                      height: 3,
                      child: ColoredBox(color: Color(0xffa57455)),
                    ),
                    Positioned(
                      left: MonitorView.size.width / 2 + 20 - 30,
                      bottom: 15,
                      width: 60,
                      height: 22,
                      child: const ColoredBox(color: Color(0xff1f2029)),
                    ),
                    Positioned(
                      left: 20,
                      top: 0,
                      width: MonitorView.size.width,
                      height: MonitorView.size.height,
                      child: monitor,
                    ),
                    if (toast != null)
                      Positioned(left: 200, right: 200, top: MonitorView.size.height - 76, child: _toastCard()),
                  ],
                ),
              ),
            );
            if (portrait) desk = RotatedBox(quarterTurns: 1, child: desk);
            return ColoredBox(
              color: const Color(0xee15121b),
              child: Center(child: desk),
            );
          },
        ),
      ),
    );
  }

  Widget _toastCard() => IgnorePointer(
    child: ValueListenableBuilder(
      valueListenable: frame,
      builder: (context, _, _) => Opacity(
        opacity: toastLeft.clamp(0, .4) / .4,
        child: PixelBox(
          fill: const Color(0xfffbe7a1),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Text(toast ?? '', textAlign: TextAlign.center, style: px(12, bold: true)),
        ),
      ),
    ),
  );

  Widget _summary() {
    final gained = p.todayStats.entries
        .where((e) => e.value > 0)
        .map((e) => '${statNames[e.key]} +${e.value}')
        .join(' · ');
    return Positioned(
      left: 180,
      right: 180,
      top: 40,
      child: PixelBox(
        fill: Pal.paper,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('D${p.day} 하루 끝', style: px(16, bold: true)),
            const SizedBox(height: 2),
            Text(sleptTonight ? '포근하게 잠들었어요.' : '자정이 넘어 책상에서 꾸벅 잠들었어요.', style: px(11, color: Pal.inkSoft)),
            const SizedBox(height: 8),
            Text('푼 문제 ${p.todaySolved}개 · 쉰 시간 ${p.todayRest}번', style: px(12)),
            Text(gained.isEmpty ? '오늘은 푹 쉰 날' : gained, style: px(12, color: Pal.teal)),
            const SizedBox(height: 4),
            Text('지금 ${p.career.title}', style: px(12, bold: true)),
            if (p.nextCareer != null)
              Text('${p.nextCareer!.title}까지 ${p.nextCareer!.need - p.statTotal}', style: px(10, color: Pal.inkSoft)),
            const SizedBox(height: 10),
            PixelButton(label: '내일 아침 8시에 일어나기', expand: true, onTap: _nextMorning),
          ],
        ),
      ),
    );
  }
}

/// 가이드 화살표: 할 일 자리 위에서 통통 튀는 노란 화살표. 화면 밖이면 가장자리에 붙는다.
class _GuideArrow extends CustomPainter {
  _GuideArrow(this.at, this.t);
  final Offset at;
  final double t;

  @override
  void paint(Canvas c, Size s) {
    final x = at.dx.clamp(24.0, s.width - 24);
    final y = at.dy.clamp(40.0, s.height - 60);
    final bob = (sin(t * 5) * 4).roundToDouble();
    final tip = Offset(x.roundToDouble(), (y - 4 + bob).roundToDouble());
    final p = Paint()..isAntiAlias = false;
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(tip.dx - 10, tip.dy - 10)
      ..lineTo(tip.dx - 4, tip.dy - 10)
      ..lineTo(tip.dx - 4, tip.dy - 22)
      ..lineTo(tip.dx + 4, tip.dy - 22)
      ..lineTo(tip.dx + 4, tip.dy - 10)
      ..lineTo(tip.dx + 10, tip.dy - 10)
      ..close();
    c.drawPath(path.shift(const Offset(1, 2)), p..color = const Color(0x66000000));
    c.drawPath(path, p..color = const Color(0xfff2c879));
    c.drawPath(
      path,
      p
        ..color = const Color(0xff2a2230)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_GuideArrow old) => old.at != at || old.t != t;
}

/// 잠에서 깨는 눈꺼풀: 위아래에서 닫혀 있다가 열린다.
class _Eyelids extends CustomPainter {
  _Eyelids(this.open);
  final double open;

  @override
  void paint(Canvas c, Size s) {
    if (open >= .995) return;
    final p = Paint()..color = const Color(0xff0c0a12);
    final half = s.height / 2 + 8;
    final lid = half * (1 - open);
    final curve = 26 * open;
    final top = Path()..moveTo(0, 0);
    final bottom = Path()..moveTo(0, s.height);
    const step = 8.0;
    for (var x = 0.0; x <= s.width + step; x += step) {
      final k = sin(pi * (x / s.width).clamp(0.0, 1.0));
      top.lineTo(x, (lid + curve * (1 - k) * .9).roundToDouble());
      bottom.lineTo(x, (s.height - lid - curve * (1 - k) * .9).roundToDouble());
    }
    top
      ..lineTo(s.width, 0)
      ..close();
    bottom
      ..lineTo(s.width, s.height)
      ..close();
    c.drawPath(top, p);
    c.drawPath(bottom, p);
    c.drawRect(Offset.zero & s, Paint()..color = Color.fromRGBO(12, 10, 18, (1 - open) * .5));
  }

  @override
  bool shouldRepaint(_Eyelids old) => old.open != open;
}

/// 버스 노선도: 네 구역을 잇는 줄, 지금 자리, 잠긴 곳.
class _BusMap extends CustomPainter {
  _BusMap(this.here, this.open);
  final String here;
  final Set<String> open;

  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..isAntiAlias = false;
    c.drawRect(Offset.zero & s, p..color = const Color(0xff2e3a46));
    // 빗물 맺힌 유리
    for (var i = 0; i < 40; i++) {
      final x = (i * 53 % s.width), y = (i * 97 % s.height);
      c.drawRect(Rect.fromLTWH(x, y, 2, 6), p..color = const Color(0x339ab8d8));
    }
    final board = Rect.fromLTWH(24, 40, s.width - 48, s.height - 80);
    c.drawRect(board.inflate(4), p..color = const Color(0xff1a242c));
    c.drawRect(board, p..color = const Color(0xffe8e2d0));
    c.drawRect(Rect.fromLTWH(board.left, board.top, board.width, 22), p..color = const Color(0xff3e7a5a));
    _text(c, '마을버스 7번', Offset(board.left + 10, board.top + 4), 12, const Color(0xfff6eedd), bold: true);
    final y = board.center.dy + 10;
    final x0 = board.left + 40, x1 = board.right - 40;
    c.drawRect(Rect.fromLTRB(x0, y - 3, x1, y + 3), p..color = const Color(0xff3e7a5a));
    for (var i = 0; i < zones.length; i++) {
      final z = zones[i];
      final x = x0 + (x1 - x0) * i / (zones.length - 1);
      final isOpen = open.contains(z.id);
      final me = z.id == here;
      c.drawCircle(Offset(x, y), me ? 10 : 8, p..color = const Color(0xff1a242c));
      c.drawCircle(
        Offset(x, y),
        me ? 7 : 5,
        p..color = me ? const Color(0xfff2c879) : (isOpen ? const Color(0xfff6eedd) : const Color(0xff8a8a8a)),
      );
      final up = i.isEven;
      _text(
        c,
        isOpen ? z.name : '${z.name} (잠김)',
        Offset(x - 40, up ? y - 40 : y + 18),
        11,
        isOpen ? const Color(0xff2a2230) : const Color(0xff8a8480),
        width: 80,
        bold: me,
      );
      if (me) _text(c, '지금 여기', Offset(x - 40, up ? y + 16 : y - 34), 9, const Color(0xffb0603a), width: 80);
    }
  }

  void _text(Canvas c, String t, Offset at, double size, Color col, {double width = 200, bool bold = false}) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: TextStyle(fontFamily: 'Galmuri', fontSize: size, color: col, fontWeight: bold ? FontWeight.bold : null),
      ),
      textAlign: width < 200 ? TextAlign.center : TextAlign.left,
      textDirection: TextDirection.ltr,
    )..layout(minWidth: width < 200 ? width : 0, maxWidth: width);
    tp.paint(c, at);
  }

  @override
  bool shouldRepaint(_BusMap old) => old.here != here || old.open.length != open.length;
}

class _Tail extends CustomPainter {
  _Tail(this.fill);
  final Color fill;

  @override
  void paint(Canvas c, Size s) {
    final ink = Paint()..color = Pal.ink;
    final f = Paint()..color = fill;
    // 아래로 뾰족한 말꼬리
    c.drawRect(const Rect.fromLTWH(0, -3, 12, 3), f);
    c.drawRect(const Rect.fromLTWH(0, 0, 2, 2), ink);
    c.drawRect(const Rect.fromLTWH(10, 0, 2, 2), ink);
    c.drawRect(const Rect.fromLTWH(2, 0, 8, 2), f);
    c.drawRect(const Rect.fromLTWH(2, 2, 2, 2), ink);
    c.drawRect(const Rect.fromLTWH(8, 2, 2, 2), ink);
    c.drawRect(const Rect.fromLTWH(4, 2, 4, 2), f);
    c.drawRect(const Rect.fromLTWH(4, 4, 4, 2), ink);
  }

  @override
  bool shouldRepaint(covariant _Tail o) => o.fill != fill;
}

/// 시스템 표시줄을 숨기고 가로 고정.
Future<void> setupSystemUi() async {
  await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
}

/// 9 x 9 픽셀 톱니바퀴.
class _Gear extends CustomPainter {
  static const _rows = [
    '...#.#...',
    '..#####..',
    '.##...##.',
    '##.....##',
    '.#..#..#.',
    '##.....##',
    '.##...##.',
    '..#####..',
    '...#.#...',
  ];

  @override
  void paint(Canvas c, Size s) {
    final paint = Paint()..color = Pal.note;
    for (var y = 0; y < _rows.length; y++) {
      for (var x = 0; x < _rows[y].length; x++) {
        if (_rows[y][x] == '#') c.drawRect(Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 세로 폰과 돌아가는 화살표 (픽셀).
class _PhoneTurn extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final k = s.width / 18;
    final p = Paint()..isAntiAlias = false;
    void r(double x, double y, double w, double h, Color col) =>
        c.drawRect(Rect.fromLTWH(x * k, y * k, w * k, h * k), p..color = col);
    // 가로로 누운 폰
    r(2, 6, 14, 8, Pal.paper);
    r(3, 7, 12, 6, const Color(0xff3a3046));
    r(15, 9, 1, 2, Pal.inkSoft);
    // 위의 굽은 화살표
    r(5, 2, 8, 1, Pal.note);
    r(13, 2, 1, 2, Pal.note);
    r(12, 4, 3, 1, Pal.note);
    r(4, 2, 1, 2, Pal.note);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

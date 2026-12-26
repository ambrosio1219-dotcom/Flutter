import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_soloud/flutter_soloud.dart' show SoundHandle;

import '../audio/sound.dart';
import '../game/guitar.dart';
import 'pixel.dart';

/// 기타 연주 화면. 코드를 잡고 줄을 쓸어내리거나, 지판을 짚어 한 음씩 친다.
/// 미니게임이 아니라 실제로 치는 느낌을 주는 게 먼저이고, 연습곡과 리프는 따라 칠 길잡이다.
class GuitarView extends StatefulWidget {
  const GuitarView({super.key, required this.xp, required this.onClose, this.model, this.known = const {}});

  final int xp;

  /// 든 기타 (몸통 색, 소리 결, 밴딩 폭). 없으면 첫 기타.
  final GuitarModel? model;

  /// 전에 써 본 테크닉 (처음 쓰면 경험치를 더 준다).
  final Set<String> known;

  /// 내려놓을 때: 친 시간(초), 얻은 경험치, 한 줄 소감, 이번에 써 본 테크닉.
  final void Function(int seconds, int xpGain, String summary, Set<String> techniques) onClose;

  @override
  State<GuitarView> createState() => GuitarViewState();
}

enum GuitarMode { free, song, riff }

class GuitarViewState extends State<GuitarView> with SingleTickerProviderStateMixin {
  GuitarMode mode = GuitarMode.free;
  String? held = 'C';
  late final Ticker _ticker;
  double t = 0;
  final _start = DateTime.now();
  int xpGain = 0;
  int strums = 0;
  String? note; // 화면 위 짧은 말

  /// 줄마다 지금 울리는 소리와 그 떨림 (그림).
  final List<SoundHandle?> _ringing = List.filled(6, null);
  final List<double> _vibe = List.filled(6, 0);

  /// 리프 모드에서 줄마다 짚은 프렛 (손가락이 닿아 있는 동안).
  final Map<int, (int, int)> _fretting = {}; // 포인터 → (줄, 프렛)
  final Map<int, _Press> _press = {}; // 포인터 → 처음 짚은 자리와 소리
  final List<double> _lastPluckAt = List.filled(6, -9);
  final List<double> _legatoAt = [];

  // 테크닉
  bool harmonics = false;
  bool palmMute = false;
  bool muteStrum = false;
  final Set<String> used = {};
  String? flash;
  double flashFor = 0;

  GuitarModel get gtr => widget.model ?? guitarModels.first;

  // 연습곡
  PracticeSong? song;
  double songT = -1; // 0부터 박 시작 (음수는 세는 중)
  final Map<int, int> _beatScore = {}; // 박 → 점수
  int _lastTick = -99;

  // 리프
  Riff? riff;
  int riffAt = 0;
  int riffMiss = 0;

  int get level => guitarLevel(widget.xp + xpGain);

  // ───── 지판 그림 자리 (가로 720 x 360 가상 좌표) ─────
  // 왼쪽: 지판(위)과 줄 튕기는 곳(아래), 오른쪽: 코드·곡·리프 고르기
  static const neck = Rect.fromLTRB(12, 84, 474, 214);
  static const strumZone = Rect.fromLTRB(12, 222, 474, 352);
  static const sideLeft = 486.0;
  static const nutX = 30.0;
  static const frets = 7;

  static double fretX(int f) {
    final l = (neck.right - 6 - nutX) / (1 - pow(2, -frets / 12)); // 마지막 프렛이 지판 끝에 오게
    return nutX + l * (1 - pow(2, -f / 12));
  }

  /// 화면 줄 위치 (위가 1번 줄 = 줄 번호 5).
  static double stringY(int s, Rect area) => area.top + 16 + (5 - s) * (area.height - 32) / 5;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
    Sound.i.guitarTone = gtr.tone;
    Sound.i.warmGuitar({for (final c in chords) ...c.notes});
  }

  @override
  void dispose() {
    _ticker.dispose();
    for (final h in _ringing) {
      Sound.i.stopNote(h, fade: .3);
    }
    super.dispose();
  }

  Duration _last = Duration.zero;
  void _tick(Duration e) {
    final dt = ((e - _last).inMicroseconds / 1e6).clamp(0.0, .1);
    _last = e;
    t += dt;
    if (flashFor > 0) flashFor -= dt;
    for (var i = 0; i < 6; i++) {
      _vibe[i] = max(0, _vibe[i] - dt * 1.4);
    }
    final sg = song;
    if (sg != null && songT > -99) {
      songT += dt;
      final beat = (songT / sg.beatSec).floor();
      if (beat != _lastTick && beat < sg.beats) {
        _lastTick = beat;
        // 메트로놈 (첫 박은 조금 크게)
        Sound.i.play('tap', volume: beat % 4 == 0 ? .35 : .18);
      }
      if (songT > sg.beats * sg.beatSec + .6) _finishSong();
    }
    setState(() {});
  }

  // ───── 테크닉 ─────

  void _tech(String id) {
    flash = techniqueNames[id];
    flashFor = 1.1;
    if (used.add(id) && !widget.known.contains(id)) {
      xpGain += 2;
      note = '처음 해 본 ${techniqueNames[id]}! 기타 실력 +2';
    }
  }

  // ───── 소리 ─────

  /// 줄 [s]를 튕긴다. 리프에서 짚은 프렛이 있으면 그 음, 코드 모드면 잡은 코드의 음.
  void _pluck(int s, {double volume = .5}) {
    int? fret;
    if (mode == GuitarMode.riff) {
      fret = 0;
      for (final f in _fretting.values) {
        if (f.$1 == s) fret = max(fret!, f.$2);
      }
    } else {
      final c = held == null ? null : chordByName(held!);
      fret = c == null ? 0 : c.frets[s];
      if (fret < 0) return; // 치지 않는 줄
    }
    _sound(s, openStrings[s] + fret!, volume: volume, muted: palmMute && mode != GuitarMode.riff);
    if (mode == GuitarMode.riff) _riffNote(s, fret);
  }

  /// 줄 [s]에서 [midi] 음을 낸다 (그 줄에서 울리던 소리는 멈춘다).
  void _sound(int s, int midi, {double volume = .5, bool muted = false, bool harmonic = false}) {
    Sound.i.stopNote(_ringing[s], fade: .03);
    _ringing[s] = null;
    Sound.i
        .pluck(midi, volume: volume, muted: muted, harmonic: harmonic, pan: (s - 2.5) * .08)
        .then((h) => _ringing[s] = h);
    _vibe[s] = muted ? .4 : 1;
    _lastPluckAt[s] = t;
  }

  // ───── 손가락 ─────

  final Map<int, double> _lastY = {};

  void _down(PointerDownEvent e) {
    final p = e.localPosition;
    if (neck.contains(p)) {
      if (mode == GuitarMode.riff) _fretDown(e.pointer, p);
      return;
    }
    if (strumZone.contains(p)) {
      _lastY[e.pointer] = p.dy;
    }
  }

  void _move(PointerMoveEvent e) {
    if (_press.containsKey(e.pointer)) {
      _fretMove(e.pointer, e.localPosition);
      return;
    }
    final y0 = _lastY[e.pointer];
    if (y0 == null) return;
    final y1 = e.localPosition.dy;
    final down = y1 > y0;
    for (var s = 0; s < 6; s++) {
      final sy = stringY(s, strumZone);
      if ((y0 - sy) * (y1 - sy) < 0 || (y1 == sy && y0 != sy)) {
        if (muteStrum) {
          // 손바닥으로 줄을 막고 긁는 '착' 소리 (한 번만)
          if (s == (down ? 0 : 5)) {
            Sound.i.pluck(-1, volume: .5);
            for (var k = 0; k < 6; k++) {
              _vibe[k] = .3;
            }
            _tech('mute');
          }
        } else {
          _pluck(s, volume: .42);
          if (palmMute && s == (down ? 0 : 5)) _tech('palm');
        }
        if (s == (down ? 0 : 5)) _strummed(down);
      }
    }
    _lastY[e.pointer] = y1;
  }

  void _up(PointerEvent e) {
    final y0 = _lastY.remove(e.pointer);
    if (_press.containsKey(e.pointer)) {
      _fretUp(e.pointer);
      return;
    }
    _fretting.remove(e.pointer);
    // 쓸지 않고 톡 누르면 가장 가까운 줄 하나
    if (y0 != null && (e.localPosition.dy - y0).abs() < 4 && strumZone.contains(e.localPosition)) {
      _pluck(_stringAt(e.localPosition.dy, strumZone));
    }
  }

  /// 지판을 짚는다. 울리고 있던 줄이면 해머링, 아니면 두드려서 소리를 내는 태핑.
  void _fretDown(int pointer, Offset p) {
    final s = _stringAt(p.dy, neck);
    final f = _fretAt(p.dx);
    // 하모닉스: 5·7 프렛 쇠 위를 살짝
    if (harmonics) {
      for (final (hf, add) in const [(5, 24), (7, 19)]) {
        if ((p.dx - fretX(hf)).abs() < 9) {
          _sound(s, openStrings[s] + add - 12, volume: .4, harmonic: true);
          _tech('harmonic');
          _fretting[pointer] = (s, hf);
          _press[pointer] = _Press(s, hf, p, 0);
          return;
        }
      }
    }
    final ringing = t - _lastPluckAt[s] < 1.4;
    var lower = -1;
    for (final q in _press.values) {
      if (q.s == s) lower = max(lower, q.fret);
    }
    _fretting[pointer] = (s, f);
    _press[pointer] = _Press(s, f, p, f);
    if (ringing && f > lower && f > 0) {
      _sound(s, openStrings[s] + f, volume: .34);
      _legato('hammer');
    } else {
      _sound(s, openStrings[s] + f, volume: .45);
      _tech('tap');
    }
    _riffNote(s, f);
  }

  /// 짚은 채로 움직이면: 줄을 따라가면 슬라이드, 위아래로 밀면 밴딩, 떨면 비브라토.
  void _fretMove(int pointer, Offset p) {
    final q = _press[pointer]!;
    final f = _fretAt(p.dx).clamp(max(0, q.startFret - 4), frets).toInt();
    final dy = (p.dy - q.at.dy).abs();
    final bend = (dy / 11).clamp(0.0, gtr.bendRange.toDouble());
    if (f != q.fret) {
      q.fret = f;
      _fretting[pointer] = (q.s, f);
      _tech('slide');
    }
    // 떨림 세기: 위아래 방향이 자주 바뀌면 비브라토
    final dir = (p.dy - q.lastY).sign;
    if (dir != 0 && dir != q.lastDir) {
      q.turns.add(t);
      q.lastDir = dir;
      q.turns.removeWhere((x) => t - x > .6);
      if (q.turns.length >= 4 && dy < 10) _tech('vibrato');
    }
    q.lastY = p.dy;
    if (bend > .6 && q.turns.length < 4) _tech('bend');
    Sound.i.bend(_ringing[q.s], (f - q.startFret) + bend);
    _vibe[q.s] = max(_vibe[q.s], .6);
  }

  /// 손가락을 떼면: 같은 줄 더 낮은 자리를 짚고 있으면 풀링오프.
  void _fretUp(int pointer) {
    final q = _press.remove(pointer)!;
    _fretting.remove(pointer);
    var lower = -1;
    for (final o in _press.values) {
      if (o.s == q.s) lower = max(lower, o.fret);
    }
    if (lower >= 0 && lower < q.fret && t - _lastPluckAt[q.s] < 1.4) {
      _sound(q.s, openStrings[q.s] + lower, volume: .32);
      _legato('pull');
      _riffNote(q.s, lower);
    } else {
      Sound.i.bend(_ringing[q.s], 0);
    }
  }

  /// 줄을 튕기지 않고 손가락만으로 낸 음 (해머링·풀링오프). 빠르게 이어지면 트릴.
  void _legato(String id) {
    _tech(id);
    _legatoAt.add(t);
    _legatoAt.removeWhere((x) => t - x > 1.2);
    if (_legatoAt.length >= 4) _tech('trill');
  }

  int _stringAt(double y, Rect area) {
    var best = 0;
    var bd = 1e9;
    for (var s = 0; s < 6; s++) {
      final d = (stringY(s, area) - y).abs();
      if (d < bd) {
        bd = d;
        best = s;
      }
    }
    return best;
  }

  int _fretAt(double x) {
    for (var f = 1; f <= frets; f++) {
      if (x < fretX(f)) return x < nutX ? 0 : f;
    }
    return frets;
  }

  // ───── 한 번 다 쓸었을 때 ─────

  void _strummed(bool down) {
    strums++;
    if (mode == GuitarMode.free && strums % 8 == 0 && xpGain < 6) xpGain++;
    final sg = song;
    if (sg == null || songT < 0 || !down) return;
    final beatF = songT / sg.beatSec;
    final beat = beatF.round();
    if (beat < 0 || beat >= sg.beats || _beatScore.containsKey(beat)) return;
    final off = (beatF - beat) * sg.beatSec;
    if (off.abs() > .5) return;
    _beatScore[beat] = judgeStrum(want: sg.chordAt(beat), held: held, offsetSec: off, level: level);
  }

  void _startSong(PracticeSong s) {
    setState(() {
      song = s;
      songT = -4 * s.beatSec; // 네 박 세고 시작
      _beatScore.clear();
      _lastTick = -99;
      held = s.bars.first;
      note = '${s.title} · 네 박 세고 시작해요';
    });
  }

  void _finishSong() {
    final sg = song!;
    final total = sg.beats * 2;
    final got = _beatScore.values.fold(0, (a, b) => a + b);
    final pct = min(100, (got * 100 / total).round() + gtr.songBonus);
    final gain = max(1, (got / 4).round());
    xpGain += gain;
    Sound.i.play(pct >= 60 ? 'ok' : 'page', volume: .5);
    setState(() {
      song = null;
      songT = -100;
      note = pct >= 80
          ? '${sg.title} 끝! 박자가 착착 맞았어요 ($pct점) · 실력 +$gain'
          : (pct >= 50
                ? '${sg.title} 끝! 꽤 그럴듯했어요 ($pct점) · 실력 +$gain'
                : '${sg.title} 끝. 아직 손이 헷갈려요 ($pct점) · 실력 +$gain');
    });
  }

  void _riffNote(int s, int f) {
    final r = riff;
    if (r == null) return;
    final want = r.notes[riffAt];
    if (want == (s, f)) {
      riffAt++;
      if (riffAt >= r.notes.length) {
        final gain = max(1, 4 - riffMiss);
        xpGain += gain;
        Sound.i.play('ok', volume: .45);
        note = riffMiss == 0 ? '${r.title} 한 번에 쳤어요! 실력 +$gain' : '${r.title} 끝까지 쳤어요. 실력 +$gain';
        riff = null;
      }
    } else {
      riffMiss++;
    }
  }

  void _close() {
    final sec = DateTime.now().difference(_start).inSeconds;
    xpGain = (xpGain * gtr.xpMul).round();
    final summary = xpGain >= 3
        ? '손끝이 조금 아프지만 기분 좋아요. 기타 실력 +$xpGain'
        : (strums > 0 ? '창밖 빗소리에 맞춰 코드를 짚었어요. 기타 실력 +$xpGain' : '기타를 쓰다듬기만 하고 내려놓았어요.');
    widget.onClose(sec, xpGain, summary, used);
  }

  // ───── 화면 ─────

  @override
  Widget build(BuildContext context) {
    final lv = level;
    return Stack(
      children: [
        Positioned.fill(child: ColoredBox(color: const Color(0xf01a1622))),
        Positioned.fill(
          child: Listener(
            onPointerDown: _down,
            onPointerMove: _move,
            onPointerUp: _up,
            onPointerCancel: _up,
            child: CustomPaint(painter: _GuitarPainter(this)),
          ),
        ),
        // 위: 모드와 내려놓기
        Positioned(
          left: 10,
          right: 10,
          top: 8,
          child: Row(
            children: [
              for (final (m, label) in const [
                (GuitarMode.free, '자유 연주'),
                (GuitarMode.song, '연습곡'),
                (GuitarMode.riff, '리프'),
              ]) ...[
                PixelButton(
                  label: label,
                  size: 10,
                  fill: mode == m ? Pal.note : Pal.paperDark,
                  onTap: () => setState(() {
                    mode = m;
                    song = null;
                    songT = -100;
                    riff = null;
                    note = null;
                    if (m != GuitarMode.riff) held ??= 'C';
                  }),
                ),
                const SizedBox(width: 4),
              ],
              const Spacer(),
              PixelButton(label: '내려놓기', size: 10, onTap: _close),
            ],
          ),
        ),
        Positioned(
          left: 12,
          right: 12,
          top: 38,
          child: Text(note ?? _hint(), style: px(10, color: Pal.paper), maxLines: 2),
        ),
        Positioned(
          right: 720 - sideLeft + 12,
          top: 64,
          child: Text('${gtr.fullName} · 실력 Lv.$lv', style: px(10, color: Pal.yellow)),
        ),
        if (flash != null && flashFor > 0)
          Positioned(
            left: 0,
            width: sideLeft,
            top: 136,
            child: IgnorePointer(
              child: Center(
                child: Text(
                  '$flash!',
                  style: px(18, bold: true, color: Pal.yellow.withValues(alpha: flashFor.clamp(0.0, 1.0))),
                ),
              ),
            ),
          ),
        // 주법 켜고 끄기
        Positioned(
          left: 12,
          top: 64,
          child: Row(
            children: [
              if (mode == GuitarMode.riff)
                _toggle('하모닉스', harmonics, () => setState(() => harmonics = !harmonics))
              else ...[
                _toggle(
                  '팜뮤트',
                  palmMute,
                  () => setState(() {
                    palmMute = !palmMute;
                    if (palmMute) muteStrum = false;
                  }),
                ),
                const SizedBox(width: 4),
                _toggle(
                  '뮤트',
                  muteStrum,
                  () => setState(() {
                    muteStrum = !muteStrum;
                    if (muteStrum) palmMute = false;
                  }),
                ),
              ],
            ],
          ),
        ),
        // 아래: 코드 / 곡 / 리프 고르기
        Positioned(
          left: sideLeft,
          right: 10,
          top: 84,
          bottom: 8,
          child: SingleChildScrollView(child: _bottom(lv)),
        ),
      ],
    );
  }

  Widget _toggle(String label, bool on, VoidCallback tap) => GestureDetector(
    onTap: tap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: on ? Pal.green : const Color(0x00000000),
        border: Border.all(color: on ? Pal.green : Pal.ideDim),
      ),
      child: Text(label, style: px(9, color: on ? Pal.ink : Pal.ideDim)),
    ),
  );

  String _hint() => switch (mode) {
    GuitarMode.free => '아래 코드를 고르고, 줄을 손가락으로 쓸어내려요. 톡 누르면 한 줄만 울려요.',
    GuitarMode.song => '곡을 고르면 메트로놈에 맞춰 박마다 한 번씩 쓸어내려요.',
    GuitarMode.riff => '지판을 누르면 그 음이 나요. 짚은 채 위아래로 밀면 밴딩, 옆으로 끌면 슬라이드.',
  };

  Widget _bottom(int lv) {
    switch (mode) {
      case GuitarMode.free:
        return _chordGrid(lv);
      case GuitarMode.song:
        if (song != null) return _songBar();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final s in practiceSongs)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: PixelButton(
                  label: s.level <= lv
                      ? '${s.title} · ${s.bpm}BPM · ${s.bars.toSet().join(' ')}'
                      : '${s.title} · Lv.${s.level}부터',
                  size: 10,
                  expand: true,
                  onTap: s.level <= lv ? () => _startSong(s) : null,
                ),
              ),
          ],
        );
      case GuitarMode.riff:
        if (riff != null) {
          return Text(
            '${riff!.title} · ${riffAt + 1}/${riff!.notes.length}음 · 탭 악보: ${riff!.notes.map((n) => '${stringNames[n.$1]}${n.$2}').join(' ')}',
            style: px(10, color: Pal.paper),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final r in riffs)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: PixelButton(
                  label: r.level <= lv ? '${r.title} · ${r.notes.length}음' : '${r.title} · Lv.${r.level}부터',
                  size: 10,
                  expand: true,
                  onTap: r.level <= lv
                      ? () => setState(() {
                          riff = r;
                          riffAt = 0;
                          riffMiss = 0;
                          note = null;
                        })
                      : null,
                ),
              ),
          ],
        );
    }
  }

  Widget _chordGrid(int lv) => Wrap(
    spacing: 5,
    runSpacing: 5,
    children: [
      for (final c in chords)
        SizedBox(
          width: 52,
          child: PixelButton(
            label: c.name,
            size: 12,
            expand: true,
            fill: held == c.name ? Pal.note : Pal.paper,
            onTap: c.level <= lv ? () => setState(() => held = c.name) : null,
          ),
        ),
    ],
  );

  Widget _songBar() {
    final sg = song!;
    final beatF = songT / sg.beatSec;
    final beat = beatF.floor();
    final now = beat < 0 ? sg.bars.first : sg.chordAt(beat);
    final next = sg.chordAt(max(0, beat) + 4 - (max(0, beat) % 4));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(beat < 0 ? '${-beat}...' : now, style: px(26, bold: true, color: Pal.yellow)),
            const SizedBox(width: 10),
            Text('다음 $next', style: px(11, color: Pal.ideDim)),
            const Spacer(),
            for (var i = 0; i < 4; i++)
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.only(left: 4),
                color: beat >= 0 && beat % 4 == i ? Pal.green : Pal.ideLine,
              ),
          ],
        ),
        const SizedBox(height: 6),
        _chordGrid(level),
      ],
    );
  }
}

/// 지판을 짚은 손가락 하나.
class _Press {
  _Press(this.s, this.fret, this.at, this.startFret) : lastY = at.dy;
  final int s;
  int fret;
  final Offset at;
  final int startFret;
  double lastY;
  double lastDir = 0;
  final List<double> turns = [];
}

class _GuitarPainter extends CustomPainter {
  _GuitarPainter(this.v);
  final GuitarViewState v;

  static Paint _p(Color c) => Paint()
    ..color = c
    ..isAntiAlias = false;

  @override
  void paint(Canvas c, Size size) {
    final k = size.width / 720;
    c.save();
    c.scale(k);
    const neck = GuitarViewState.neck;
    const zone = GuitarViewState.strumZone;
    // 지판 (나무)
    c.drawRect(neck, _p(const Color(0xff4a2e1e)));
    c.drawRect(Rect.fromLTRB(neck.left, neck.top, neck.right, neck.top + 3), _p(const Color(0xff6a4430)));
    // 너트
    c.drawRect(
      Rect.fromLTRB(GuitarViewState.nutX - 4, neck.top, GuitarViewState.nutX, neck.bottom),
      _p(const Color(0xffe8dcc4)),
    );
    // 프렛과 점 표시
    for (var f = 1; f <= GuitarViewState.frets; f++) {
      final x = GuitarViewState.fretX(f);
      c.drawRect(Rect.fromLTRB(x - 1, neck.top, x + 1, neck.bottom), _p(const Color(0xffb8b0a0)));
      if (f == 3 || f == 5 || f == 7) {
        final mx = (x + GuitarViewState.fretX(f - 1)) / 2;
        c.drawRect(
          Rect.fromCenter(center: Offset(mx, neck.center.dy), width: 6, height: 6),
          _p(const Color(0xffcfc3a8)),
        );
      }
      _text(c, '$f', Offset((x + GuitarViewState.fretX(f - 1)) / 2, neck.top - 10), const Color(0xff7b86a3));
    }
    // 울림통 (소리 구멍)
    c.drawRect(zone, _p(Color(v.gtr.body)));
    if (v.gtr.electric) {
      // 일렉: 픽업 두 개와 브리지
      for (final dx in const [-10.0, 60.0]) {
        c.drawRect(
          Rect.fromCenter(center: zone.center + Offset(dx, 0), width: 26, height: zone.height - 22),
          _p(const Color(0xff1e1a1c)),
        );
      }
      c.drawRect(
        Rect.fromCenter(center: zone.center + const Offset(120, 0), width: 10, height: zone.height - 30),
        _p(const Color(0xffb8b8c0)),
      );
    } else {
      c.drawCircle(zone.center + const Offset(40, 0), 54, _p(const Color(0xff2a1a12)));
      c.drawCircle(
        zone.center + const Offset(40, 0),
        60,
        Paint()
          ..color = const Color(0xff8a5a30)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..isAntiAlias = false,
      );
    }
    // 리프: 짚을 곳 (노란 칸)
    final r = v.riff;
    if (v.mode == GuitarMode.riff && r != null && v.riffAt < r.notes.length) {
      final (s, f) = r.notes[v.riffAt];
      final x0 = f == 0 ? GuitarViewState.nutX - 16 : GuitarViewState.fretX(f - 1) + 2;
      final x1 = f == 0 ? GuitarViewState.nutX - 2 : GuitarViewState.fretX(f) - 2;
      final y = GuitarViewState.stringY(s, neck);
      final pulse = (sin(v.t * 6) + 1) * .5;
      c.drawRect(
        Rect.fromLTRB(x0, y - 9, x1, y + 9),
        _p(Color.lerp(const Color(0xaaf2c879), const Color(0xfff2c879), pulse)!),
      );
    }
    // 코드 손가락 자리
    if (v.mode != GuitarMode.riff && v.held != null) {
      final ch = chordByName(v.held!);
      for (var s = 0; s < 6; s++) {
        final f = ch.frets[s];
        final y = GuitarViewState.stringY(s, neck);
        if (f < 0) {
          _text(c, '×', Offset(GuitarViewState.nutX - 14, y - 6), const Color(0xffe58a9a));
        } else if (f > 0) {
          final x = (GuitarViewState.fretX(f) + GuitarViewState.fretX(f - 1)) / 2;
          c.drawRect(Rect.fromCenter(center: Offset(x, y), width: 14, height: 14), _p(const Color(0xff7fd1b9)));
          c.drawRect(Rect.fromCenter(center: Offset(x, y), width: 10, height: 10), _p(const Color(0xffa6e8d4)));
        }
      }
    }
    // 리프에서 지금 짚은 손가락
    for (final (s, f) in v._fretting.values) {
      final x = f == 0 ? GuitarViewState.nutX - 8 : (GuitarViewState.fretX(f) + GuitarViewState.fretX(f - 1)) / 2;
      c.drawRect(
        Rect.fromCenter(center: Offset(x, GuitarViewState.stringY(s, neck)), width: 12, height: 12),
        _p(const Color(0xfff6eedd)),
      );
    }
    // 줄 (지판과 울림통을 지나간다). 울리는 줄은 떨린다.
    for (var s = 0; s < 6; s++) {
      final thick = s < 2 ? 3.0 : (s < 4 ? 2.0 : 1.0);
      final col = s < 3 ? const Color(0xffd9c08a) : const Color(0xffe8e4ee);
      for (final area in [neck, zone]) {
        final y = GuitarViewState.stringY(s, area);
        final wob = v._vibe[s] > 0 ? sin(v.t * 70 + s) * 2 * v._vibe[s] : 0.0;
        if (wob.abs() < .3) {
          c.drawRect(Rect.fromLTWH(area.left, y - thick / 2, area.width, thick), _p(col));
        } else {
          for (var x = area.left; x < area.right; x += 4) {
            final dy = sin((x - area.left) / area.width * pi) * wob;
            c.drawRect(Rect.fromLTWH(x, y - thick / 2 + dy, 4, thick), _p(col));
          }
        }
      }
      _text(c, stringNames[s], Offset(neck.left + 2, GuitarViewState.stringY(s, neck) - 12), const Color(0xff9a8a7a));
    }
    c.restore();
  }

  void _text(Canvas c, String s, Offset at, Color col) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(fontFamily: 'Galmuri', fontSize: 9, color: col),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, at - Offset(tp.width / 2, 0));
  }

  @override
  bool shouldRepaint(covariant _GuitarPainter old) => true;
}

/// 시험에서 쓰는 지름길 (손가락 없이 쓸어내리기).
extension GuitarTestHooks on GuitarViewState {
  void strumForTest({bool down = true}) {
    for (var s = 0; s < 6; s++) {
      _pluck(down ? s : 5 - s);
    }
    _strummed(down);
  }

  void advanceForTest(double sec) {
    final steps = (sec / .05).ceil();
    for (var i = 0; i < steps; i++) {
      _tick(_last + const Duration(milliseconds: 50));
    }
  }
}

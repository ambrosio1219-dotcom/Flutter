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
  const GuitarView({super.key, required this.xp, required this.onClose});

  final int xp;

  /// 내려놓을 때: 친 시간(초), 얻은 경험치, 한 줄 소감.
  final void Function(int seconds, int xpGain, String summary) onClose;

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

  // ───── 지판 그림 자리 (360 x 720 가상 좌표) ─────
  static const neck = Rect.fromLTRB(12, 150, 348, 318);
  static const strumZone = Rect.fromLTRB(12, 330, 348, 500);
  static const nutX = 30.0;
  static const frets = 7;

  static double fretX(int f) {
    const l = (348 - nutX) / (1 - 0.7130); // 2^(-7/12) ≈ 0.713
    return nutX + l * (1 - pow(2, -f / 12));
  }

  /// 화면 줄 위치 (위가 1번 줄 = 줄 번호 5).
  static double stringY(int s, Rect area) => area.top + 16 + (5 - s) * (area.height - 32) / 5;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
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
    final midi = openStrings[s] + fret!;
    Sound.i.stopNote(_ringing[s], fade: .03);
    Sound.i.pluck(midi, volume: volume, pan: (s - 2.5) * .08).then((h) => _ringing[s] = h);
    _vibe[s] = 1;
    if (mode == GuitarMode.riff) _riffNote(s, fret);
  }

  // ───── 손가락 ─────

  final Map<int, double> _lastY = {};

  void _down(PointerDownEvent e) {
    final p = e.localPosition;
    if (neck.contains(p)) {
      if (mode == GuitarMode.riff) {
        final s = _stringAt(p.dy, neck);
        final f = _fretAt(p.dx);
        _fretting[e.pointer] = (s, f);
        // 지판을 누르면 그 음이 바로 난다 (손가락으로 두드리는 주법)
        _pluck(s, volume: .45);
      }
      return;
    }
    if (strumZone.contains(p)) {
      _lastY[e.pointer] = p.dy;
    }
  }

  void _move(PointerMoveEvent e) {
    final y0 = _lastY[e.pointer];
    if (y0 == null) return;
    final y1 = e.localPosition.dy;
    final down = y1 > y0;
    for (var s = 0; s < 6; s++) {
      final sy = stringY(s, strumZone);
      if ((y0 - sy) * (y1 - sy) < 0 || (y1 == sy && y0 != sy)) {
        _pluck(s, volume: .42);
        if (s == (down ? 0 : 5)) _strummed(down);
      }
    }
    _lastY[e.pointer] = y1;
  }

  void _up(PointerEvent e) {
    final y0 = _lastY.remove(e.pointer);
    final fr = _fretting.remove(e.pointer);
    if (fr != null) return;
    // 쓸지 않고 톡 누르면 가장 가까운 줄 하나
    if (y0 != null && (e.localPosition.dy - y0).abs() < 4 && strumZone.contains(e.localPosition)) {
      _pluck(_stringAt(e.localPosition.dy, strumZone));
    }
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
    final pct = (got * 100 / total).round();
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
    final summary = xpGain >= 3
        ? '손끝이 조금 아프지만 기분 좋아요. 기타 실력 +$xpGain'
        : (strums > 0 ? '창밖 빗소리에 맞춰 코드를 짚었어요. 기타 실력 +$xpGain' : '기타를 쓰다듬기만 하고 내려놓았어요.');
    widget.onClose(sec, xpGain, summary);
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
          top: 64,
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
          top: 100,
          child: Text(note ?? _hint(), style: px(10, color: Pal.paper), maxLines: 2),
        ),
        Positioned(
          right: 12,
          top: 128,
          child: Text('기타 실력 Lv.$lv', style: px(10, color: Pal.yellow)),
        ),
        // 아래: 코드 / 곡 / 리프 고르기
        Positioned(left: 8, right: 8, top: 512, child: _bottom(lv)),
      ],
    );
  }

  String _hint() => switch (mode) {
    GuitarMode.free => '아래 코드를 고르고, 줄을 손가락으로 쓸어내려요. 톡 누르면 한 줄만 울려요.',
    GuitarMode.song => '곡을 고르면 메트로놈에 맞춰 박마다 한 번씩 쓸어내려요.',
    GuitarMode.riff => '지판을 누르면 그 음이 나요. 노란 칸을 차례로 짚어 보세요.',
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
          width: 64,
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

class _GuitarPainter extends CustomPainter {
  _GuitarPainter(this.v);
  final GuitarViewState v;

  static Paint _p(Color c) => Paint()
    ..color = c
    ..isAntiAlias = false;

  @override
  void paint(Canvas c, Size size) {
    final k = size.width / 360;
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
    c.drawRect(zone, _p(const Color(0xffc48a4a)));
    c.drawCircle(zone.center + const Offset(40, 0), 64, _p(const Color(0xff2a1a12)));
    c.drawCircle(
      zone.center + const Offset(40, 0),
      70,
      Paint()
        ..color = const Color(0xff8a5a30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..isAntiAlias = false,
    );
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

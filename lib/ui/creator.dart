import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../game/char_art.dart';
import '../model/look.dart';
import 'pixel.dart';

/// 고른 모습을 크게 보여 주는 그림. 앞·옆(걷기)·뒤 모습을 돌아가며 보여 준다.
class LookPreview extends StatefulWidget {
  const LookPreview({super.key, required this.parts, required this.look, this.scale = 3, this.turn = 0});
  final CharParts parts;
  final Look look;
  final double scale;

  /// 0: 저절로 돌기, 1: 앞, 2: 옆, 3: 뒤.
  final int turn;

  @override
  State<LookPreview> createState() => _LookPreviewState();
}

class _LookPreviewState extends State<LookPreview> {
  ui.Image? img;
  Map<String, Rect> rects = const {};
  Timer? timer;
  int tick = 0;
  int _job = 0;

  @override
  void initState() {
    super.initState();
    rects = widget.parts.frameRects();
    _compose();
    timer = Timer.periodic(const Duration(milliseconds: 180), (_) {
      if (mounted) setState(() => tick++);
    });
  }

  @override
  void didUpdateWidget(covariant LookPreview old) {
    super.didUpdateWidget(old);
    if (old.look != widget.look) _compose();
  }

  void _compose() {
    final job = ++_job;
    widget.parts.composeImage(widget.look).then((i) {
      if (!mounted || job != _job) {
        i.dispose();
        return;
      }
      setState(() {
        img?.dispose();
        img = i;
      });
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    img?.dispose();
    super.dispose();
  }

  String get frame {
    final view = widget.turn == 0 ? (tick ~/ 22) % 3 + 1 : widget.turn;
    switch (view) {
      case 2:
        return 'walk${tick % 4}';
      case 3:
        return tick % 10 < 5 ? 'back0' : 'back1';
      default:
        if (tick % 17 == 0) return 'blink';
        return tick % 10 < 5 ? 'idle0' : 'idle1';
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.scale;
    return SizedBox(
      width: 32 * s,
      height: 62 * s,
      child: img == null ? null : CustomPaint(painter: _FramePainter(img!, rects[frame]!, s)),
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter(this.img, this.src, this.s);
  final ui.Image img;
  final Rect src;
  final double s;

  @override
  void paint(Canvas c, Size size) {
    final dst = Rect.fromLTWH(
      (size.width - src.width * s) / 2,
      size.height - src.height * s,
      src.width * s,
      src.height * s,
    );
    c.drawImageRect(
      img,
      src,
      dst,
      Paint()
        ..filterQuality = FilterQuality.none
        ..isAntiAlias = false,
    );
  }

  @override
  bool shouldRepaint(covariant _FramePainter o) => o.img != img || o.src != src;
}

/// 새 게임을 시작할 때 캐릭터를 만드는 화면.
class CharacterCreator extends StatefulWidget {
  const CharacterCreator({super.key, required this.parts, required this.onDone, required this.onCancel});
  final CharParts parts;
  final void Function(Look look) onDone;
  final VoidCallback onCancel;

  @override
  State<CharacterCreator> createState() => _CharacterCreatorState();
}

class _CharacterCreatorState extends State<CharacterCreator> {
  Look look = Look();
  int turn = 0;
  final rnd = Random();

  void _set(void Function(Look l) f) => setState(() {
    final n = look.copy();
    f(n);
    look = n;
  });

  String _cycle(Map<String, String> opts, String now, int d) {
    final keys = opts.keys.toList();
    return keys[(keys.indexOf(now) + d + keys.length) % keys.length];
  }

  void _random() {
    T pick<T>(List<T> l) => l[rnd.nextInt(l.length)];
    _set((l) {
      l.skin = rnd.nextInt(skinTones.length);
      l.hair = pick(hairStyles.keys.toList());
      l.hairColor = rnd.nextInt(hairColors.length);
      l.face = pick(faceStyles.keys.toList());
      l.top = pick(topStyles.keys.toList());
      l.topColor = rnd.nextInt(clothColors.length);
      l.bottom = pick(bottomStyles.keys.toList());
      l.bottomColor = rnd.nextInt(bottomColors.length);
      l.shoes = pick(shoeStyles.keys.toList());
      l.shoeColor = rnd.nextInt(shoeColors.length);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xf21c1826),
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '나만의 개발자 만들기',
            textAlign: TextAlign.center,
            style: px(16, color: Pal.note, bold: true),
          ),
          const SizedBox(height: 6),
          // 가로 화면: 왼쪽에 미리보기, 오른쪽에 고르기
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 280,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _arrow('◀', () => setState(() => turn = turn <= 1 ? 3 : turn - 1)),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xff3a3046),
                            border: Border.all(color: const Color(0xff12101a), width: 2),
                          ),
                          alignment: Alignment.bottomCenter,
                          padding: const EdgeInsets.only(bottom: 6),
                          child: LookPreview(parts: widget.parts, look: look, turn: turn),
                        ),
                      ),
                      _arrow('▶', () => setState(() => turn = turn >= 3 ? 1 : turn + 1)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: PixelBox(
                    fill: Pal.paper,
                    padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _label('성별'),
                          Row(
                            children: [
                              for (final (g, name) in const [('m', '남자'), ('f', '여자')])
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: PixelButton(
                                    label: name,
                                    size: 11,
                                    fill: look.gender == g ? Pal.note : Pal.paperDark,
                                    onTap: () => setState(() {
                                      final skin = look.skin;
                                      final trait = look.trait;
                                      look = Look.forGender(g)
                                        ..skin = skin
                                        ..trait = trait;
                                    }),
                                  ),
                                ),
                              const Spacer(),
                              PixelButton(label: '무작위', size: 10, fill: Pal.paperDark, onTap: _random),
                            ],
                          ),
                          _label('피부'),
                          _swatches([for (final t in skinTones) t.$2[1]], look.skin, (i) => _set((l) => l.skin = i)),
                          _part('머리', hairStyles, look.hair, (v) => _set((l) => l.hair = v)),
                          _swatches(
                            [for (final c in hairColors) c.$2],
                            look.hairColor,
                            (i) => _set((l) => l.hairColor = i),
                          ),
                          _part('얼굴', faceStyles, look.face, (v) => _set((l) => l.face = v)),
                          _part('상의', topStyles, look.top, (v) => _set((l) => l.top = v)),
                          _swatches(
                            [for (final c in clothColors) c.$2],
                            look.topColor,
                            (i) => _set((l) => l.topColor = i),
                          ),
                          _part('하의', bottomStyles, look.bottom, (v) => _set((l) => l.bottom = v)),
                          _swatches(
                            [for (final c in bottomColors) c.$2],
                            look.bottomColor,
                            (i) => _set((l) => l.bottomColor = i),
                          ),
                          _part('신발', shoeStyles, look.shoes, (v) => _set((l) => l.shoes = v)),
                          _swatches(
                            [for (final c in shoeColors) c.$2],
                            look.shoeColor,
                            (i) => _set((l) => l.shoeColor = i),
                          ),
                          _label('특성 (하나 고르기)'),
                          for (final t in traits)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Semantics(
                                button: true,
                                selected: look.trait == t.id,
                                label: t.name,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _set((l) => l.trait = t.id),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: look.trait == t.id ? Pal.note : Pal.paperDark,
                                      border: Border.all(color: Pal.ink),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('${look.trait == t.id ? '● ' : '○ '}${t.name}', style: px(11, bold: true)),
                                        Text('+ ${t.good}', style: px(9, color: Pal.teal)),
                                        Text('- ${t.bad}', style: px(9, color: Pal.inkSoft)),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              PixelButton(label: '취소', size: 11, fill: Pal.paperDark, onTap: widget.onCancel),
              const SizedBox(width: 6),
              Expanded(
                child: PixelButton(
                  label: look.trait.isEmpty ? '특성을 골라 주세요' : '이 모습으로 시작',
                  size: 12,
                  expand: true,
                  onTap: look.trait.isEmpty ? null : () => widget.onDone(look.copy()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _arrow(String t, VoidCallback tap) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: tap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 80),
      child: Text(t, style: px(16, color: Pal.note)),
    ),
  );

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(top: 6, bottom: 3),
    child: Text(t, style: px(11, bold: true, color: Pal.teal)),
  );

  Widget _part(String label, Map<String, String> opts, String now, void Function(String) set) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 3),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Text(label, style: px(11, bold: true, color: Pal.teal)),
          ),
          PixelButton(label: '◀', size: 10, fill: Pal.paperDark, onTap: () => set(_cycle(opts, now, -1))),
          Expanded(
            child: Text(opts[now]!, textAlign: TextAlign.center, style: px(11, bold: true)),
          ),
          PixelButton(label: '▶', size: 10, fill: Pal.paperDark, onTap: () => set(_cycle(opts, now, 1))),
        ],
      ),
    );
  }

  Widget _swatches(List<int> cols, int now, void Function(int) set) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (var i = 0; i < cols.length; i++)
          GestureDetector(
            onTap: () => set(i),
            child: Container(
              width: 22,
              height: 18,
              decoration: BoxDecoration(
                color: Color(cols[i]),
                border: Border.all(color: i == now ? Pal.coral : Pal.ink, width: i == now ? 3 : 1),
              ),
            ),
          ),
      ],
    );
  }
}

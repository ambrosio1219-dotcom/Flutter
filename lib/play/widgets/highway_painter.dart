import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/models/pad_theme.dart';
import '../../core/models/run_models.dart';
import '../../core/models/song.dart';
import '../controllers/play_controller.dart';

/// 노트가 내려오는 길, 패드, 점수·콤보를 한 번에 그린다.
class HighwayPainter extends CustomPainter {
  HighwayPainter(this.c, this.theme, {this.padHeightRatio = 0.3}) : super(repaint: c);

  final PlayController c;
  final PadTheme theme;
  final double padHeightRatio;

  static const topBar = 46.0;
  static final _text = <String, TextPainter>{};

  static TextPainter _tp(String s, double size, Color color, {FontWeight w = FontWeight.w900}) {
    final key = '$s|$size|${color.toARGB32()}|${w.value}';
    return _text.putIfAbsent(key, () {
      if (_text.length > 400) _text.clear();
      return TextPainter(
        text: TextSpan(
          text: s,
          style: TextStyle(
            color: color,
            fontSize: size,
            fontWeight: w,
            shadows: const [Shadow(color: Color(0xAA000000), offset: Offset(1.5, 1.5), blurRadius: 3)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
    });
  }

  static double padTop(Size size, double ratio) => size.height * (1 - ratio);

  @override
  void paint(Canvas canvas, Size size) {
    final now = c.nowMs;
    final w = size.width;
    final laneW = w / Pad.values.length;
    final hitY = padTop(size, padHeightRatio);
    final travel = hitY - topBar;

    // 배경: 새벽 하늘 느낌
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0B1026), Color(0xFF1D1B4B), Color(0xFF3B2A63)],
        ).createShader(Offset.zero & size),
    );

    // 박자선 (4분음표마다 희미하게)
    final beatMs = 60000 / c.setup.song.bpm;
    if (beatMs > 120) {
      final firstBeat = ((now) / beatMs).floor();
      final lineP = Paint()..color = const Color(0x22FFFFFF);
      for (var b = firstBeat; b * beatMs < now + c.approachMs; b++) {
        final y = hitY - (b * beatMs - now) / c.approachMs * travel;
        if (y < topBar || y > hitY) continue;
        canvas.drawRect(Rect.fromLTWH(0, y, w, b % 4 == 0 ? 2 : 1), lineP);
      }
    }

    // 길 구분선과 길 불빛
    for (final p in Pad.values) {
      final x = p.index * laneW;
      final glow = _glow(now - c.lastPadHit[p.index]);
      if (glow > 0) {
        canvas.drawRect(
          Rect.fromLTWH(x, topBar, laneW, hitY - topBar),
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [theme.colorOf(p).withValues(alpha: 0.35 * glow), theme.colorOf(p).withValues(alpha: 0)],
            ).createShader(Rect.fromLTWH(x, topBar, laneW, hitY - topBar)),
        );
      }
      canvas.drawRect(Rect.fromLTWH(x, topBar, 1, size.height - topBar), Paint()..color = const Color(0x22FFFFFF));
    }

    // 판정선
    canvas.drawRect(Rect.fromLTWH(0, hitY - 2, w, 4), Paint()..color = const Color(0xCCFFFFFF));

    // 노트
    final notes = c.engine.notes;
    final noteH = math.max(10.0, travel * 0.035);
    for (var i = 0; i < notes.length; i++) {
      final n = notes[i];
      final dt = n.timeMs - now;
      if (dt > c.approachMs) break;
      if (dt < -200) continue;
      if (c.engine.judgementOf(i) case Judgement.perfect || Judgement.good) continue;
      final y = hitY - dt / c.approachMs * travel;
      final missed = c.engine.judgementOf(i) == Judgement.miss;
      final color = theme.colorOf(n.pad);
      final r = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset((n.pad.index + 0.5) * laneW, y), width: laneW * 0.82, height: noteH),
        Radius.circular(noteH / 2),
      );
      canvas.drawRRect(r, Paint()..color = missed ? const Color(0x55888888) : color);
      if (!missed) {
        canvas.drawRRect(
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = Colors.white.withValues(alpha: 0.8),
        );
      }
    }

    // 맞힌 자리의 퍼지는 고리
    for (final f in c.effects) {
      if (f.event.judgement == Judgement.miss) continue;
      final t = ((now - f.atMs) / 260).clamp(0.0, 1.0);
      if (t >= 1) continue;
      final center = Offset((f.event.pad.index + 0.5) * laneW, hitY);
      canvas.drawCircle(
        center,
        laneW * (0.2 + 0.4 * t),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4 * (1 - t) + 1
          ..color = (f.event.judgement == Judgement.perfect ? const Color(0xFFFFF59D) : const Color(0xFF80DEEA))
              .withValues(alpha: 1 - t),
      );
    }

    // 패드
    for (final p in Pad.values) {
      final glow = _glow(now - c.lastPadHit[p.index]);
      final rect = Rect.fromLTWH(p.index * laneW + 5, hitY + 8, laneW - 10, size.height - hitY - 14);
      final color = theme.colorOf(p);
      final rr = RRect.fromRectAndRadius(rect.deflate(-3 * glow), const Radius.circular(16));
      if (glow > 0) {
        canvas.drawRRect(
          rr.inflate(6 * glow),
          Paint()
            ..color = color.withValues(alpha: 0.5 * glow)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        );
      }
      canvas.drawRRect(rr, Paint()..color = Color.lerp(color.withValues(alpha: 0.35), color, glow)!);
      canvas.drawRRect(
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = color,
      );
      final label = _tp(p.label, math.min(18, laneW * 0.16), Colors.white);
      label.paint(canvas, rect.center - Offset(label.width / 2, label.height / 2));
    }

    // 위쪽: 곡 이름·점수·진행
    final title = _tp('${c.setup.song.title} · ${c.setup.difficulty.label}', 15, const Color(0xDDFFFFFF), w: FontWeight.w700);
    title.paint(canvas, Offset(60, (topBar - title.height) / 2));
    final score = _tp('${c.engine.score}', 24, Colors.white);
    score.paint(canvas, Offset(w - score.width - 14, (topBar - score.height) / 2));
    canvas.drawRect(Rect.fromLTWH(0, topBar - 3, w, 3), Paint()..color = const Color(0x33FFFFFF));
    canvas.drawRect(Rect.fromLTWH(0, topBar - 3, w * c.progress, 3), Paint()..color = const Color(0xFFF9A8D4));

    // 가운데: 판정 글자와 콤보
    final midY = topBar + travel * 0.42;
    final lj = c.lastJudgement;
    if (lj != null && now - lj.atMs < 450) {
      final t = (now - lj.atMs) / 450;
      final (word, color) = switch (lj.event.judgement) {
        Judgement.perfect => ('PERFECT', const Color(0xFFFFF59D)),
        Judgement.good => ('GOOD', const Color(0xFF80DEEA)),
        Judgement.miss => ('MISS', const Color(0xFFFF8A80)),
      };
      final pop = 1 + 0.25 * (1 - t) * (1 - t);
      final tp = _tp(word, 30, color.withValues(alpha: 1 - t * 0.7));
      canvas.save();
      canvas.translate(w / 2, midY);
      canvas.scale(pop);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
    if (c.engine.combo >= 3) {
      final tp = _tp('${c.engine.combo} COMBO', 20, const Color(0xEEFFFFFF));
      tp.paint(canvas, Offset((w - tp.width) / 2, midY + 22));
    }

    // 시작 전 3, 2, 1
    if (now < 0 && c.phase != PlayPhase.loading) {
      final n = (-now / 1000).ceil().clamp(1, 3);
      final tp = _tp('$n', 72, Colors.white);
      tp.paint(canvas, Offset((w - tp.width) / 2, midY - tp.height / 2));
    }
    if (c.phase == PlayPhase.loading) {
      final tp = _tp('곡을 불러오는 중…', 22, Colors.white);
      tp.paint(canvas, Offset((w - tp.width) / 2, midY - tp.height / 2));
    }
  }

  /// 친 뒤 180ms 동안 1 → 0으로 줄어드는 불빛.
  static double _glow(double sinceMs) => sinceMs < 0 || sinceMs > 180 ? 0 : 1 - sinceMs / 180;

  @override
  bool shouldRepaint(HighwayPainter old) => old.c != c || old.theme != theme;
}

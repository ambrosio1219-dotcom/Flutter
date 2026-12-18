import 'package:flutter/widgets.dart';

import '../learn/content.dart';
import '../model/progress.dart';
import 'pixel.dart';

/// 책장의 공책: 개념 도감, 오답 노트, 나의 성장.
class Notebook extends StatefulWidget {
  const Notebook({super.key, required this.progress, required this.onConcept, required this.onRetry, required this.onClose});
  final Progress progress;
  final void Function(Concept c) onConcept;
  final void Function(Problem p) onRetry;
  final VoidCallback onClose;

  @override
  State<Notebook> createState() => _NotebookState();
}

class _NotebookState extends State<Notebook> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    const tabs = ['개념 도감', '오답 노트', '나의 성장'];
    return CustomPaint(
      painter: _PaperPainter(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 10, 10, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            for (var i = 0; i < tabs.length; i++)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => tab = i),
                child: Container(
                  margin: const EdgeInsets.only(right: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                  color: tab == i ? Pal.note : Pal.paperDark,
                  child: Text(tabs[i], style: px(11, bold: tab == i)),
                ),
              ),
            const Spacer(),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onClose,
              child: Padding(padding: const EdgeInsets.all(4), child: Text('덮기', style: px(11, color: Pal.coral, bold: true))),
            ),
          ]),
          Container(height: 2, color: Pal.ink),
          Expanded(child: [_codex, _wrong, _growth][tab]()),
        ]),
      ),
    );
  }

  Widget _codex() {
    final p = widget.progress;
    return ListView(padding: const EdgeInsets.only(top: 8), children: [
      Text('모은 카드 ${p.learned.length} / ${concepts.length}', style: px(11, color: Pal.inkSoft)),
      const SizedBox(height: 6),
      for (final t in trunks) ...[
        Text(t.title, style: px(12, bold: true, color: Pal.teal)),
        const SizedBox(height: 3),
        Wrap(children: [
          for (final c in concepts.where((c) => c.trunk == t.trunk))
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => widget.onConcept(c),
              child: Container(
                margin: const EdgeInsets.only(right: 5, bottom: 5),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: p.learned.contains(c.id) ? Pal.note : const Color(0xffefe6d3),
                  border: Border.all(color: p.learned.contains(c.id) ? Pal.ink : Pal.paperDark, width: 1.5),
                ),
                child: Text(p.learned.contains(c.id) ? c.title : '${c.title} ?', style: px(11, color: p.learned.contains(c.id) ? Pal.ink : Pal.inkSoft)),
              ),
            ),
        ]),
        const SizedBox(height: 6),
      ],
      Text('카드를 누르면 설명과 확인 문제를 볼 수 있어요.', style: px(10, color: Pal.inkSoft)),
    ]);
  }

  Widget _wrong() {
    final p = widget.progress;
    final items = p.wrong.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    if (items.isEmpty) {
      return Center(child: Text('아직 비어 있어요.\n틀려도 괜찮아요. 여기 모아 두었다가\n다시 풀면 돼요.', textAlign: TextAlign.center, style: px(12, color: Pal.inkSoft)));
    }
    return ListView(padding: const EdgeInsets.only(top: 8), children: [
      for (final e in items)
        Builder(builder: (context) {
          final prob = problemById(e.key);
          final solved = p.solved.contains(prob.id);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => widget.onRetry(prob),
            child: Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(border: Border(left: BorderSide(color: solved ? Pal.teal : Pal.coral, width: 3))),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(prob.title, style: px(12, bold: true)),
                    Text('${trunkInfo(prob.trunk).title} › ${prob.branch} · ${e.value}번 헷갈림', style: px(10, color: Pal.inkSoft)),
                  ]),
                ),
                Text(solved ? '해결' : '다시 풀기', style: px(11, color: solved ? Pal.teal : Pal.coral, bold: true)),
              ]),
            ),
          );
        }),
    ]);
  }

  Widget _growth() {
    final p = widget.progress;
    final next = p.nextCareer;
    return ListView(padding: const EdgeInsets.only(top: 8), children: [
      Text('지금: ${p.career.title}', style: px(15, bold: true)),
      if (next != null) Text('다음: ${next.title}까지 능력치 ${next.need - p.statTotal}', style: px(11, color: Pal.inkSoft)),
      const SizedBox(height: 10),
      for (final s in Stat.values) _bar(statNames[s]!, p.stats[s] ?? 0),
      const SizedBox(height: 10),
      Text('커리어 길', style: px(12, bold: true, color: Pal.teal)),
      const SizedBox(height: 4),
      for (final c in careers)
        Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Row(children: [
            Container(width: 8, height: 8, color: p.statTotal >= c.need ? Pal.teal : Pal.paperDark),
            const SizedBox(width: 6),
            Text(c.title, style: px(11, color: p.statTotal >= c.need ? Pal.ink : Pal.inkSoft)),
            const Spacer(),
            Text('${c.need}', style: px(10, color: Pal.inkSoft)),
          ]),
        ),
      const SizedBox(height: 10),
      Text('쉬는 기록', style: px(12, bold: true, color: Pal.teal)),
      const SizedBox(height: 4),
      Text('커피 ${p.coffeeCount}잔 · 고양이 쓰다듬기 ${p.petCount}번 · 기타 ${p.guitarCount}번', style: px(11)),
    ]);
  }

  Widget _bar(String name, int v) {
    final w = (v / 60).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: [
        SizedBox(width: 64, child: Text(name, style: px(11))),
        Expanded(
          child: Container(
            height: 10,
            decoration: BoxDecoration(color: Pal.paperDark, border: Border.all(color: Pal.ink)),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(widthFactor: w, child: Container(color: Pal.teal)),
          ),
        ),
        SizedBox(width: 28, child: Text(' $v', style: px(11))),
      ]),
    );
  }
}

class _PaperPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    c.drawRect(Rect.fromLTWH(3, 4, w - 3, h - 3), Paint()..color = const Color(0x55000000));
    c.drawRect(Rect.fromLTWH(0, 0, w - 3, h - 4), Paint()..color = Pal.ink);
    c.drawRect(Rect.fromLTWH(2, 2, w - 7, h - 8), Paint()..color = Pal.paper);
    final line = Paint()..color = const Color(0x22416c9a);
    for (double y = 40; y < h - 10; y += 16) {
      c.drawRect(Rect.fromLTWH(2, y, w - 7, 1), line);
    }
    c.drawRect(Rect.fromLTWH(16, 2, 1, h - 8), Paint()..color = const Color(0x66e07a6a));
    // 스프링 구멍
    for (double y = 14; y < h - 14; y += 22) {
      c.drawRect(Rect.fromLTWH(6, y, 5, 5), Paint()..color = const Color(0xff3a3340));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

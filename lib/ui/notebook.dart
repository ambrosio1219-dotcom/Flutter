import 'package:flutter/widgets.dart';

import '../game/decor.dart';
import '../learn/content.dart';
import '../model/progress.dart';
import 'pixel.dart';

/// 책장의 공책: 개념 도감, 오답 노트, 나의 성장.
class Notebook extends StatefulWidget {
  const Notebook({
    super.key,
    required this.progress,
    required this.onConcept,
    required this.onRetry,
    required this.onClose,
    required this.onBuy,
    required this.onArrange,
  });
  final Progress progress;
  final void Function(Concept c) onConcept;
  final void Function(Problem p) onRetry;
  final VoidCallback onClose;
  final void Function(DecorItem item) onBuy;
  final VoidCallback onArrange;

  @override
  State<Notebook> createState() => _NotebookState();
}

class _NotebookState extends State<Notebook> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    const tabs = ['개념 도감', '오답 노트', '나의 성장', '꾸미기'];
    return CustomPaint(
      painter: _PaperPainter(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 10, 10, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                for (var i = 0; i < tabs.length; i++)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => tab = i),
                    child: Container(
                      margin: const EdgeInsets.only(right: 3),
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
                      color: tab == i ? Pal.note : Pal.paperDark,
                      child: Text(tabs[i], style: px(11, bold: tab == i)),
                    ),
                  ),
                const Spacer(),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onClose,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Text('덮기', style: px(11, color: Pal.coral, bold: true)),
                  ),
                ),
              ],
            ),
            Container(height: 2, color: Pal.ink),
            Expanded(child: [_codex, _wrong, _growth, _shop][tab]()),
          ],
        ),
      ),
    );
  }

  Widget _shop() {
    final p = widget.progress;
    final movable = p.decor.keys.any((id) => !decorById(id).wall);
    return ListView(
      padding: const EdgeInsets.only(top: 8),
      children: [
        Row(
          children: [
            Expanded(child: Text('내 코인 ${p.money}', style: px(12, bold: true))),
            if (movable) PixelButton(label: '배치 바꾸기', onTap: widget.onArrange, size: 10),
          ],
        ),
        const SizedBox(height: 4),
        Text('문제를 처음 풀면 3코인, 사이드 프로젝트는 5코인.', style: px(10, color: Pal.inkSoft)),
        const SizedBox(height: 8),
        for (final item in decorItems) _shopRow(item, p.decor.containsKey(item.id), p.money >= item.price),
      ],
    );
  }

  Widget _shopRow(DecorItem item, bool owned, bool affordable) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(6),
      color: Pal.paperDark,
      child: Row(
        children: [
          SizedBox(width: 52, height: 44, child: CustomPaint(painter: _DecorPreview(item))),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: px(12, bold: true)),
                Text(item.blurb, style: px(10, color: Pal.inkSoft)),
              ],
            ),
          ),
          const SizedBox(width: 4),
          if (owned)
            Text('방에 있어요', style: px(10, color: Pal.teal))
          else
            PixelButton(label: '${item.price}코인', size: 10, onTap: affordable ? () => widget.onBuy(item) : null),
        ],
      ),
    );
  }

  Widget _codex() {
    final p = widget.progress;
    return ListView(
      padding: const EdgeInsets.only(top: 8),
      children: [
        Text('모은 카드 ${p.learned.length} / ${concepts.length}', style: px(11, color: Pal.inkSoft)),
        const SizedBox(height: 6),
        for (final t in trunks) ...[
          Text(t.title, style: px(12, bold: true, color: Pal.teal)),
          const SizedBox(height: 3),
          Wrap(
            children: [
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
                    child: Text(
                      p.learned.contains(c.id) ? c.title : '${c.title} ?',
                      style: px(11, color: p.learned.contains(c.id) ? Pal.ink : Pal.inkSoft),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
        ],
        Text('카드를 누르면 설명과 확인 문제를 볼 수 있어요.', style: px(10, color: Pal.inkSoft)),
      ],
    );
  }

  Widget _wrong() {
    final p = widget.progress;
    final items = p.wrong.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    if (items.isEmpty) {
      return Center(
        child: Text(
          '아직 비어 있어요.\n틀려도 괜찮아요. 여기 모아 두었다가\n다시 풀면 돼요.',
          textAlign: TextAlign.center,
          style: px(12, color: Pal.inkSoft),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.only(top: 8),
      children: [
        for (final e in items)
          Builder(
            builder: (context) {
              final prob = problemById(e.key);
              final solved = p.solved.contains(prob.id);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => widget.onRetry(prob),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    border: Border(left: BorderSide(color: solved ? Pal.teal : Pal.coral, width: 3)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(prob.title, style: px(12, bold: true)),
                            Text(
                              '${trunkInfo(prob.trunk).title} › ${prob.branch} · ${e.value}번 헷갈림',
                              style: px(10, color: Pal.inkSoft),
                            ),
                          ],
                        ),
                      ),
                      Text(solved ? '해결' : '다시 풀기', style: px(11, color: solved ? Pal.teal : Pal.coral, bold: true)),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _growth() {
    final p = widget.progress;
    final next = p.nextCareer;
    return ListView(
      padding: const EdgeInsets.only(top: 8),
      children: [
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
            child: Row(
              children: [
                Container(width: 8, height: 8, color: p.statTotal >= c.need ? Pal.teal : Pal.paperDark),
                const SizedBox(width: 6),
                Text(c.title, style: px(11, color: p.statTotal >= c.need ? Pal.ink : Pal.inkSoft)),
                const Spacer(),
                Text('${c.need}', style: px(10, color: Pal.inkSoft)),
              ],
            ),
          ),
        const SizedBox(height: 10),
        Text('쉬는 기록', style: px(12, bold: true, color: Pal.teal)),
        const SizedBox(height: 4),
        Text('커피 ${p.coffeeCount}잔 · 고양이 쓰다듬기 ${p.petCount}번 · 기타 ${p.guitarCount}번', style: px(11)),
      ],
    );
  }

  Widget _bar(String name, int v) {
    final w = (v / 60).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(width: 64, child: Text(name, style: px(11))),
          Expanded(
            child: Container(
              height: 10,
              decoration: BoxDecoration(
                color: Pal.paperDark,
                border: Border.all(color: Pal.ink),
              ),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: w,
                child: Container(color: Pal.teal),
              ),
            ),
          ),
          SizedBox(width: 28, child: Text(' $v', style: px(11))),
        ],
      ),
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

class _DecorPreview extends CustomPainter {
  _DecorPreview(this.item);
  final DecorItem item;

  @override
  void paint(Canvas c, Size s) {
    if (item.wall) {
      // 줄 전구는 가운데 일부만 보여 준다.
      c.save();
      c.clipRect(Offset.zero & s);
      c.translate(s.width / 2, 8);
      c.scale(1.4);
      paintDecor(c, item.id, Offset.zero, 0);
      c.restore();
      return;
    }
    final scale = (s.height - 4) / item.size.height;
    final k = scale.clamp(0.6, 2.0);
    c.save();
    c.translate(s.width / 2, s.height - 2);
    c.scale(k);
    paintDecor(c, item.id, Offset.zero, 1.2);
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _DecorPreview o) => o.item != item;
}

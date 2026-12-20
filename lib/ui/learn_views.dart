import 'dart:math';

import 'package:flutter/widgets.dart';

import '../learn/content.dart';
import '../learn/sql_engine.dart';
import '../model/progress.dart';
import 'ide.dart';
import 'pixel.dart';

/// 공부 화면이 게임에 알리는 일들.
class LearnHooks {
  LearnHooks({
    required this.progress,
    required this.solved,
    required this.wrong,
    required this.openConcept,
    required this.sfx,
    required this.next,
    required this.learnedConcept,
  });
  final Progress progress;
  final int Function(Problem p, int paidHints) solved;
  final void Function(Problem p) wrong;
  final void Function(String conceptId) openConcept;
  final void Function(String name) sfx;
  final void Function(Problem p) next;
  final void Function(Concept c) learnedConcept;
}

List<T> _shuffled<T>(List<T> list, String seed) {
  final copy = [...list];
  copy.shuffle(Random(seed.hashCode));
  return copy;
}

/// 사수 선배 힌트. 영감이 있으면 보상이 줄지 않는다.
class HintArea extends StatelessWidget {
  const HintArea({super.key, required this.problem, required this.shown, required this.inspire, required this.onAsk});
  final Problem problem;
  final int shown;
  final int inspire;
  final VoidCallback? onAsk;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < shown; i++) SeniorSays('힌트 ${i + 1}. ${problem.hints[i]}'),
        if (shown < 3)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onAsk,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  const PixelFace(seniorFace, seniorColors, scale: 1.5),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      shown == 0 ? '민지 선배에게 물어보기' : '조금 더 알려 주세요',
                      style: px(11, color: Pal.yellow, bold: true),
                    ),
                  ),
                  Text(inspire > 0 ? '영감 $inspire개로 무료' : '보상 -1', style: mono(10, color: Pal.ideDim)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// 맞혔을 때 아래에 펼쳐지는 풀이.
class SolvedPanel extends StatelessWidget {
  const SolvedPanel({super.key, required this.problem, required this.reward, required this.hooks});
  final Problem problem;
  final int reward;
  final LearnHooks hooks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: PixelBox(
        fill: const Color(0xffe3f4ec),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('해결! ${statNames[problem.stat]} +$reward', style: px(13, color: Pal.teal, bold: true)),
            const SizedBox(height: 4),
            Text(problem.explain, style: px(11)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: PixelButton(
                    label: '개념 카드',
                    fill: Pal.paper,
                    expand: true,
                    size: 11,
                    onTap: () => hooks.openConcept(problem.concept),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: PixelButton(label: '다음 문제', expand: true, size: 11, onTap: () => hooks.next(problem)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

mixin _PuzzleState<T extends StatefulWidget> on State<T> {
  int shown = 0;
  int paid = 0;
  bool done = false;
  int reward = 0;

  LearnHooks get hooks;
  Problem get problem;

  void askHint() {
    if (shown >= 3) return;
    final p = hooks.progress;
    setState(() {
      if (p.inspire > 0) {
        p.inspire--;
      } else {
        paid++;
      }
      shown++;
    });
    hooks.sfx('page');
  }

  void solve() {
    final gain = hooks.solved(problem, paid);
    setState(() {
      done = true;
      reward = gain;
    });
  }

  void miss() {
    hooks.wrong(problem);
  }

  Widget header() => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('# ${trunkInfo(problem.trunk).title} › ${problem.branch}', style: mono(10, color: Pal.ideDim)),
        const SizedBox(height: 2),
        Text(problem.title, style: px(15, color: Pal.ideText, bold: true)),
        const SizedBox(height: 2),
        Text(problem.story, style: px(11, color: Pal.yellow)),
      ],
    ),
  );

  Widget hintArea() =>
      HintArea(problem: problem, shown: shown, inspire: hooks.progress.inspire, onAsk: done ? null : askHint);
}

// ───────────────────────────── 버그 잡기 ─────────────────────────────

class BugView extends StatefulWidget {
  const BugView({super.key, required this.problem, required this.hooks});
  final BugProblem problem;
  final LearnHooks hooks;

  @override
  State<BugView> createState() => _BugViewState();
}

class _BugViewState extends State<BugView> with _PuzzleState<BugView> {
  @override
  LearnHooks get hooks => widget.hooks;
  @override
  Problem get problem => widget.problem;

  int? picked; // 고른 줄
  int? flash; // 틀린 줄 깜빡임
  int? duckLine;
  String? note;
  late final List<String> fixes = _shuffled(widget.problem.fixes, widget.problem.id);

  void tapLine(int i) {
    if (done) return;
    final p = widget.problem;
    if (p.lines[i].trim().isEmpty) return;
    hooks.sfx('tap');
    if (i == p.bugLine) {
      setState(() {
        picked = i;
        note = '여기가 수상해요. 어떻게 고칠까요?';
      });
    } else {
      miss();
      hooks.sfx('wrong');
      setState(() {
        flash = i;
        note = '${i + 1}번째 줄은 괜찮아 보여요. 다른 줄을 볼까요?';
      });
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) setState(() => flash = null);
      });
    }
  }

  void pickFix(String f) {
    if (done) return;
    if (f == widget.problem.fixes.first) {
      hooks.sfx('ok');
      solve();
    } else {
      miss();
      hooks.sfx('wrong');
      setState(() => note = '이 방법으로는 아직 오류가 나요. 다시 골라 볼까요?');
    }
  }

  void duck() {
    final p = widget.problem;
    setState(() {
      var n = duckLine == null ? 0 : duckLine! + 1;
      while (n < p.lines.length && p.lines[n].trim().isEmpty) {
        n++;
      }
      duckLine = n >= p.lines.length ? null : n;
    });
    hooks.sfx(duckLine == null ? 'tap' : 'purr');
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.problem;
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        header(),
        Text('틀린 줄을 눌러 보세요', style: px(11, color: Pal.ideDim)),
        const SizedBox(height: 4),
        Container(
          color: const Color(0xff0d1220),
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              for (var i = 0; i < p.lines.length; i++)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => tapLine(i),
                  child: Container(
                    color: flash == i
                        ? const Color(0x66e58a9a)
                        : done && i == p.bugLine
                        ? const Color(0x447fd1b9)
                        : picked == i
                        ? const Color(0x44f2c879)
                        : duckLine == i
                        ? const Color(0x339aa8ff)
                        : null,
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 18,
                          child: Text('${i + 1}', style: mono(10, color: Pal.ideDim)),
                        ),
                        Expanded(
                          child: Text(
                            done && i == p.bugLine ? p.fixes.first : p.lines[i],
                            style: mono(11, color: done && i == p.bugLine ? Pal.green : _lineColor(p.lines[i])),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        if (duckLine != null) SeniorSays('(${duckLine! + 1}줄) ${p.duck[duckLine!]}', cat: true),
        if (!done)
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: duck,
                  child: Row(
                    children: [
                      const PixelFace(catFace, catColors, scale: 1.5),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          duckLine == null ? '고양이에게 한 줄씩 읽어 주기' : '다음 줄 읽기',
                          style: px(11, color: Pal.blue, bold: true),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        const SizedBox(height: 6),
        if (note != null && !done) Text(note!, style: px(11, color: Pal.ideText)),
        if (picked != null && !done) ...[
          const SizedBox(height: 6),
          for (final f in fixes) TermButton(f, color: Pal.yellow, onTap: () => pickFix(f)),
        ],
        const SizedBox(height: 4),
        hintArea(),
        if (done) SolvedPanel(problem: p, reward: reward, hooks: hooks),
      ],
    );
  }

  Color _lineColor(String l) {
    final t = l.trimLeft();
    if (t.startsWith('#') || t.startsWith('//')) return Pal.ideDim;
    if (t.startsWith('def ') ||
        t.startsWith('for ') ||
        t.startsWith('if ') ||
        t.startsWith('const ') ||
        t.startsWith('import')) {
      return Pal.blue;
    }
    return Pal.ideText;
  }
}

// ───────────────────────────── SQL 퍼즐 ─────────────────────────────

class SqlView extends StatefulWidget {
  const SqlView({super.key, required this.problem, required this.hooks});
  final SqlProblem problem;
  final LearnHooks hooks;

  @override
  State<SqlView> createState() => _SqlViewState();
}

class _SqlViewState extends State<SqlView> with _PuzzleState<SqlView> {
  @override
  LearnHooks get hooks => widget.hooks;
  @override
  Problem get problem => widget.problem;

  final List<String> cols = [];
  String? from;
  Join? join;
  Where? where;
  String? group;
  Order? order;
  String? note;

  SqlQuery get query =>
      SqlQuery(select: cols, from: from ?? '', join: join, where: where, groupBy: group, orderBy: order);

  void run() {
    final p = widget.problem;
    final mine = runSql(query);
    final goal = runSql(p.target);
    if (mine.error == null && mine.sameAs(goal, ordered: p.ordered)) {
      hooks.sfx('ok');
      solve();
    } else {
      miss();
      hooks.sfx('wrong');
      setState(() => note = mine.error ?? '결과 표가 목표와 달라요. 줄 수와 열 순서를 비교해 보세요.');
    }
  }

  Widget _chip(String label, bool on, VoidCallback onTap, {String? badge}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: done
          ? null
          : () {
              hooks.sfx('tap');
              setState(() {
                note = null;
                onTap();
              });
            },
      child: Container(
        margin: const EdgeInsets.only(right: 4, bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: on ? Pal.yellow : Pal.ideLine,
          border: Border.all(color: on ? Pal.yellow : const Color(0xff3a4566)),
        ),
        child: Text(badge == null ? label : '$badge $label', style: mono(10, color: on ? Pal.ink : Pal.ideText)),
      ),
    );
  }

  Widget _slot(String kw, List<Widget> chips) => Padding(
    padding: const EdgeInsets.only(bottom: 2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 62,
          child: Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(kw, style: mono(10, color: Pal.blue)),
          ),
        ),
        Expanded(child: Wrap(children: chips)),
      ],
    ),
  );

  Widget _table(SqlResult r, {required Color head}) {
    if (r.error != null) return Text(r.error!, style: px(10, color: Pal.red));
    if (r.columns.isEmpty) return Text('블록을 끼우면 결과가 바로 보여요', style: px(10, color: Pal.ideDim));
    return Table(
      border: TableBorder.all(color: const Color(0xff2f3a58)),
      defaultColumnWidth: const FlexColumnWidth(),
      children: [
        TableRow(
          decoration: BoxDecoration(color: head),
          children: [
            for (final c in r.columns)
              Padding(
                padding: const EdgeInsets.all(3),
                child: Text(c, style: mono(9, color: Pal.ink)),
              ),
          ],
        ),
        for (final row in r.rows)
          TableRow(
            children: [
              for (final v in row)
                Padding(
                  padding: const EdgeInsets.all(3),
                  child: Text('$v', style: mono(10)),
                ),
            ],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.problem;
    final goal = runSql(p.target);
    final mine = runSql(query);
    final match = mine.error == null && mine.sameAs(goal, ordered: p.ordered);
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        header(),
        Text('만들어야 할 결과', style: px(11, color: Pal.ideDim)),
        const SizedBox(height: 3),
        _table(goal, head: Pal.green),
        const SizedBox(height: 10),
        Text('블록을 눌러 쿼리를 조립하세요', style: px(11, color: Pal.ideDim)),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.all(6),
          color: const Color(0xff0d1220),
          child: Column(
            children: [
              _slot('SELECT', [
                for (final c in p.columns)
                  _chip(
                    c,
                    cols.contains(c),
                    () => cols.contains(c) ? cols.remove(c) : cols.add(c),
                    badge: cols.contains(c) ? '${cols.indexOf(c) + 1}' : null,
                  ),
              ]),
              _slot('FROM', [for (final t in p.tables) _chip(t, from == t, () => from = from == t ? null : t)]),
              if (p.joins.isNotEmpty)
                _slot('JOIN', [
                  for (final j in p.joins)
                    _chip('${j.table} ON ${j.left} = ${j.right}', join == j, () => join = join == j ? null : j),
                ]),
              if (p.wheres.isNotEmpty)
                _slot('WHERE', [
                  for (final w in p.wheres) _chip(w.sql, where == w, () => where = where == w ? null : w),
                ]),
              if (p.groups.isNotEmpty)
                _slot('GROUP BY', [
                  for (final g in p.groups) _chip(g, group == g, () => group = group == g ? null : g),
                ]),
              if (p.orders.isNotEmpty)
                _slot('ORDER BY', [
                  for (final o in p.orders)
                    _chip('${o.column}${o.desc ? ' DESC' : ''}', order == o, () => order = order == o ? null : o),
                ]),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text('지금 결과', style: px(11, color: Pal.ideDim)),
            const Spacer(),
            if (match && !done) Text('목표와 같아요!', style: px(10, color: Pal.green, bold: true)),
          ],
        ),
        const SizedBox(height: 3),
        _table(mine, head: Pal.sky),
        const SizedBox(height: 8),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(note!, style: px(11, color: Pal.ideText)),
          ),
        if (!done) TermButton('▶ 실행하기', color: Pal.green, onTap: cols.isEmpty || from == null ? null : run),
        if (done) CodeBlock(p.target.sql),
        hintArea(),
        if (done) SolvedPanel(problem: p, reward: reward, hooks: hooks),
      ],
    );
  }
}

// ───────────────────────────── 고르기 문제 ─────────────────────────────

class ChoiceView extends StatefulWidget {
  const ChoiceView({super.key, required this.problem, required this.hooks});
  final ChoiceProblem problem;
  final LearnHooks hooks;

  @override
  State<ChoiceView> createState() => _ChoiceViewState();
}

class _ChoiceViewState extends State<ChoiceView> with _PuzzleState<ChoiceView> {
  @override
  LearnHooks get hooks => widget.hooks;
  @override
  Problem get problem => widget.problem;

  late final List<String> options = _shuffled(widget.problem.options, widget.problem.id);
  final Set<String> tried = {};

  void pick(String o) {
    if (done) return;
    if (o == widget.problem.options.first) {
      hooks.sfx('ok');
      solve();
    } else {
      miss();
      hooks.sfx('wrong');
      setState(() => tried.add(o));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.problem;
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        header(),
        if (p.code.isNotEmpty) ...[CodeBlock(p.code), const SizedBox(height: 8)],
        Text(p.question, style: px(13, color: Pal.ideText, bold: true)),
        const SizedBox(height: 6),
        for (final o in options)
          TermButton(
            o,
            color: done && o == p.options.first
                ? Pal.green
                : tried.contains(o)
                ? Pal.red
                : Pal.yellow,
            sub: tried.contains(o) ? '다시' : null,
            onTap: done || tried.contains(o) ? null : () => pick(o),
          ),
        hintArea(),
        if (done) SolvedPanel(problem: p, reward: reward, hooks: hooks),
      ],
    );
  }
}

// ───────────────────────────── 개념 카드 ─────────────────────────────

class ConceptView extends StatefulWidget {
  const ConceptView({super.key, required this.concept, required this.hooks, required this.onPractice});
  final Concept concept;
  final LearnHooks hooks;
  final VoidCallback onPractice;

  @override
  State<ConceptView> createState() => _ConceptViewState();
}

class _ConceptViewState extends State<ConceptView> {
  int page = 0;
  String? tried;
  bool right = false;
  late final List<String> opts = _shuffled(widget.concept.quiz.options, widget.concept.id);

  @override
  Widget build(BuildContext context) {
    final c = widget.concept;
    final quiz = page >= c.pages.length;
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        Text('# 개념 카드 · ${trunkInfo(c.trunk).title}', style: mono(10, color: Pal.ideDim)),
        const SizedBox(height: 2),
        Text(c.title, style: px(16, color: Pal.ideText, bold: true)),
        const SizedBox(height: 8),
        PixelBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i <= min(page, c.pages.length - 1); i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${i + 1}. ', style: px(12, color: Pal.teal, bold: true)),
                      Expanded(child: Text(c.pages[i], style: px(12))),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (page >= 1) CodeBlock(c.code),
        const SizedBox(height: 8),
        if (!quiz)
          TermButton(
            page < c.pages.length - 1 ? '다음 ▶' : '확인 문제 풀기 ▶',
            color: Pal.yellow,
            onTap: () {
              widget.hooks.sfx('page');
              setState(() => page++);
            },
          ),
        if (quiz) ...[
          Text('확인 문제', style: px(11, color: Pal.ideDim)),
          const SizedBox(height: 2),
          Text(c.quiz.question, style: px(13, color: Pal.ideText, bold: true)),
          const SizedBox(height: 6),
          for (final o in opts)
            TermButton(
              o,
              color: right && o == c.quiz.options[c.quiz.answer] ? Pal.green : (tried == o ? Pal.red : Pal.yellow),
              onTap: right
                  ? null
                  : () {
                      if (o == c.quiz.options[c.quiz.answer]) {
                        widget.hooks.sfx('ok');
                        setState(() => right = true);
                        widget.hooks.learnedConcept(c);
                      } else {
                        widget.hooks.sfx('wrong');
                        setState(() => tried = o);
                      }
                    },
            ),
          if (tried != null || right) SeniorSays(c.quiz.why),
          if (right) ...[
            const SizedBox(height: 4),
            PixelButton(label: '이 개념으로 문제 풀기', expand: true, onTap: widget.onPractice),
          ],
        ],
      ],
    );
  }
}

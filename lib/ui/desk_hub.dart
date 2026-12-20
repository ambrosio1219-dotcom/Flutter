import 'package:flutter/widgets.dart';

import '../learn/content.dart';
import '../model/progress.dart';
import 'ide.dart';
import 'pixel.dart';

/// 줄기가 열리는 데 필요한 해결 수.
int unlockNeed(Trunk t) => switch (t) {
  Trunk.bug || Trunk.sql => 0,
  Trunk.git => 2,
  Trunk.test => 4,
  Trunk.interview => 6,
};

/// 책상에 앉으면 보이는 학습 나무.
class DeskHub extends StatelessWidget {
  const DeskHub({super.key, required this.progress, required this.onProblem, required this.onSide});
  final Progress progress;
  final void Function(Problem p) onProblem;
  final VoidCallback onSide;

  Problem _recommend() {
    final open = trunks.where((t) => progress.solved.length >= unlockNeed(t.trunk)).toList();
    open.sort((a, b) {
      int left(TrunkInfo t) => problemsOf(t.trunk).where((p) => !progress.solved.contains(p.id)).length;
      final la = left(a), lb = left(b);
      if (la == 0 && lb > 0) return 1;
      if (lb == 0 && la > 0) return -1;
      final sa = problemsOf(a.trunk).where((p) => progress.solved.contains(p.id)).length;
      final sb = problemsOf(b.trunk).where((p) => progress.solved.contains(p.id)).length;
      return sa.compareTo(sb);
    });
    return nextProblem(open.first.trunk, progress.solved);
  }

  @override
  Widget build(BuildContext context) {
    final rec = _recommend();
    final tired = progress.condition < 35;
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        Text('jiseok@room:~/dev-life\$ ls learn/', style: mono(10, color: Pal.ideDim)),
        const SizedBox(height: 6),
        if (tired) const SeniorSays('얼굴이 피곤해 보여. 커피 한 잔이나 낮잠 먼저 어때? 쉬면 보상이 다시 커져.'),
        Text('오늘의 추천', style: px(11, color: Pal.ideDim)),
        const SizedBox(height: 3),
        TermButton(
          '${rec.title}  ·  ${trunkInfo(rec.trunk).title}',
          sub: '1분',
          color: Pal.yellow,
          onTap: () => onProblem(rec),
        ),
        const SizedBox(height: 10),
        Text('학습 나무', style: px(11, color: Pal.ideDim)),
        const SizedBox(height: 4),
        for (final t in trunks) _trunk(t),
        const SizedBox(height: 10),
        Text('사이드 프로젝트', style: px(11, color: Pal.ideDim)),
        const SizedBox(height: 3),
        TermButton(
          progress.sideProject == 0 ? '나만의 앱 만들기 시작 (1시간)' : '사이드 프로젝트 커밋하기 (1시간)',
          sub: 'Lv.${progress.sideProject}',
          color: Pal.blue,
          onTap: onSide,
        ),
        Text(
          progress.sideProject == 0 ? '앱을 닫아 둔 동안에도 조금씩 돈을 벌어요.' : '앱을 닫아 둔 동안 시간당 ${6 * progress.sideProject}코인을 벌어요.',
          style: px(10, color: Pal.ideDim),
        ),
      ],
    );
  }

  Widget _trunk(TrunkInfo t) {
    final need = unlockNeed(t.trunk);
    final open = progress.solved.length >= need;
    final all = problemsOf(t.trunk);
    final done = all.where((p) => progress.solved.contains(p.id)).length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(open ? '▾ ' : '▸ ', style: mono(11, color: open ? Pal.green : Pal.ideDim)),
              Expanded(
                child: Text(t.title, style: px(13, color: open ? Pal.ideText : Pal.ideDim, bold: true)),
              ),
              Text(open ? '$done/${all.length}' : '$need문제 풀면 열려요', style: mono(10, color: Pal.ideDim)),
            ],
          ),
          if (open)
            for (var i = 0; i < t.branches.length; i++) _branch(t, i),
        ],
      ),
    );
  }

  Widget _branch(TrunkInfo t, int i) {
    final b = t.branches[i];
    final leaves = problemsOf(t.trunk, b);
    final last = i == t.branches.length - 1;
    return Padding(
      padding: const EdgeInsets.only(left: 10, top: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(last ? '└─ ' : '├─ ', style: mono(11, color: Pal.ideDim)),
          SizedBox(
            width: 70,
            child: Text(b, style: px(11, color: leaves.isEmpty ? Pal.ideDim : Pal.ideText)),
          ),
          if (leaves.isEmpty) Text('곧 자라요', style: px(10, color: Pal.ideDim)),
          for (final p in leaves)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onProblem(p),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                child: _Leaf(
                  solved: progress.solved.contains(p.id),
                  retry: progress.wrong.containsKey(p.id),
                  label: p.title,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Leaf extends StatelessWidget {
  const _Leaf({required this.solved, required this.retry, required this.label});
  final bool solved;
  final bool retry;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: solved ? const Color(0xff2d5a4f) : Pal.ideLine,
        border: Border.all(color: solved ? Pal.green : (retry ? Pal.red : const Color(0xff3a4566))),
      ),
      child: Text(solved ? '●' : '○', style: mono(10, color: solved ? Pal.green : Pal.ideText)),
    );
  }
}

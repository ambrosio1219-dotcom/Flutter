import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/learn/content.dart';
import 'package:dev_life/learn/sql_engine.dart';

void main() {
  test('문제 id는 모두 다르고 개념 카드가 있다', () {
    final ids = allProblems.map((p) => p.id).toList();
    expect(ids.toSet().length, ids.length);
    final conceptIds = concepts.map((c) => c.id).toSet();
    expect(conceptIds.length, concepts.length);
    for (final p in allProblems) {
      expect(conceptIds, contains(p.concept), reason: p.id);
      expect(p.hints.length, 3, reason: p.id);
      expect(p.explain, isNotEmpty, reason: p.id);
    }
  });

  test('모든 줄기에 문제와 가지가 있다', () {
    for (final t in trunks) {
      final list = problemsOf(t.trunk);
      expect(list, isNotEmpty, reason: t.title);
      for (final p in list) {
        expect(t.branches, contains(p.branch), reason: p.id);
      }
      expect(nextProblem(t.trunk, {}), isNotNull);
    }
  });

  test('버그 문제는 줄 번호와 고양이 대사가 맞다', () {
    for (final b in bugProblems) {
      expect(b.bugLine, inInclusiveRange(0, b.lines.length - 1), reason: b.id);
      expect(b.fixes.length, greaterThanOrEqualTo(2), reason: b.id);
      expect(b.fixes.toSet().length, b.fixes.length, reason: b.id);
      expect(b.duck.length, b.lines.length, reason: b.id);
    }
  });

  test('객관식 문제는 보기가 겹치지 않는다', () {
    for (final c in choiceProblems) {
      expect(c.options.length, greaterThanOrEqualTo(2), reason: c.id);
      expect(c.options.toSet().length, c.options.length, reason: c.id);
    }
  });

  test('개념 카드 확인 문제의 답 번호가 맞다', () {
    for (final c in concepts) {
      expect(c.pages, isNotEmpty, reason: c.id);
      expect(c.quiz.answer, inInclusiveRange(0, c.quiz.options.length - 1), reason: c.id);
    }
  });

  group('SQL 퍼즐', () {
    for (final p in sqlProblems) {
      test('${p.id}: 정답 쿼리가 돌아가고 블록으로 만들 수 있다', () {
        final r = runSql(p.target);
        expect(r.error, isNull, reason: p.target.sql);
        expect(r.rows, isNotEmpty);
        expect(r.sameAs(runSql(p.target), ordered: true), isTrue);
        // 화면의 블록만으로 정답을 만들 수 있어야 한다.
        for (final c in p.target.select) {
          expect(p.columns, contains(c), reason: '${p.id} 열 $c');
        }
        expect(p.tables, contains(p.target.from));
        if (p.target.join != null) {
          expect(
            p.joins.map((j) => '${j.table}${j.left}${j.right}'),
            contains('${p.target.join!.table}${p.target.join!.left}${p.target.join!.right}'),
          );
        }
        if (p.target.where != null) {
          expect(p.wheres.map((w) => w.sql), contains(p.target.where!.sql));
        }
        if (p.target.groupBy != null) expect(p.groups, contains(p.target.groupBy));
        if (p.target.orderBy != null) {
          expect(
            p.orders.map((o) => '${o.column}${o.desc}'),
            contains('${p.target.orderBy!.column}${p.target.orderBy!.desc}'),
          );
        }
      });
    }
  });

  test('SQL 엔진: 조건과 정렬과 집계', () {
    final all = runSql(const SqlQuery(select: ['name'], from: 'devs'));
    expect(all.rows.length, sqlTables['devs']!.rows.length);
    final back = runSql(const SqlQuery(select: ['name'], from: 'devs', where: Where('team', '=', '백엔드')));
    expect(back.rows.length, lessThan(all.rows.length));
    expect(back.sameAs(all), isFalse);
    final cnt = runSql(const SqlQuery(select: ['COUNT(*)'], from: 'bugs'));
    expect(cnt.rows.single.single, sqlTables['bugs']!.rows.length);
    final sorted = runSql(const SqlQuery(select: ['coffee'], from: 'devs', orderBy: Order('coffee', desc: true)));
    final v = sorted.rows.map((r) => r.single as num).toList();
    for (var i = 1; i < v.length; i++) {
      expect(v[i - 1] >= v[i], isTrue);
    }
    final bad = runSql(const SqlQuery(select: ['nope'], from: 'devs'));
    expect(bad.error, isNotNull);
    final empty = runSql(const SqlQuery(select: ['name'], from: ''));
    expect(empty.error, isNotNull);
  });
}

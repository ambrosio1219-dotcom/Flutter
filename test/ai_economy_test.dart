import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/ai/diary.dart';
import 'package:dev_life/ai/generator.dart';
import 'package:dev_life/ai/interview.dart';
import 'package:dev_life/ai/mentor.dart';
import 'package:dev_life/ai/review.dart';
import 'package:dev_life/game/economy.dart';
import 'package:dev_life/learn/content.dart';
import 'package:dev_life/model/progress.dart';

void main() {
  group('문제 출제 프로그램', () {
    test('모든 틀이 여러 씨앗으로 제대로 만들어진다', () {
      for (final tpl in ProblemGen.allTemplates) {
        for (var seed = 0; seed < 40; seed++) {
          final prob = ProblemGen.build(tpl, seed);
          expect(prob.id, 'gen:$tpl:$seed');
          expect(() => conceptById(prob.concept), returnsNormally, reason: '$tpl 개념 ${prob.concept}');
          expect(prob.hints, hasLength(3), reason: tpl);
          switch (prob) {
            case BugProblem b:
              expect(b.bugLine, inInclusiveRange(0, b.lines.length - 1), reason: '$tpl/$seed');
              expect(b.fixes.toSet(), hasLength(b.fixes.length), reason: '$tpl/$seed 고치기 중복');
              expect(b.fixes, isNot(contains(b.lines[b.bugLine])), reason: '$tpl/$seed');
              expect(b.duck, hasLength(b.lines.length), reason: '$tpl/$seed');
            case ChoiceProblem c:
              expect(c.options.toSet(), hasLength(c.options.length), reason: '$tpl/$seed 보기 중복');
              expect(c.options.length, greaterThanOrEqualTo(3), reason: tpl);
            default:
          }
        }
      }
    });

    test('id 로 같은 문제를 다시 만든다', () {
      final a = ProblemGen.make(Trunk.test, 2, 1234);
      final b = problemById(a.id);
      expect(b.title, a.title);
      expect(ProblemGen.fromId('gen:없는틀:1'), isNull);
      expect(ProblemGen.isGenerated(a.id), isTrue);
    });

    test('줄기와 난이도마다 틀이 있다', () {
      for (final t in Trunk.values) {
        for (var lv = 1; lv <= 3; lv++) {
          expect(ProblemGen.templates(t, lv), isNotEmpty, reason: '$t $lv');
        }
      }
    });
  });

  group('돈·상점·업적', () {
    test('외주 의뢰는 하루마다 바뀌고 장비로 늘어난다', () {
      final p = Progress();
      final today = todaysJobs(p);
      expect(today, hasLength(3));
      p.day = 2;
      expect(todaysJobs(p).first.seed, isNot(today.first.seed));
      p.owned.add('dualmonitor');
      expect(todaysJobs(p), hasLength(4));
      expect(jobPay(p, today.first), greaterThan(today.first.reward));
    });

    test('사기: 돈이 모자라면 못 사고, 사면 효과가 생긴다', () {
      final p = Progress()..money = 30;
      final chair = shopItem('chair');
      expect(cantBuy(p, chair), isNotNull);
      p.money = 100;
      expect(cantBuy(p, chair), isNull);
      buy(p, chair);
      expect(p.money, 45);
      expect(owns(p, 'chair'), isTrue);
      expect(studyDrain(p), 3);
      expect(cantBuy(p, chair), '가지고 있어요');
    });

    test('리모델링은 순서대로', () {
      final p = Progress()..money = 999;
      expect(cantBuy(p, shopItem('remodel2')), contains('먼저'));
      buy(p, shopItem('remodel1'));
      expect(p.roomLevel, 1);
      buy(p, shopItem('remodel2'));
      expect(p.roomLevel, 2);
    });

    test('소품을 사면 방에 놓인다', () {
      final p = Progress()..money = 100;
      buy(p, shopItem('yarn'));
      expect(p.decor.containsKey('yarn'), isTrue);
      expect(petExtra(p), 3);
    });

    test('업적은 한 번만 보상을 준다', () {
      final p = Progress();
      p.solved.add('py_index');
      final got = checkAchievements(p);
      expect(got.map((a) => a.id), contains('first_solve'));
      final money = p.money;
      expect(checkAchievements(p), isEmpty);
      expect(p.money, money);
    });
  });

  group('코드 리뷰', () {
    test('다 맞히면 높은 점수, 아무 줄이나 짚으면 낮은 점수', () {
      for (final pr in pullRequests) {
        final all = gradeReview(pr, pr.issues.map((e) => e.line).toSet());
        expect(all.score, greaterThanOrEqualTo(90), reason: pr.id);
        expect(all.missed, isEmpty);
        final none = gradeReview(pr, {});
        expect(none.score, lessThan(30), reason: pr.id);
        for (final i in pr.issues) {
          expect(i.line, inInclusiveRange(0, pr.lines.length - 1), reason: pr.id);
        }
      }
    });
  });

  group('모의 면접', () {
    test('질문 다섯 개를 고르고 답마다 점수가 있다', () {
      for (var c = 0; c < 5; c++) {
        final qs = pickInterview(c, 7);
        expect(qs, hasLength(5));
        expect(qs.map((q) => q.id).toSet(), hasLength(5));
        for (final q in qs) {
          expect(q.answers.map((a) => a.score), contains(2), reason: q.id);
        }
      }
      expect(interviewPay(95), greaterThan(interviewPay(50)));
    });
  });

  group('민지 선배 메신저', () {
    test('말에 맞게 답하고 대화를 기억한다', () {
      final p = Progress();
      final m = Mentor(p);
      expect(m.greeting(), isNotNull);
      expect(m.greeting(), isNull, reason: '하루에 한 번만 먼저 인사');
      final a = m.reply('SQL 어떻게 공부해요?');
      expect(a, isNotEmpty);
      expect(p.mentorMem['t_sql'], 1);
      m.record('me', '안녕');
      expect(p.chat.last, ['me', '안녕']);
      for (var i = 0; i < 80; i++) {
        m.record('me', '$i');
      }
      expect(p.chat.length, lessThanOrEqualTo(60));
    });
  });

  group('하루 일기', () {
    test('한 일로 일기를 쓴다', () {
      final p = Progress();
      p.log('solve', '마지막 점수');
      p.log('pet');
      p.log('job', '학과 사무실');
      final d = writeDiary(p);
      expect(d, contains('마지막 점수'));
      expect(d, contains('학과 사무실'));
      expect(writeDiary(Progress()), isNotEmpty);
    });

    test('새 기록들이 저장되고 다시 읽힌다', () {
      final p = Progress()
        ..owned.add('keyboard')
        ..roomLevel = 1
        ..totalEarned = 40
        ..diary[1] = '좋은 하루'
        ..jobsFinished.add(101)
        ..bestReview = 80;
      p.log('coffee');
      p.achievements.add('job1');
      p.chat.add(['me', '안녕']);
      p.mentorMem['t_sql'] = 2;
      final q = Progress.fromJson(p.toJson());
      expect(q.owned, contains('keyboard'));
      expect(q.roomLevel, 1);
      expect(q.totalEarned, 40);
      expect(q.diary[1], '좋은 하루');
      expect(q.jobsFinished, contains(101));
      expect(q.bestReview, 80);
      expect(q.todayLog, contains('coffee|'));
      expect(q.achievements, contains('job1'));
      expect(q.chat.last, ['me', '안녕']);
      expect(q.mentorMem['t_sql'], 2);
    });
  });
}

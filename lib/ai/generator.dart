import 'dart:math';

import '../learn/content.dart';

/// 게임 속 "문제 출제 AI". 실제 AI 없이, 미리 만든 틀에 숫자·이름·값을 바꿔 끼워
/// 매번 조금씩 다른 문제를 만든다. 같은 번호(seed)면 늘 같은 문제가 나온다.
///
/// 만든 문제의 id 는 `gen:<틀>:<번호>` 꼴이라, 오답 노트에서 다시 열 때도 똑같이 만들 수 있다.
class ProblemGen {
  /// 줄기와 난이도(1~3)에 맞는 틀 이름들.
  static List<String> templates(Trunk t, int level) => switch (t) {
    Trunk.bug =>
      level <= 1
          ? ['b_index', 'b_range', 'b_type']
          : (level == 2 ? ['b_range', 'b_dict', 'b_return', 'b_type'] : ['b_dict', 'b_return', 'b_jsloop', 'b_avg']),
    Trunk.sql => level <= 1 ? ['s_where'] : (level == 2 ? ['s_where', 's_order'] : ['s_order', 's_group']),
    Trunk.git => ['g_restore', 'g_branch', 'g_revert'],
    Trunk.test =>
      level <= 1
          ? ['t_slice', 't_len']
          : (level == 2 ? ['t_slice', 't_loop', 't_bigo'] : ['t_loop', 't_bigo', 't_dict']),
    Trunk.interview => ['g_branch'],
  };

  /// 줄기·난이도·번호로 문제 하나를 만든다.
  static Problem make(Trunk t, int level, int seed) {
    final list = templates(t, level);
    final tpl = list[Random(seed).nextInt(list.length)];
    return build(tpl, seed);
  }

  static bool isGenerated(String id) => id.startsWith('gen:');

  /// id 로 다시 만든다. 모르는 틀이면 null.
  static Problem? fromId(String id) {
    final parts = id.split(':');
    if (parts.length != 3 || parts[0] != 'gen') return null;
    final seed = int.tryParse(parts[2]);
    if (seed == null) return null;
    try {
      return build(parts[1], seed);
    } catch (_) {
      return null;
    }
  }

  static const _names = ['지수', '민지', '하린', '도윤', '서준', '유나', '태오', '보라'];
  static const _fruits = ['apple', 'banana', 'cherry', 'grape', 'lemon', 'melon', 'peach'];
  static const _keys = ['name', 'email', 'level', 'team', 'city'];

  static Problem build(String tpl, int seed) {
    final r = Random(seed * 7919 + tpl.hashCode);
    final id = 'gen:$tpl:$seed';
    int pick(int a, int b) => a + r.nextInt(b - a + 1);
    T one<T>(List<T> l) => l[r.nextInt(l.length)];
    switch (tpl) {
      case 'b_index':
        final n = pick(3, 6);
        final xs = List.generate(n, (_) => pick(40, 99));
        final who = one(_names);
        return BugProblem(
          id: id,
          branch: '파이썬 기초',
          title: '$who의 마지막 점수',
          story: '$who 성적표 스크립트가 IndexError 로 멈췄어요.',
          concept: 'py_index',
          lang: 'python',
          lines: ['scores = [${xs.join(', ')}]', 'last = scores[$n]', 'print(last)'],
          bugLine: 1,
          fixes: ['last = scores[-1]', 'last = scores($n)', 'last = scores[${n + 1}]'],
          duck: ['점수 $n개를 리스트에 담았어.', '$n번 칸을 꺼내... 칸이 몇 번까지 있더라?', '꺼낸 값을 찍어.'],
          hints: ['칸을 꺼내는 줄이 수상해.', '인덱스는 0부터 세. 칸이 $n개면 마지막은 ${n - 1}번.', '-1 은 언제나 마지막 칸이야.'],
          explain: '칸이 $n개라서 번호는 0~${n - 1} 이에요. scores[-1] 이 마지막 점수 ${xs.last} 이에요.',
        );
      case 'b_range':
        final k = pick(4, 12);
        final sum = k * (k + 1) ~/ 2;
        return BugProblem(
          id: id,
          branch: '반복문',
          title: '1부터 $k까지 더하기',
          story: '$sum 이 나와야 하는데 ${sum - k} 가 나와요.',
          concept: 'py_range',
          lang: 'python',
          lines: ['total = 0', 'for i in range(1, $k):', '    total += i', 'print(total)  # $sum 이 나와야 해'],
          bugLine: 1,
          fixes: ['for i in range(1, ${k + 1}):', 'for i in range(0, $k):', 'for i in range($k):'],
          duck: ['합계는 0에서 시작.', '1부터 $k... 끝 숫자도 들어가나?', 'i 를 더해.', '합계를 찍어.'],
          hints: ['딱 $k 만큼 모자라.', 'range 의 끝 숫자는 들어가지 않아.', 'range(1, ${k + 1}) 이 1~$k 이야.'],
          explain: 'range(1, $k) 는 ${k - 1}에서 멈춰요. 끝을 하나 늘려 range(1, ${k + 1}) 로 써요.',
        );
      case 'b_type':
        final age = pick(19, 35);
        final who = one(_names);
        return BugProblem(
          id: id,
          branch: '파이썬 기초',
          title: '$who 소개 문장',
          story: 'TypeError: can only concatenate str (not "int") to str',
          concept: 'py_type',
          lang: 'python',
          lines: ["name = '$who'", 'age = $age', "print(name + '는 ' + age + '살')"],
          bugLine: 2,
          fixes: [
            "print(name + '는 ' + str(age) + '살')",
            "print(name + '는 ' + int(age) + '살')",
            "print(name + '는 ' + age.str + '살')",
          ],
          duck: ['이름은 글자.', '나이는 숫자 $age.', '글자와 숫자를 + 로 붙이면...?'],
          hints: ['오류에 str 과 int 가 나와.', '글자끼리만 + 로 붙일 수 있어.', 'str(age) 로 바꿔 붙여.'],
          explain: '숫자 $age 를 str(age) 로 글자로 바꿔야 + 로 붙어요. f"{name}는 {age}살" 도 좋아요.',
        );
      case 'b_dict':
        final key = one(_keys);
        final wrong = key[0].toUpperCase() + key.substring(1);
        final who = one(_names);
        return BugProblem(
          id: id,
          branch: '자료구조',
          title: '회원 정보 꺼내기',
          story: "KeyError: '$wrong'",
          concept: 'py_dict',
          lang: 'python',
          lines: ["user = {'$key': '$who 값', 'id': ${pick(1, 99)}}", "value = user['$wrong']", 'print(value)'],
          bugLine: 1,
          fixes: ["value = user['$key']", "value = user[$key]", "value = user.$wrong"],
          duck: ['사전에 키 두 개를 넣었어.', "'$wrong' 키를 꺼내... 대문자였나?", '값을 찍어.'],
          hints: ['KeyError 는 그런 키가 없다는 뜻이야.', '키는 대소문자를 가려.', "'$key' 로 꺼내."],
          explain: "키는 대소문자까지 똑같아야 해요. '$wrong' 이 아니라 '$key' 예요. user.get('$key') 도 안전해요.",
        );
      case 'b_return':
        final a = pick(2, 9), b = pick(2, 9);
        return BugProblem(
          id: id,
          branch: '함수',
          title: '곱하기 함수',
          story: '결과가 ${a * b} 이 아니라 None 이 찍혀요.',
          concept: 'py_return',
          lang: 'python',
          lines: ['def mul(a, b):', '    result = a * b', 'answer = mul($a, $b)', 'print(answer)  # ${a * b}'],
          bugLine: 1,
          fixes: ['    return a * b', '    print(a * b)', '    result == a * b'],
          duck: ['곱하기 함수를 만들어.', '곱한 값을 result 에 담고... 그다음은?', '함수를 불러 받아.', '받은 값을 찍어.'],
          hints: ['함수가 아무것도 돌려주지 않으면 None 이야.', '값을 밖으로 내보내는 말이 빠졌어.', 'return a * b'],
          explain: 'return 이 없으면 함수는 None 을 돌려줘요. return a * b 로 값을 내보내요.',
        );
      case 'b_jsloop':
        final n = pick(3, 6);
        return BugProblem(
          id: id,
          branch: '자바스크립트',
          title: '목록 출력',
          story: '마지막에 undefined 가 하나 더 찍혀요.',
          concept: 'js_loop',
          lang: 'javascript',
          lines: [
            'const items = [${List.generate(n, (i) => "'${_fruits[i]}'").join(', ')}];',
            'for (let i = 0; i <= items.length; i++) {',
            '  console.log(items[i]);',
            '}',
          ],
          bugLine: 1,
          fixes: [
            'for (let i = 0; i < items.length; i++) {',
            'for (let i = 1; i <= items.length; i++) {',
            'for (let i = 0; i <= items.length - 0; i++) {',
          ],
          duck: ['과일 $n개.', 'i 가 0부터 길이까지... 길이랑 같아도 도네?', '하나씩 찍어.', '끝.'],
          hints: ['undefined 는 없는 칸을 읽었다는 뜻.', '칸 번호는 0 ~ 길이-1.', '<= 를 < 로.'],
          explain: '길이가 $n 이면 칸은 0~${n - 1} 이에요. i < items.length 로 써야 해요.',
        );
      case 'b_avg':
        final xs = List.generate(pick(3, 5), (_) => pick(60, 100));
        return BugProblem(
          id: id,
          branch: '함수',
          title: '평균 구하기',
          story: '평균이 너무 크게 나와요.',
          concept: 'py_return',
          lang: 'python',
          lines: ['scores = [${xs.join(', ')}]', 'total = sum(scores)', 'avg = total / 2', 'print(avg)'],
          bugLine: 2,
          fixes: ['avg = total / len(scores)', 'avg = total // 2', 'avg = sum / len(scores)'],
          duck: ['점수 ${xs.length}개.', '모두 더해.', '2로 나눠... 점수가 2개였나?', '찍어.'],
          hints: ['평균은 합계 ÷ 개수.', '개수가 늘 2 는 아니야.', 'len(scores) 로 나눠.'],
          explain: '점수가 ${xs.length}개라서 len(scores) 로 나눠야 해요. 숫자를 박아 두면 목록이 바뀔 때 틀려요.',
        );
      case 's_where':
        final lv = pick(2, 4);
        return ChoiceProblem(
          id: id,
          trunk: Trunk.sql,
          branch: '필터',
          title: '레벨 $lv 이상 개발자',
          story: '팀장님이 레벨 $lv 이상인 개발자 이름만 뽑아 달래요.',
          concept: 'sql_where',
          question: '맞는 쿼리는?',
          options: [
            'SELECT name FROM devs WHERE level >= $lv',
            'SELECT name FROM devs WHERE level > $lv',
            'SELECT name WHERE level >= $lv FROM devs',
          ],
          hints: ['이상은 같은 값도 들어가.', '> 는 초과, >= 는 이상.', 'WHERE 는 FROM 뒤에 와.'],
          explain: '"이상"은 >= 예요. 순서는 SELECT → FROM → WHERE.',
        );
      case 's_order':
        final col = one(['level', 'joined', 'score']);
        return ChoiceProblem(
          id: id,
          trunk: Trunk.sql,
          branch: '정렬',
          title: '$col 높은 순',
          story: '$col 이 높은 사람부터 보고 싶대요.',
          concept: 'sql_order',
          question: '맞는 쿼리는?',
          options: [
            'SELECT name FROM devs ORDER BY $col DESC',
            'SELECT name FROM devs ORDER BY $col',
            'SELECT name FROM devs SORT BY $col DESC',
          ],
          hints: ['높은 순은 내림차순.', 'ORDER BY 의 기본은 오름차순이야.', 'DESC 를 붙여.'],
          explain: 'ORDER BY 는 기본이 오름차순(ASC)이에요. 높은 순은 DESC 를 붙여요.',
        );
      case 's_group':
        final what = one(['팀별 인원', '팀별 버그 수']);
        return ChoiceProblem(
          id: id,
          trunk: Trunk.sql,
          branch: '그룹·집계',
          title: what,
          story: '$what 를 표로 보고 싶대요.',
          concept: 'sql_group',
          question: '맞는 쿼리는?',
          options: [
            'SELECT team, COUNT(*) FROM devs GROUP BY team',
            'SELECT team, COUNT(*) FROM devs ORDER BY team',
            'SELECT COUNT(team) FROM devs',
          ],
          hints: ['팀마다 묶어야 해.', '묶는 말은 GROUP BY.', 'GROUP BY team 과 COUNT(*).'],
          explain: 'GROUP BY team 으로 팀마다 묶고 COUNT(*) 로 셉니다.',
        );
      case 'g_restore':
        final f = one(['.env', 'secret.json', 'notes.txt', 'debug.log']);
        return ChoiceProblem(
          id: id,
          trunk: Trunk.git,
          branch: '되돌리기',
          title: '$f 무대에서 내리기',
          story: 'git add . 했더니 $f 까지 올라갔어요. 파일은 지우면 안 돼요.',
          concept: 'git_commit',
          question: '$f 만 스테이징에서 빼려면?',
          options: ['git restore --staged $f', 'git rm $f', 'git reset --hard'],
          hints: ['파일은 그대로 둬.', 'staged 가 들어가.', 'git restore --staged'],
          explain: 'restore --staged 는 파일은 두고 스테이징만 취소해요.',
        );
      case 'g_branch':
        final name = one(['login', 'search', 'profile', 'payment']);
        return ChoiceProblem(
          id: id,
          trunk: Trunk.git,
          branch: '브랜치',
          title: '$name 기능 시작',
          story: 'main 을 건드리지 않고 $name 기능을 만들고 싶어요.',
          concept: 'git_branch',
          question: '새 브랜치를 만들고 바로 옮겨 가려면?',
          options: ['git switch -c feat/$name', 'git branch -d feat/$name', 'git merge feat/$name'],
          hints: ['만들고(create) 옮겨 가기.', 'switch 에 옵션 하나.', 'git switch -c'],
          explain: 'switch -c 는 새 브랜치를 만들고 바로 옮겨 가요. (checkout -b 와 같아요)',
        );
      case 'g_revert':
        return ChoiceProblem(
          id: id,
          trunk: Trunk.git,
          branch: '되돌리기',
          title: '이미 올린 커밋 취소',
          story: '팀원도 받아 간 커밋 하나가 문제예요. 기록은 지우면 안 돼요.',
          concept: 'git_commit',
          question: '안전하게 되돌리려면?',
          options: ['git revert <커밋>', 'git reset --hard <커밋>', 'git push -f'],
          hints: ['남들도 받아 갔어.', '기록을 지우지 말고 "되돌리는 커밋"을 새로.', 'git revert'],
          explain: 'revert 는 되돌리는 커밋을 새로 만들어서 함께 쓰는 브랜치에서도 안전해요.',
        );
      case 't_slice':
        final xs = List.generate(pick(4, 6), (_) => pick(1, 9));
        final a = pick(1, 2);
        final want = xs.sublist(a);
        return ChoiceProblem(
          id: id,
          trunk: Trunk.test,
          branch: '출력 예측',
          title: '자르기 결과',
          story: '출력을 맞혀 보세요.',
          concept: 'py_index',
          question: '무엇이 찍힐까요?',
          code: 'x = [${xs.join(', ')}]\nprint(x[$a:])',
          options: ['[${want.join(', ')}]', '[${xs.sublist(a + 1).join(', ')}]', '[${xs.sublist(0, a).join(', ')}]'],
          hints: ['[$a:] 는 $a번 칸부터 끝까지.', '0번 칸은 ${xs[0]}.', '$a번 칸은 ${xs[a]}.'],
          explain: 'x[$a:] 는 $a번 칸부터 끝까지예요. 그래서 [${want.join(', ')}].',
        );
      case 't_len':
        final w = one(['hello', 'python', 'pixel', 'coffee', 'rain']);
        return ChoiceProblem(
          id: id,
          trunk: Trunk.test,
          branch: '문자열',
          title: '글자 수',
          story: '출력을 맞혀 보세요.',
          concept: 'py_index',
          question: '무엇이 찍힐까요?',
          code: "s = '$w'\nprint(len(s), s[-1])",
          options: ['${w.length} ${w[w.length - 1]}', '${w.length - 1} ${w[w.length - 1]}', '${w.length} ${w[0]}'],
          hints: ['len 은 글자 수.', "'$w' 는 ${w.length}글자.", '-1 은 마지막 글자.'],
          explain: "len('$w') 는 ${w.length}, s[-1] 은 마지막 글자 '${w[w.length - 1]}' 예요.",
        );
      case 't_loop':
        final n = pick(3, 6);
        var total = 0;
        for (var i = 0; i < n; i++) {
          if (i.isEven) total += i;
        }
        return ChoiceProblem(
          id: id,
          trunk: Trunk.test,
          branch: '출력 예측',
          title: '짝수만 더하기',
          story: '출력을 맞혀 보세요.',
          concept: 'py_range',
          question: '무엇이 찍힐까요?',
          code: 't = 0\nfor i in range($n):\n    if i % 2 == 0:\n        t += i\nprint(t)',
          options: ['$total', '${total + n}', '${total + 1}'],
          hints: ['range($n) 은 0~${n - 1}.', '짝수만 골라.', '0도 짝수야.'],
          explain: '0부터 ${n - 1} 중 짝수를 더하면 $total 이에요.',
        );
      case 't_bigo':
        final kind = pick(0, 2);
        final code = [
          'for i in range(n):\n    print(i)',
          'for i in range(n):\n    for j in range(n):\n        print(i, j)',
          'i = n\nwhile i > 1:\n    i = i // 2',
        ][kind];
        final ans = ['O(n)', 'O(n²)', 'O(log n)'][kind];
        final others = ['O(n)', 'O(n²)', 'O(log n)', 'O(1)']..remove(ans);
        return ChoiceProblem(
          id: id,
          trunk: Trunk.test,
          branch: '시간 복잡도',
          title: '얼마나 걸릴까',
          story: 'n 이 커질 때 이 코드의 시간 복잡도는?',
          concept: 'big_o',
          question: '시간 복잡도는?',
          code: code,
          options: [ans, others[0], others[1]],
          hints: [
            '반복이 몇 겹이야?',
            '반으로 줄면 log.',
            ['한 겹이면 n.', '두 겹이면 n×n.', '반씩 줄면 log n.'][kind],
          ],
          explain: '$ans 예요. ${['한 번 쭉 돌아요.', 'n 번 안에서 또 n 번 돌아요.', '매번 반으로 줄어요.'][kind]}',
        );
      case 't_dict':
        final ks = [..._fruits]..shuffle(r);
        final a = ks[0], b = ks[1];
        final va = pick(2, 9);
        final vb = 2 + (va - 2 + pick(1, 7)) % 8; // va 와 다른 2~9
        return ChoiceProblem(
          id: id,
          trunk: Trunk.test,
          branch: '출력 예측',
          title: '사전 덮어쓰기',
          story: '출력을 맞혀 보세요.',
          concept: 'py_dict',
          question: '무엇이 찍힐까요?',
          code: "d = {'$a': $va, '$b': $vb}\nd['$a'] = d['$b'] + 1\nprint(d['$a'])",
          options: ['${vb + 1}', '${va + 1}', '${va + vb}'],
          hints: ["'$a' 의 값을 새로 써.", "d['$b'] 는 $vb.", '$vb + 1.'],
          explain: "d['$a'] 를 d['$b'] + 1 = ${vb + 1} 로 덮어써요.",
        );
    }
    throw ArgumentError('모르는 틀: $tpl');
  }

  /// 모든 틀 이름 (시험용).
  static const allTemplates = [
    'b_index',
    'b_range',
    'b_type',
    'b_dict',
    'b_return',
    'b_jsloop',
    'b_avg',
    's_where',
    's_order',
    's_group',
    'g_restore',
    'g_branch',
    'g_revert',
    't_slice',
    't_len',
    't_loop',
    't_bigo',
    't_dict',
  ];
}

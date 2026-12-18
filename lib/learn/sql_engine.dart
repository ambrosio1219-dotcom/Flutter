/// 아주 작은 SQL 실행기. 게임 퍼즐에 쓰는 문장만 다룬다.
/// SELECT 열 FROM 표 [JOIN 표 ON a = b] [WHERE 조건] [GROUP BY 열] [ORDER BY 열 [DESC]]
library;

typedef SqlRow = Map<String, Object>;

class SqlTable {
  const SqlTable(this.name, this.columns, this.rows);
  final String name;
  final List<String> columns;
  final List<List<Object>> rows;
}

/// 게임 속 데이터. 작은 스타트업의 개발자와 버그.
const sqlTables = <String, SqlTable>{
  'devs': SqlTable('devs', [
    'id',
    'name',
    'team',
    'coffee'
  ], [
    [1, '지수', '백엔드', 4],
    [2, '도윤', '프론트', 2],
    [3, '하린', '백엔드', 5],
    [4, '서준', '데이터', 1],
    [5, '민지', '프론트', 3],
  ]),
  'bugs': SqlTable('bugs', [
    'id',
    'dev_id',
    'level',
    'status'
  ], [
    [101, 1, '높음', '열림'],
    [102, 2, '낮음', '닫힘'],
    [103, 1, '보통', '열림'],
    [104, 3, '높음', '닫힘'],
    [105, 5, '보통', '열림'],
    [106, 3, '낮음', '열림'],
  ]),
};

class Where {
  const Where(this.column, this.op, this.value);
  final String column;
  final String op; // = != > < >=
  final Object value;

  bool test(SqlRow r) {
    final v = r[column];
    if (v == null) return false;
    switch (op) {
      case '=':
        return v == value;
      case '!=':
        return v != value;
    }
    if (v is num && value is num) {
      final a = v, b = value as num;
      switch (op) {
        case '>':
          return a > b;
        case '<':
          return a < b;
        case '>=':
          return a >= b;
        case '<=':
          return a <= b;
      }
    }
    return false;
  }

  String get sql => '$column $op ${value is String ? "'$value'" : value}';
}

class Join {
  const Join(this.table, this.left, this.right);
  final String table;
  final String left; // 예: bugs.dev_id
  final String right; // 예: devs.id
}

class Order {
  const Order(this.column, {this.desc = false});
  final String column;
  final bool desc;
}

class SqlQuery {
  const SqlQuery({
    required this.select,
    required this.from,
    this.join,
    this.where,
    this.groupBy,
    this.orderBy,
  });
  final List<String> select; // 열 이름 또는 COUNT(*), SUM(열)
  final String from;
  final Join? join;
  final Where? where;
  final String? groupBy;
  final Order? orderBy;

  String get sql {
    final b = StringBuffer('SELECT ${select.join(', ')}\nFROM $from');
    if (join != null) b.write('\nJOIN ${join!.table} ON ${join!.left} = ${join!.right}');
    if (where != null) b.write('\nWHERE ${where!.sql}');
    if (groupBy != null) b.write('\nGROUP BY $groupBy');
    if (orderBy != null) b.write('\nORDER BY ${orderBy!.column}${orderBy!.desc ? ' DESC' : ''}');
    return b.toString();
  }
}

class SqlResult {
  const SqlResult(this.columns, this.rows, {this.error});
  final List<String> columns;
  final List<List<Object>> rows;
  final String? error;

  bool sameAs(SqlResult other, {bool ordered = false}) {
    if (error != null || other.error != null) return false;
    if (columns.length != other.columns.length) return false;
    for (var i = 0; i < columns.length; i++) {
      if (columns[i] != other.columns[i]) return false;
    }
    if (rows.length != other.rows.length) return false;
    final a = rows.map((r) => r.join('|')).toList();
    final b = other.rows.map((r) => r.join('|')).toList();
    if (!ordered) {
      a.sort();
      b.sort();
    }
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

List<SqlRow> _load(String table, {bool qualify = false}) {
  final t = sqlTables[table];
  if (t == null) return const [];
  return [
    for (final r in t.rows)
      {for (var i = 0; i < t.columns.length; i++) (qualify ? '$table.${t.columns[i]}' : t.columns[i]): r[i]}
  ];
}

SqlResult runSql(SqlQuery q) {
  if (q.select.isEmpty) return const SqlResult([], [], error: 'SELECT 뒤에 볼 열을 골라 주세요');
  if (!sqlTables.containsKey(q.from)) return const SqlResult([], [], error: 'FROM 표를 골라 주세요');
  List<SqlRow> rows;
  if (q.join != null) {
    final left = _load(q.from, qualify: true);
    final right = _load(q.join!.table, qualify: true);
    rows = [];
    for (final l in left) {
      for (final r in right) {
        final m = {...l, ...r};
        if (m[q.join!.left] != null && m[q.join!.left] == m[q.join!.right]) rows.add(m);
      }
    }
  } else {
    rows = _load(q.from);
  }
  if (q.where != null) {
    if (rows.isNotEmpty && !rows.first.containsKey(q.where!.column)) {
      return SqlResult([], [], error: '${q.where!.column} 열이 없어요');
    }
    rows = rows.where(q.where!.test).toList();
  }

  Object agg(String expr, List<SqlRow> group) {
    if (expr == 'COUNT(*)') return group.length;
    final m = RegExp(r'^(SUM|MAX|MIN|AVG)\((.+)\)$').firstMatch(expr);
    if (m != null) {
      final col = m.group(2)!;
      final vals = group.map((r) => r[col]).whereType<num>().toList();
      if (vals.isEmpty) return 0;
      switch (m.group(1)) {
        case 'SUM':
          return vals.fold<num>(0, (a, b) => a + b);
        case 'MAX':
          return vals.reduce((a, b) => a > b ? a : b);
        case 'MIN':
          return vals.reduce((a, b) => a < b ? a : b);
        case 'AVG':
          final s = vals.fold<num>(0, (a, b) => a + b) / vals.length;
          return (s * 10).round() / 10;
      }
    }
    return group.isEmpty ? '' : (group.first[expr] ?? '?');
  }

  bool isAgg(String e) => e.contains('(');

  List<SqlRow> outRows;
  if (q.groupBy != null || q.select.any(isAgg)) {
    final groups = <Object, List<SqlRow>>{};
    for (final r in rows) {
      final k = q.groupBy == null ? '' : (r[q.groupBy!] ?? '');
      groups.putIfAbsent(k, () => []).add(r);
    }
    if (q.groupBy == null && groups.isEmpty) groups[''] = [];
    for (final e in q.select) {
      if (!isAgg(e) && e != q.groupBy) {
        return SqlResult([], [], error: '$e 는 GROUP BY 에 없어서 묶을 수 없어요');
      }
    }
    outRows = [
      for (final g in groups.entries) {for (final e in q.select) e: agg(e, g.value)}
    ];
  } else {
    for (final e in q.select) {
      if (rows.isNotEmpty && !rows.first.containsKey(e)) {
        return SqlResult([], [], error: '$e 열이 없어요');
      }
    }
    outRows = [
      for (final r in rows) {for (final e in q.select) e: r[e] ?? '', '__src': r}
    ];
  }

  if (q.orderBy != null) {
    final c = q.orderBy!.column;
    Object? key(SqlRow r) => r[c] ?? (r['__src'] as SqlRow?)?[c];
    int cmp(SqlRow a, SqlRow b) {
      final x = key(a), y = key(b);
      int v;
      if (x is num && y is num) {
        v = x.compareTo(y);
      } else {
        v = '$x'.compareTo('$y');
      }
      return q.orderBy!.desc ? -v : v;
    }

    // 같은 값은 원래 순서를 지키도록 번호를 붙여 정렬
    final indexed = [for (var i = 0; i < outRows.length; i++) (i, outRows[i])];
    indexed.sort((a, b) {
      final v = cmp(a.$2, b.$2);
      return v != 0 ? v : a.$1.compareTo(b.$1);
    });
    outRows = [for (final e in indexed) e.$2];
  }

  return SqlResult(
    q.select,
    [
      for (final r in outRows) [for (final e in q.select) r[e] ?? '']
    ],
  );
}

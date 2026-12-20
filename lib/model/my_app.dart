/// 내가 만든 앱 하나. 모니터의 "내 앱" 에서 기획·개발·출시·업데이트한다.
class MyApp {
  MyApp({required this.name, required this.idea, required this.startDay});

  String name;

  /// 아이디어 id (my_app_sim.dart 의 appIdeas).
  String idea;
  int startDay;

  /// 0 개발 중, 1 출시됨, 2 쉬는 중(새 앱을 시작해서 손을 뗀 앱).
  int stage = 0;
  int progress = 0; // 0~100
  int quality = 0; // 0~100
  int users = 0;
  double rating = 0;
  int bugs = 0;
  int version = 1;
  int earned = 0;
  int lastIncome = 0;
  int lastGrowth = 0;
  int launchDay = 0;
  int updates = 0;

  /// 사용자 리뷰. [별점, 글, 답글 상태('' 아직, 'thanks', 'sorry', 'ignore', 'fight'), 종류('normal','troll','bug')].
  final List<List<String>> reviews = [];

  bool get released => stage >= 1;

  Map<String, dynamic> toJson() => {
    'name': name,
    'idea': idea,
    'start': startDay,
    'stage': stage,
    'progress': progress,
    'quality': quality,
    'users': users,
    'rating': rating,
    'bugs': bugs,
    'version': version,
    'earned': earned,
    'lastIncome': lastIncome,
    'lastGrowth': lastGrowth,
    'launch': launchDay,
    'updates': updates,
    'reviews': reviews,
  };

  static MyApp? fromJson(Object? j) {
    if (j is! Map) return null;
    int i(String k) => (j[k] as num?)?.toInt() ?? 0;
    final a = MyApp(name: (j['name'] as String?) ?? '내 앱', idea: (j['idea'] as String?) ?? 'todo', startDay: i('start'))
      ..stage = i('stage')
      ..progress = i('progress')
      ..quality = i('quality')
      ..users = i('users')
      ..rating = (j['rating'] as num?)?.toDouble() ?? 0
      ..bugs = i('bugs')
      ..version = i('version').clamp(1, 999)
      ..earned = i('earned')
      ..lastIncome = i('lastIncome')
      ..lastGrowth = i('lastGrowth')
      ..launchDay = i('launch')
      ..updates = i('updates');
    final rs = j['reviews'];
    if (rs is List) {
      for (final r in rs) {
        if (r is List && r.length >= 4) a.reviews.add([for (final x in r.take(4)) '$x']);
      }
    }
    return a;
  }
}

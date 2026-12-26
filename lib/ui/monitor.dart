import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../ai/diary.dart';
import '../ai/interview.dart';
import '../ai/mentor.dart';
import '../ai/review.dart';
import '../game/decor.dart';
import '../game/career_path.dart';
import '../game/economy.dart';
import '../game/life.dart';
import '../game/my_app_sim.dart';
import '../game/people.dart';
import '../model/my_app.dart';
import '../model/team.dart';
import '../learn/content.dart';
import '../model/progress.dart';
import 'desk_hub.dart';
import 'faces.dart';
import 'ide.dart';
import 'pixel.dart';
import '../game/guitar.dart';
import 'guitar_icon.dart';

/// 모니터 안에서 게임에 부탁하는 일들.
class MonitorHooks {
  MonitorHooks({
    required this.progress,
    required this.clock,
    required this.openProblem,
    required this.openJob,
    required this.sideProject,
    required this.buy,
    required this.reward,
    required this.log,
    required this.save,
    required this.sfx,
    required this.standUp,
    required this.work,
    required this.notify,
    required this.allNight,
    required this.minuteNow,
    required this.story,
  });
  final Progress progress;
  final String Function() clock;
  final void Function(Problem p) openProblem;
  final void Function(Job j) openJob;
  final VoidCallback sideProject;
  final void Function(ShopItem it) buy;

  /// 리뷰·면접처럼 모니터 앱에서 번 보상. [kind]는 일기 기록 종류.
  final void Function(String kind, String what, int coins) reward;
  final void Function(String kind, String what) log;
  final VoidCallback save;
  final void Function(String name) sfx;
  final VoidCallback standUp;

  /// 시간과 컨디션을 쓰는 일 (개발하기 등). 하루가 거의 끝났으면 false.
  final bool Function(int minutes, int conditionCost) work;

  /// 짧은 알림.
  final void Function(String text) notify;

  /// 밤새기 (오늘 하루를 새벽 3시까지 늘린다).
  final VoidCallback allNight;

  /// 지금 시각 (분, 밤새면 24시를 넘는다).
  final int Function() minuteNow;

  /// 친해져서 새로 열린 이야기들을 보여 준다.
  final void Function(List<StoryBeat> beats) story;
}

/// 앱 목록 (바탕화면 아이콘 순서).
const monitorApps = <(String, String)>[
  ('learn', '학습 나무'),
  ('jobs', '외주 게시판'),
  ('chat', '민지 선배'),
  ('review', '코드 리뷰'),
  ('interview', '모의 면접'),
  ('diary', '일기장'),
  ('shop', '데브몰'),
  ('awards', '업적'),
  ('calendar', '달력'),
  ('myapp', '내 앱'),
  ('path', '진로'),
  ('friends', '친구'),
  ('team', '팀플'),
  ('side', '사이드 프로젝트'),
];

String appTitle(String id) => monitorApps.firstWhere((a) => a.$1 == id, orElse: () => (id, id)).$2;

/// 모니터 테두리까지 꽉 찬 화면. 안에 작은 컴퓨터 바탕화면과 앱 창이 뜬다.
class MonitorView extends StatelessWidget {
  const MonitorView({
    super.key,
    required this.hooks,
    required this.app,
    required this.onApp,
    this.overlay,
    this.overlayPath = '',
    this.onOverlayBack,
  });
  final MonitorHooks hooks;
  final String? app;
  final void Function(String? app) onApp;

  /// 앱 위에 겹쳐 여는 문제·개념 화면.
  final Widget? overlay;
  final String overlayPath;
  final VoidCallback? onOverlayBack;

  /// 모니터 한 대의 크기 (가로로 긴 16:9). 폰을 세로로 들면 옆으로 눕혀 보여 준다.
  static const Size size = Size(720, 405);
  static const screen = EdgeInsets.fromLTRB(16, 16, 16, 28);

  @override
  Widget build(BuildContext context) {
    final Widget content;
    if (overlay != null) {
      content = IdeWindow(
        path: overlayPath,
        closeLabel: '뒤로',
        onClose: onOverlayBack ?? () {},
        child: _Readable(child: overlay!),
      );
    } else if (app == null) {
      content = _Desktop(hooks: hooks, onApp: onApp);
    } else {
      content = IdeWindow(
        path: '~/apps/${appTitle(app!)}',
        closeLabel: '닫기',
        onClose: () {
          hooks.sfx('tap');
          onApp(null);
        },
        child: _appBody(app!),
      );
    }
    return CustomPaint(
      painter: _Bezel(),
      child: Padding(
        padding: screen,
        child: ClipRect(
          child: Stack(
            children: [
              const Positioned.fill(child: CustomPaint(painter: _Wallpaper())),
              Positioned(left: 4, right: 4, top: 4, bottom: 28, child: content),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 24,
                child: _Taskbar(hooks: hooks, app: app, onApp: onApp),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _appBody(String id) {
    final p = hooks.progress;
    switch (id) {
      case 'learn':
        final info = pathInfo(p);
        final hub = DeskHub(progress: p, onProblem: hooks.openProblem, onSide: hooks.sideProject);
        if (info == null) return _Readable(child: hub);
        return _Readable(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                margin: const EdgeInsets.fromLTRB(10, 6, 10, 0),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                color: const Color(0x337fd1b9),
                child: Text(
                  '진로: ${info.title} · 추천 줄기 ${info.trunks.map((t) => trunkInfo(t).title).join(', ')} (능력치 +1 더)',
                  style: px(10, color: Pal.green),
                ),
              ),
              Expanded(child: hub),
            ],
          ),
        );
      case 'jobs':
        return _JobsApp(hooks: hooks);
      case 'chat':
        return _ChatApp(hooks: hooks);
      case 'review':
        return _Readable(width: 640, child: _ReviewApp(hooks: hooks));
      case 'interview':
        return _Readable(child: _InterviewApp(hooks: hooks));
      case 'diary':
        return _Readable(child: _DiaryApp(hooks: hooks));
      case 'shop':
        return _ShopApp(hooks: hooks);
      case 'awards':
        return _AwardsApp(hooks: hooks);
      case 'myapp':
        return _MyAppApp(hooks: hooks);
      case 'calendar':
        return _CalendarApp(hooks: hooks);
      case 'path':
        return _PathApp(hooks: hooks);
      case 'friends':
        return _FriendsApp(hooks: hooks);
      case 'team':
        return _TeamApp(hooks: hooks);
    }
    return const SizedBox.shrink();
  }
}

// ───────────────── 테두리와 바탕화면 ─────────────────

class _Bezel extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    // 바깥 테두리 (모니터 몸체)
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xff1f2029));
    c.drawRect(Rect.fromLTWH(0, 0, w, 2), Paint()..color = const Color(0xff3a3c4a));
    c.drawRect(Rect.fromLTWH(0, 0, 2, h), Paint()..color = const Color(0xff33343f));
    c.drawRect(Rect.fromLTWH(w - 2, 0, 2, h), Paint()..color = const Color(0xff15161c));
    c.drawRect(Rect.fromLTWH(0, h - 2, w, 2), Paint()..color = const Color(0xff15161c));
    // 화면 안쪽 그늘
    final scr = MonitorView.screen.deflateRect(Offset.zero & s);
    c.drawRect(scr.inflate(2), Paint()..color = const Color(0xff0c0d12));
    // 웹캠
    c.drawRect(Rect.fromLTWH(w / 2 - 2, 6, 4, 4), Paint()..color = const Color(0xff0c0d12));
    c.drawRect(Rect.fromLTWH(w / 2 - 1, 7, 1, 1), Paint()..color = const Color(0xff4f6a9a));
    // 아래 턱: 글자와 전원 불빛
    c.drawRect(Rect.fromLTWH(w / 2 - 22, h - 15, 44, 2), Paint()..color = const Color(0xff3a3c4a));
    c.drawRect(Rect.fromLTWH(w - 26, h - 16, 3, 3), Paint()..color = const Color(0xff7dd3a8));
    c.drawRect(Rect.fromLTWH(w - 27, h - 17, 5, 5), Paint()..color = const Color(0x307dd3a8));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Wallpaper extends CustomPainter {
  const _Wallpaper();

  @override
  void paint(Canvas c, Size s) {
    const cols = [Color(0xff1a1f3a), Color(0xff2b2f58), Color(0xff4a3f6e), Color(0xff7a5a7e)];
    const bands = 16;
    for (var i = 0; i < bands; i++) {
      final t = i / (bands - 1);
      final col = t < .5 ? Color.lerp(cols[0], cols[1], t * 2)! : Color.lerp(cols[1], cols[3], (t - .5) * 2)!;
      c.drawRect(Rect.fromLTWH(0, s.height * i / bands, s.width, s.height / bands + 1), Paint()..color = col);
    }
    // 별
    final r = Random(4);
    for (var i = 0; i < 40; i++) {
      c.drawRect(
        Rect.fromLTWH(r.nextDouble() * s.width, r.nextDouble() * s.height * .5, 1, 1),
        Paint()..color = const Color(0x99ffffff),
      );
    }
    // 언덕과 작은 집 (바탕화면 그림)
    final hill = Path()..moveTo(0, s.height * .78);
    for (var x = 0.0; x <= s.width; x += 6) {
      hill.lineTo(x, s.height * .78 - sin(x / 40) * 10 - 6);
    }
    hill
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    c.drawPath(hill, Paint()..color = const Color(0xff2a2244));
    c.drawRect(Rect.fromLTWH(s.width * .7, s.height * .7, 18, 14), Paint()..color = const Color(0xff3b3058));
    c.drawRect(Rect.fromLTWH(s.width * .7 + 6, s.height * .7 + 4, 4, 4), Paint()..color = const Color(0xfff2c879));
    c.drawCircle(Offset(s.width * .86, s.height * .07), 7, Paint()..color = const Color(0xfffbe7a1));
    c.drawCircle(Offset(s.width * .86 + 3, s.height * .07 - 2), 6, Paint()..color = cols[0]);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Taskbar extends StatelessWidget {
  const _Taskbar({required this.hooks, required this.app, required this.onApp});
  final MonitorHooks hooks;
  final String? app;
  final void Function(String?) onApp;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xee10131f),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: '자리에서 일어나기',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: hooks.standUp,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                color: const Color(0xff2a3554),
                child: Text('◀ 일어나기', style: px(10, color: Pal.note)),
              ),
            ),
          ),
          const SizedBox(width: 6),
          if (app != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onApp(null),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                color: const Color(0xff1b2338),
                child: Text('바탕화면', style: px(10, color: Pal.ideText)),
              ),
            ),
          const Spacer(),
          if (hooks.progress.allNightTonight)
            Text('밤샘 중  ', style: px(10, color: Pal.coral))
          else if (hooks.minuteNow() >= 22 * 60)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Semantics(
                button: true,
                label: '밤새기',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: hooks.allNight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    color: const Color(0xff4a2633),
                    child: Text('밤새기', style: px(10, color: Pal.coral)),
                  ),
                ),
              ),
            ),
          Text(
            '멘탈 ${hooks.progress.mental}${hooks.progress.burnedOut ? ' 번아웃' : ''}  ',
            style: px(
              10,
              color: hooks.progress.mental >= 50 ? Pal.green : (hooks.progress.burnedOut ? Pal.coral : Pal.yellow),
            ),
          ),
          Text('${hooks.progress.money}코인', style: mono(10, color: Pal.yellow)),
          const SizedBox(width: 8),
          Text(hooks.clock(), style: mono(10, color: Pal.ideText)),
        ],
      ),
    );
  }
}

// ───────────────── 바탕화면 ─────────────────

class _Desktop extends StatelessWidget {
  const _Desktop({required this.hooks, required this.onApp});
  final MonitorHooks hooks;
  final void Function(String?) onApp;

  int? _badge(String id) {
    final p = hooks.progress;
    switch (id) {
      case 'jobs':
        final left = todaysJobs(p).where((j) => !p.jobsFinished.contains(j.seed)).length;
        return left == 0 ? null : left;
      case 'chat':
        return (p.mentorMem['lastDay'] ?? 0) != p.day ? 1 : null;
      case 'myapp':
        final a = currentApp(p);
        final n = a == null ? 0 : a.reviews.where((r) => r[2].isEmpty).length;
        return n == 0 ? null : n;
      case 'path':
        return canPickPath(p) && p.path.isEmpty ? 1 : null;
      case 'team':
        return p.team != null && teamDaysLeft(p) <= 1 ? 1 : null;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final p = hooks.progress;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 6),
        Text('  jiseok@devlife', style: mono(10, color: const Color(0xffb9c2dd))),
        Text('  ${p.career.title} · ${roomNames[p.roomLevel]}', style: px(10, color: const Color(0xff8f9ac0))),
        const SizedBox(height: 10),
        Expanded(
          child: GridView.count(
            crossAxisCount: 6,
            mainAxisSpacing: 2,
            crossAxisSpacing: 4,
            childAspectRatio: 1.25,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            children: [
              for (final (id, name) in monitorApps)
                Semantics(
                  button: true,
                  label: name,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      hooks.sfx('tap');
                      if (id == 'side') {
                        hooks.sideProject();
                      } else {
                        onApp(id);
                      }
                    },
                    child: Column(
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                color: const Color(0x55101320),
                                border: Border.all(color: const Color(0x33ffffff)),
                              ),
                              alignment: Alignment.center,
                              child: CustomPaint(size: const Size(42, 42), painter: _AppIcon(id)),
                            ),
                            if (_badge(id) != null)
                              Positioned(
                                right: -4,
                                top: -4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                  color: Pal.coral,
                                  child: Text('${_badge(id)}', style: mono(9, color: const Color(0xffffffff))),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          name,
                          textAlign: TextAlign.center,
                          style: px(10, color: const Color(0xffe8ecf8)),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 14 x 14 픽셀 앱 아이콘.
class _AppIcon extends CustomPainter {
  _AppIcon(this.id);
  final String id;

  static const _pal = {
    'k': Color(0xff1d1e24),
    'g': Color(0xff7fd1b9),
    'G': Color(0xff3e8f8a),
    'y': Color(0xfff2c879),
    'Y': Color(0xffd6a94a),
    'b': Color(0xff9aa8ff),
    'B': Color(0xff5d6bd0),
    'r': Color(0xffe58a9a),
    'w': Color(0xfff6eedd),
    'o': Color(0xffc9772f),
    'p': Color(0xffb9a4e3),
    'n': Color(0xff8a5a3c),
    's': Color(0xfff3cfb1),
  };

  static const _icons = <String, List<String>>{
    'learn': [
      '.....gg.......',
      '...gggGgg.....',
      '..ggGggggg....',
      '.gggggGggGg...',
      '.ggGgggggggg..',
      '..gggggGggg...',
      '...ggggggg....',
      '......nn......',
      '......nn......',
      '......nn......',
      '.....nnnn.....',
      '....nn..nn....',
      '..............',
      '..............',
    ],
    'jobs': [
      '..............',
      '.....nnnn.....',
      '....n....n....',
      '.oooooooooooo.',
      '.oooooooooooo.',
      '.ooooooyyoooo.',
      '.nnnnnnyynnnn.',
      '.oooooooooooo.',
      '.oooooooooooo.',
      '.oooooooooooo.',
      '.nnnnnnnnnnnn.',
      '..............',
      '..............',
      '..............',
    ],
    'chat': [
      '..............',
      '.wwwwwwwwwww..',
      '.wwwwwwwwwww..',
      '.wkkwwkkwwkkw.',
      '.wwwwwwwwwww..',
      '.wwwwwwwwwww..',
      '...ww.........',
      '..w....bbbbbbb',
      '.......bbbbbbb',
      '.......bBbbBbb',
      '.......bbbbbbb',
      '...........bb.',
      '............b.',
      '..............',
    ],
    'review': [
      '..............',
      '...bbbbb......',
      '..b.....b.....',
      '.b..ggg..b....',
      '.b.......b....',
      '.b..rr...b....',
      '.b.......b....',
      '..b.....b.....',
      '...bbbbbkk....',
      '.........kk...',
      '..........kk..',
      '...........kk.',
      '..............',
      '..............',
    ],
    'interview': [
      '.....wwww.....',
      '....wwwwww....',
      '....w.rr.w....',
      '.....wrrw.....',
      '......rr......',
      '.....rrrr.....',
      '.....rrrr.....',
      '....rrrrrr....',
      '....rrrrrr....',
      '.....rrrr.....',
      '......rr......',
      '..............',
      '..............',
      '..............',
    ],
    'diary': [
      '..............',
      '..pppppppppp..',
      '..pwwwwwwwwp..',
      '..pwkkkkkwwp..',
      '..pwwwwwwwwp..',
      '..pwkkkkwwwp..',
      '..pwwwwwwwwp..',
      '..pwkkkkkkwp..',
      '..pwwwwwwwwp..',
      '..pwwwwwrwwp..',
      '..pppppprppp..',
      '.......r......',
      '..............',
      '..............',
    ],
    'shop': [
      '..............',
      'kk............',
      '.k............',
      '.kyyyyyyyyyy..',
      '.kyyYyyYyyYy..',
      '..kyyyyyyyy...',
      '..kyyYyyYyy...',
      '...kkkkkkkk...',
      '...k......k...',
      '..............',
      '...kk....kk...',
      '...kk....kk...',
      '..............',
      '..............',
    ],
    'awards': [
      '..............',
      '..yyyyyyyyyy..',
      '.yyyyyyyyyyyy.',
      '.y.yyyyyyyy.y.',
      '.y.yyyyyyyy.y.',
      '..yyyyyyyyyy..',
      '...yyyyyyyy...',
      '.....yyyy.....',
      '......yy......',
      '......yy......',
      '....YYYYYY....',
      '....YYYYYY....',
      '..............',
      '..............',
    ],
    'calendar': [
      '..k.......k...',
      '.rrrrrrrrrrr..',
      '.rrrrrrrrrrr..',
      '.wwwwwwwwwww..',
      '.wkwkwkwkwkw..',
      '.wwwwwwwwwww..',
      '.wkwkwrrkwkw..',
      '.wwwwwrrwwww..',
      '.wkwkwkwkwkw..',
      '.wwwwwwwwwww..',
      '.wkwkwkwkwww..',
      '.wwwwwwwwwww..',
      '..............',
      '..............',
    ],
    'myapp': [
      '...kkkkkkkk...',
      '...kwwwwwwk...',
      '...kwrrwrrk...',
      '...kwrrrrrk...',
      '...kwwrrrwk...',
      '...kwwwrwwk...',
      '...kwwwwwwk...',
      '...kbbbbbbk...',
      '...kwwwwwwk...',
      '...kwgggwwk...',
      '...kwwwwwwk...',
      '...kkkkkkkk...',
      '......kk......',
      '..............',
    ],
    'path': [
      '......nn......',
      '..yyyyyyyyy...',
      '..yyyyyyyyyy..',
      '..yyyyyyyyy...',
      '......nn......',
      '...ggggggggg..',
      '..gggggggggg..',
      '...ggggggggg..',
      '......nn......',
      '......nn......',
      '......nn......',
      '.....nnnn.....',
      '....GGGGGG....',
      '..............',
    ],
    'friends': [
      '..............',
      '..nnnn....kkk.',
      '.nnnnnn..kkkkk',
      '.nssssn..kssss',
      '.sksksn..skssk',
      '.ssssss..sssss',
      '..srrs....sss.',
      '..rrrr...bbbb.',
      '.rrrrrr.bbbbbb',
      '.rrrrrr.bbbbbb',
      '.rrrrrr.bbbbbb',
      '..............',
      '..............',
      '..............',
    ],
    'team': [
      '.kkkkkkkkkkkk.',
      '.kwwwwwwwwwwk.',
      '.kwBBwBBwBBwk.',
      '.kwwwwwwwwwwk.',
      '.kwyywggwrrwk.',
      '.kwyywggwrrwk.',
      '.kwwwwwwwwwwk.',
      '.kwyywggwwwwk.',
      '.kwyywggwwwwk.',
      '.kwwwwwwwwwwk.',
      '.kwyywwwwwwwk.',
      '.kwyywwwwwwwk.',
      '.kkkkkkkkkkkk.',
      '....k....k....',
    ],
    'side': [
      '......ww......',
      '.....wwww.....',
      '.....wbbw.....',
      '.....wwww.....',
      '.....wwww.....',
      '....rwwwwr....',
      '...rrwwwwrr...',
      '...r.wwww.r...',
      '.....oyyo.....',
      '......yy......',
      '......oo......',
      '..............',
      '..............',
      '..............',
    ],
  };

  @override
  void paint(Canvas c, Size s) {
    final rows = _icons[id];
    if (rows == null) return;
    final k = s.width / 14;
    final paint = Paint();
    for (var y = 0; y < rows.length; y++) {
      for (var x = 0; x < rows[y].length; x++) {
        final col = _pal[rows[y][x]];
        if (col == null) continue;
        paint.color = col;
        c.drawRect(Rect.fromLTWH(x * k, y * k, k, k), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AppIcon o) => o.id != id;
}

// ───────────────── 공통 조각 ─────────────────

Widget _head(String title, [String? sub]) => Padding(
  padding: const EdgeInsets.only(bottom: 6),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: px(14, color: Pal.ideText, bold: true)),
      if (sub != null) Text(sub, style: px(10, color: Pal.ideDim)),
    ],
  ),
);

/// 넓은 모니터에서는 카드를 두 줄로 늘어놓는다.
Widget _grid(List<Widget> children) => LayoutBuilder(
  builder: (context, box) {
    if (box.maxWidth < 460) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
    final w = (box.maxWidth - 8) / 2;
    return Wrap(
      spacing: 8,
      children: [for (final c in children) SizedBox(width: w, child: c)],
    );
  },
);

/// 글이 많은 화면은 너무 넓게 퍼지지 않게 가운데에 모은다.
class _Readable extends StatelessWidget {
  const _Readable({required this.child, this.width = 580});
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: child,
    ),
  );
}

Widget _card({required Widget child, Color edge = Pal.green}) => Container(
  margin: const EdgeInsets.only(bottom: 6),
  padding: const EdgeInsets.all(8),
  decoration: BoxDecoration(
    color: Pal.ideLine,
    border: Border(left: BorderSide(color: edge, width: 3)),
  ),
  child: child,
);

Widget _btn(String label, VoidCallback? onTap, {Color color = Pal.green}) => GestureDetector(
  behavior: HitTestBehavior.opaque,
  onTap: onTap,
  child: Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: onTap == null ? const Color(0xff232a3d) : color.withValues(alpha: .18),
      border: Border.all(color: onTap == null ? const Color(0xff3a4566) : color),
    ),
    child: Text(label, style: px(11, color: onTap == null ? Pal.ideDim : color, bold: true)),
  ),
);

String _stars(int n) => '★' * n + '☆' * (3 - n);

// ───────────────── 외주 게시판 ─────────────────

class _JobsApp extends StatelessWidget {
  const _JobsApp({required this.hooks});
  final MonitorHooks hooks;

  @override
  Widget build(BuildContext context) {
    final p = hooks.progress;
    final jobs = todaysJobs(p);
    final bonus = jobBonus(p);
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        _head('오늘의 외주 의뢰', '의뢰마다 문제 하나. 풀면 바로 코인을 받아요. 내일 새 의뢰가 와요.'),
        if (bonus > 1) Text('장비 덕분에 보상 +${((bonus - 1) * 100).round()}%', style: px(10, color: Pal.yellow)),
        const SizedBox(height: 4),
        _grid([
          for (final j in jobs)
            _card(
              edge: p.jobsFinished.contains(j.seed) ? Pal.ideDim : [Pal.green, Pal.yellow, Pal.coral][j.level - 1],
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(j.client, style: px(10, color: Pal.ideDim)),
                        Text(j.title, style: px(12, color: Pal.ideText, bold: true)),
                        Text('${trunkInfo(j.trunk).title} · 난이도 ${_stars(j.level)}', style: px(10, color: Pal.ideDim)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  p.jobsFinished.contains(j.seed)
                      ? Text('끝냄', style: px(11, color: Pal.ideDim))
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('${jobPay(p, j)}코인', style: mono(11, color: Pal.yellow)),
                            const SizedBox(height: 4),
                            _btn('맡기', () => hooks.openJob(j)),
                          ],
                        ),
                ],
              ),
            ),
        ]),
        const SizedBox(height: 4),
        Text('문제는 출제 프로그램이 숫자와 이름을 바꿔 매번 새로 만들어요.', style: px(9, color: Pal.ideDim)),
      ],
    );
  }
}

// ───────────────── 민지 선배 메신저 ─────────────────

class _ChatApp extends StatefulWidget {
  const _ChatApp({required this.hooks});
  final MonitorHooks hooks;

  @override
  State<_ChatApp> createState() => _ChatAppState();
}

class _ChatAppState extends State<_ChatApp> {
  final ctrl = TextEditingController();
  final focus = FocusNode();
  final scroll = ScrollController();
  bool typing = false;
  late final Mentor mentor = Mentor(widget.hooks.progress);

  @override
  void initState() {
    super.initState();
    final g = mentor.greeting();
    if (g != null) {
      mentor.record('minji', g);
      widget.hooks.save();
    }
  }

  @override
  void dispose() {
    ctrl.dispose();
    focus.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _send(String text) {
    final t = text.trim();
    if (t.isEmpty || typing) return;
    ctrl.clear();
    final p = widget.hooks.progress;
    mentor.record('me', t);
    if (!p.todayLog.any((e) => e.startsWith('chat|'))) widget.hooks.log('chat', '');
    // 하루 첫 메신저 대화는 선배와 조금 더 가까워진다.
    if (p.talkedDay['minji_chat'] != p.day) {
      p.talkedDay['minji_chat'] = p.day;
      widget.hooks.story(addBond(p, 'minji', 3));
    }
    setState(() => typing = true);
    widget.hooks.sfx('tap');
    Future.delayed(Duration(milliseconds: 600 + min(900, t.length * 30)), () {
      if (!mounted) return;
      mentor.record('minji', mentor.reply(t));
      widget.hooks.sfx('page');
      widget.hooks.save();
      setState(() => typing = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.hooks.progress;
    final msgs = p.chat.reversed.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          color: const Color(0xff1b2338),
          child: Row(
            children: [
              const PixelFace(seniorFace, seniorColors, scale: 2),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('민지 선배', style: px(12, color: Pal.ideText, bold: true)),
                    Text(
                      typing ? '입력 중...' : '5년 차 백엔드 · 대화를 기억해요',
                      style: px(9, color: typing ? Pal.green : Pal.ideDim),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            controller: scroll,
            reverse: true,
            padding: const EdgeInsets.all(8),
            children: [if (typing) _bubble('minji', '...'), for (final m in msgs) _bubble(m[0], m[1])],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 2, 6, 2),
          child: Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [for (final s in mentor.suggestions()) _btn(s, typing ? null : () => _send(s), color: Pal.blue)],
          ),
        ),
        Container(
          margin: const EdgeInsets.all(6),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          color: const Color(0xff0d1220),
          child: Row(
            children: [
              Expanded(
                // 입력칸을 누르면 글자를 쓸 수 있게 (EditableText 는 스스로 포커스를 잡지 않는다)
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: focus.requestFocus,
                  child: Stack(
                    children: [
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: ctrl,
                        builder: (context, v, _) => v.text.isEmpty
                            ? IgnorePointer(
                                child: Text('선배에게 하고 싶은 말', style: px(12, color: Pal.ideDim)),
                              )
                            : const SizedBox.shrink(),
                      ),
                      // 웹 화면 읽기 층에서 입력칸이 '사용 안 함'으로 잡히면 눌러도 키보드가 안 뜬다.
                      Semantics(
                        enabled: true,
                        onTap: focus.requestFocus,
                        child: EditableText(
                          controller: ctrl,
                          focusNode: focus,
                          style: px(12, color: Pal.ideText),
                          cursorColor: Pal.green,
                          backgroundCursorColor: Pal.ideDim,
                          onSubmitted: _send,
                          textInputAction: TextInputAction.send,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _btn('보내기', typing ? null : () => _send(ctrl.text), color: Pal.green),
            ],
          ),
        ),
      ],
    );
  }

  Widget _bubble(String who, String text) {
    final me = who == 'me';
    return Align(
      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        constraints: const BoxConstraints(maxWidth: 400),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        color: me ? const Color(0xff2d5a4f) : const Color(0xfff6eedd),
        child: Text(text, style: px(11, color: me ? Pal.ideText : Pal.ink)),
      ),
    );
  }
}

// ───────────────── 코드 리뷰 ─────────────────

class _ReviewApp extends StatefulWidget {
  const _ReviewApp({required this.hooks});
  final MonitorHooks hooks;

  @override
  State<_ReviewApp> createState() => _ReviewAppState();
}

class _ReviewAppState extends State<_ReviewApp> {
  PullRequest? pr;
  final Set<int> flags = {};
  ReviewResult? result;

  int _best(PullRequest x) => widget.hooks.progress.mentorMem['pr:${x.id}'] ?? -1;

  void _submit() {
    final res = gradeReview(pr!, flags);
    final p = widget.hooks.progress;
    final before = _best(pr!);
    p.reviewsDone++;
    if (res.score > p.bestReview) p.bestReview = res.score;
    // 같은 PR 은 점수가 올랐을 때만 보상 (오른 만큼)
    final pay = res.score > before ? max(0, reviewPay(res.score) - (before < 0 ? 0 : reviewPay(before))) : 0;
    p.mentorMem['pr:${pr!.id}'] = max(before, res.score);
    widget.hooks.reward('review', '${res.score}', pay);
    widget.hooks.sfx(res.score >= 60 ? 'ok' : 'wrong');
    setState(() => result = res);
  }

  @override
  Widget build(BuildContext context) {
    if (pr == null) {
      return ListView(
        padding: const EdgeInsets.all(10),
        children: [
          _head('리뷰 요청', '팀원이 올린 코드에서 문제 있는 줄을 눌러 짚어요. 리뷰 봇이 채점해 줘요.'),
          _grid([
            for (final x in pullRequests)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() {
                  pr = x;
                  flags.clear();
                  result = null;
                }),
                child: _card(
                  edge: _best(x) >= 90 ? Pal.green : (_best(x) >= 0 ? Pal.yellow : Pal.blue),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '#${pullRequests.indexOf(x) + 1} ${x.title}',
                              style: px(12, color: Pal.ideText, bold: true),
                            ),
                            Text('${x.author} · ${x.lang} · ${x.lines.length}줄', style: px(10, color: Pal.ideDim)),
                          ],
                        ),
                      ),
                      Text(
                        _best(x) >= 0 ? '${_best(x)}점' : '새 요청',
                        style: mono(10, color: _best(x) >= 0 ? Pal.yellow : Pal.blue),
                      ),
                    ],
                  ),
                ),
              ),
          ]),
        ],
      );
    }
    final x = pr!;
    final res = result;
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        Row(
          children: [
            Expanded(child: _head(x.title, '${x.author} 님의 요청 · 문제 있는 줄을 눌러요')),
            _btn('목록', () => setState(() => pr = null), color: Pal.ideDim),
          ],
        ),
        Container(
          color: const Color(0xff0d1220),
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < x.lines.length; i++)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: res != null ? null : () => setState(() => flags.contains(i) ? flags.remove(i) : flags.add(i)),
                  child: Container(
                    color: _lineColor(i, res),
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 18,
                          child: Text('${i + 1}', style: mono(10, color: Pal.ideDim)),
                        ),
                        Expanded(
                          child: Text(x.lines[i], style: mono(10, color: Pal.green)),
                        ),
                        if (flags.contains(i)) Text(' ◀', style: mono(10, color: Pal.coral)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (res == null)
          Row(
            children: [
              Text('짚은 줄 ${flags.length}개', style: px(11, color: Pal.ideDim)),
              const Spacer(),
              _btn('리뷰 제출', flags.isEmpty ? null : _submit, color: Pal.yellow),
            ],
          )
        else ...[
          Text('리뷰 봇 점수 ${res.score}점', style: px(14, color: res.score >= 60 ? Pal.green : Pal.coral, bold: true)),
          Text(res.summary, style: px(11, color: Pal.ideText)),
          const SizedBox(height: 6),
          for (final f in res.found) _comment('○ ${f.line + 1}번 줄 · ${f.kind}', f.comment, Pal.green),
          for (final m in res.missed) _comment('놓침 ${m.line + 1}번 줄 · ${m.kind}', m.comment, Pal.coral),
          for (final f in res.falseFlags) _comment('${f.$1 + 1}번 줄', f.$2, Pal.ideDim),
          const SizedBox(height: 6),
          Row(
            children: [
              _btn(
                '다시 리뷰',
                () => setState(() {
                  flags.clear();
                  result = null;
                }),
                color: Pal.blue,
              ),
              const SizedBox(width: 6),
              _btn('목록으로', () => setState(() => pr = null), color: Pal.ideDim),
            ],
          ),
        ],
      ],
    );
  }

  Color _lineColor(int i, ReviewResult? res) {
    if (res == null) return flags.contains(i) ? const Color(0x33e58a9a) : const Color(0x00000000);
    final issue = pr!.issues.any((e) => e.line == i);
    if (issue && flags.contains(i)) return const Color(0x407fd1b9);
    if (issue) return const Color(0x40e58a9a);
    if (flags.contains(i)) return const Color(0x30f2c879);
    return const Color(0x00000000);
  }

  Widget _comment(String head, String body, Color c) => _card(
    edge: c,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(head, style: px(10, color: c, bold: true)),
        Text(body, style: px(11, color: Pal.ideText)),
      ],
    ),
  );
}

// ───────────────── 모의 면접 ─────────────────

class _InterviewApp extends StatefulWidget {
  const _InterviewApp({required this.hooks});
  final MonitorHooks hooks;

  @override
  State<_InterviewApp> createState() => _InterviewAppState();
}

class _InterviewAppState extends State<_InterviewApp> {
  List<InterviewQ>? qs;
  int i = 0;
  Answer? picked;
  final List<int> scores = [];
  List<Answer> shown = [];

  void _start() {
    final p = widget.hooks.progress;
    final seed = p.day * 17 + p.interviewsDone;
    setState(() {
      qs = pickInterview(careerIndex(p), seed);
      i = 0;
      picked = null;
      scores.clear();
      shown = [...qs![0].answers]..shuffle(Random(seed));
    });
  }

  void _pick(Answer a) {
    if (picked != null) return;
    widget.hooks.sfx(a.score == 2 ? 'ok' : (a.score == 1 ? 'tap' : 'wrong'));
    setState(() {
      picked = a;
      scores.add(a.score);
    });
  }

  void _next() {
    if (i + 1 >= qs!.length) {
      final total = (scores.fold(0, (a, b) => a + b) / (qs!.length * 2) * 100).round();
      final p = widget.hooks.progress;
      p.interviewsDone++;
      final first = total > p.bestInterview;
      if (first) p.bestInterview = total;
      final paidToday = (p.mentorMem['iv_day'] ?? 0) == p.day;
      final pay = paidToday ? 0 : interviewPay(total);
      p.mentorMem['iv_day'] = p.day;
      widget.hooks.reward('interview', '$total', pay);
      setState(() => i++);
      return;
    }
    setState(() {
      i++;
      picked = null;
      shown = [...qs![i].answers]..shuffle(Random(i * 31 + scores.length));
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.hooks.progress;
    if (qs == null) {
      return ListView(
        padding: const EdgeInsets.all(10),
        children: [
          _head('모의 면접', '면접관 봇이 질문 다섯 개를 물어요. 답을 고르면 바로 피드백을 줘요.'),
          const SeniorSays('정의 → 이유 → 예시. 이 순서만 기억해. 떨지 마!'),
          _card(
            child: Text(
              '지금 단계: ${p.career.title}\n최고 점수: ${p.bestInterview == 0 && p.interviewsDone == 0 ? '-' : '${p.bestInterview}점'}',
              style: px(11, color: Pal.ideText),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: _btn('면접 시작', _start, color: Pal.yellow),
          ),
          const SizedBox(height: 6),
          Text('보상 코인은 하루 한 번만 받아요. 연습은 몇 번이든 좋아요.', style: px(9, color: Pal.ideDim)),
        ],
      );
    }
    if (i >= qs!.length) {
      final total = (scores.fold(0, (a, b) => a + b) / (qs!.length * 2) * 100).round();
      return ListView(
        padding: const EdgeInsets.all(10),
        children: [
          _head('면접 결과', '${qs!.length}문항'),
          Text('$total점', style: px(26, color: total >= 70 ? Pal.green : Pal.coral, bold: true)),
          Text(interviewVerdict(total), style: px(12, color: Pal.ideText)),
          const SizedBox(height: 8),
          for (var k = 0; k < qs!.length; k++)
            Text(
              '${['✗', '△', '○'][scores[k]]}  ${qs![k].topic} · ${qs![k].question}',
              style: px(10, color: [Pal.coral, Pal.yellow, Pal.green][scores[k]]),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              _btn('한 번 더', _start, color: Pal.yellow),
              const SizedBox(width: 6),
              _btn('처음으로', () => setState(() => qs = null), color: Pal.ideDim),
            ],
          ),
        ],
      );
    }
    final q = qs![i];
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        Text('질문 ${i + 1} / ${qs!.length} · ${q.topic}', style: px(10, color: Pal.ideDim)),
        const SizedBox(height: 4),
        _card(
          edge: Pal.blue,
          child: Text('면접관: ${q.question}', style: px(13, color: Pal.ideText, bold: true)),
        ),
        for (final a in shown)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _pick(a),
            child: _card(
              edge: picked == null ? Pal.ideDim : (a.score == 2 ? Pal.green : (a.score == 1 ? Pal.yellow : Pal.coral)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.text, style: px(11, color: picked == a || picked == null ? Pal.ideText : Pal.ideDim)),
                  if (picked == a) ...[
                    const SizedBox(height: 4),
                    Text(
                      '면접관 메모: ${a.feedback}',
                      style: px(10, color: a.score == 2 ? Pal.green : (a.score == 1 ? Pal.yellow : Pal.coral)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        if (picked != null)
          Align(
            alignment: Alignment.centerRight,
            child: _btn(i + 1 >= qs!.length ? '결과 보기' : '다음 질문', _next, color: Pal.yellow),
          ),
      ],
    );
  }
}

// ───────────────── 일기장 ─────────────────

class _DiaryApp extends StatelessWidget {
  const _DiaryApp({required this.hooks});
  final MonitorHooks hooks;

  @override
  Widget build(BuildContext context) {
    final p = hooks.progress;
    final past = p.diary.keys.toList()..sort((a, b) => b.compareTo(a));
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        _head('일기장', '오늘 한 일을 모아 하루 끝에 일기로 남겨요.'),
        Container(
          padding: const EdgeInsets.all(10),
          color: Pal.paper,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('오늘 (쓰는 중)', style: px(10, color: Pal.inkSoft)),
              const SizedBox(height: 4),
              Text(writeDiary(p), style: px(11, height: 1.6)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (final d in past)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            color: const Color(0xffe9e0cc),
            child: Text(p.diary[d]!, style: px(11, height: 1.6)),
          ),
        if (past.isEmpty) Text('잠자리에 들면 오늘의 일기가 여기에 남아요.', style: px(10, color: Pal.ideDim)),
      ],
    );
  }
}

// ───────────────── 데브몰 (상점) ─────────────────

class _ShopApp extends StatefulWidget {
  const _ShopApp({required this.hooks});
  final MonitorHooks hooks;

  @override
  State<_ShopApp> createState() => _ShopAppState();
}

class _ShopAppState extends State<_ShopApp> {
  ShopCat cat = ShopCat.gear;

  @override
  Widget build(BuildContext context) {
    final p = widget.hooks.progress;
    final items = shopItems.where((i) => i.cat == cat).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: const Color(0xff1b2338),
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
          child: Row(
            children: [
              Text('데브몰', style: px(14, color: Pal.yellow, bold: true)),
              const Spacer(),
              Text('내 코인 ${p.money}', style: mono(11, color: Pal.yellow)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 2),
          child: Row(
            children: [
              for (final c in ShopCat.values)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => cat = c),
                    child: Container(
                      margin: const EdgeInsets.only(right: 3),
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      color: cat == c ? Pal.yellow.withValues(alpha: .25) : Pal.ideLine,
                      alignment: Alignment.center,
                      child: Text(
                        shopCatNames[c]!,
                        style: px(10, color: cat == c ? Pal.yellow : Pal.ideDim, bold: cat == c),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(8),
            children: [
              if (cat == ShopCat.room) Text('지금 방: ${roomNames[p.roomLevel]}', style: px(11, color: Pal.ideText)),
              _grid([for (final it in items) _row(p, it)]),
              const SizedBox(height: 4),
              Text('문제를 처음 풀면 3코인, 외주는 8~25코인, 리뷰와 면접도 코인을 줘요.', style: px(9, color: Pal.ideDim)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(Progress p, ShopItem it) {
    final why = cantBuy(p, it);
    final owned = owns(p, it.id);
    return _card(
      edge: owned ? Pal.green : (why == null ? Pal.yellow : Pal.ideDim),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            color: const Color(0xff0d1220),
            child: CustomPaint(painter: _ItemPreview(it.id)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(it.name, style: px(12, color: Pal.ideText, bold: true)),
                Text(it.blurb, style: px(10, color: Pal.ideDim)),
                if (it.effect.isNotEmpty) Text(it.effect, style: px(10, color: Pal.green)),
              ],
            ),
          ),
          const SizedBox(width: 6),
          owned
              ? Text('가짐', style: px(11, color: Pal.green))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${it.price}코인', style: mono(11, color: Pal.yellow)),
                    const SizedBox(height: 3),
                    _btn(why ?? '사기', why == null ? () => widget.hooks.buy(it) : null, color: Pal.yellow),
                  ],
                ),
        ],
      ),
    );
  }
}

/// 상점 물건 그림. 소품은 방에 놓일 모습 그대로, 장비는 작은 픽셀 그림.
class _ItemPreview extends CustomPainter {
  _ItemPreview(this.id);
  final String id;

  @override
  void paint(Canvas c, Size s) {
    final gtr = guitarModels.where((g) => g.id == id);
    if (gtr.isNotEmpty) {
      GuitarIcon(gtr.first).paint(c, s);
      return;
    }
    final deco = decorItems.where((d) => d.id == id);
    if (deco.isNotEmpty) {
      final d = deco.first;
      c.save();
      c.clipRect(Offset.zero & s);
      if (d.wall) {
        c.translate(s.width / 2, 10);
        paintDecor(c, d.id, Offset.zero, 0);
      } else {
        final k = ((s.height - 6) / d.size.height).clamp(.5, 1.6);
        c.translate(s.width / 2, s.height - 3);
        c.scale(k);
        paintDecor(c, d.id, Offset.zero, 0);
      }
      c.restore();
      return;
    }
    final paint = Paint();
    void r(double x, double y, double w, double h, int col) {
      paint.color = Color(col);
      c.drawRect(Rect.fromLTWH(x, y, w, h), paint);
    }

    switch (id) {
      case 'keyboard':
        r(4, 14, 32, 14, 0xff2f2f38);
        for (var k = 0; k < 7; k++) {
          for (var j = 0; j < 3; j++) {
            r(6 + k * 4.0, 16 + j * 4.0, 3, 3, [0xfff2c879, 0xffe58a9a, 0xff9aa8ff, 0xff7fd1b9][(k + j) % 4]);
          }
        }
      case 'headphones':
        r(10, 8, 20, 3, 0xff3b3c45);
        r(8, 10, 3, 14, 0xff3b3c45);
        r(29, 10, 3, 14, 0xff3b3c45);
        r(5, 20, 8, 12, 0xffe58a9a);
        r(27, 20, 8, 12, 0xffe58a9a);
      case 'beans':
        r(10, 8, 20, 26, 0xff8a5a3c);
        r(10, 8, 20, 4, 0xff6b3f2a);
        r(14, 18, 12, 8, 0xfff3ede1);
        r(17, 20, 6, 4, 0xff6b3f2a);
      case 'chair':
        r(12, 6, 16, 14, 0xff3e8f8a);
        r(10, 20, 20, 5, 0xff3e8f8a);
        r(19, 25, 2, 8, 0xff3b3c45);
        r(12, 33, 16, 2, 0xff3b3c45);
      case 'dualmonitor':
        r(4, 8, 18, 16, 0xff25252e);
        r(6, 10, 14, 12, 0xff3d5a8a);
        r(24, 4, 12, 26, 0xff25252e);
        r(26, 6, 8, 22, 0xff3d8a6a);
        r(12, 24, 2, 6, 0xff25252e);
        r(29, 30, 2, 4, 0xff25252e);
      case 'treats':
        r(8, 14, 24, 18, 0xffe8c96a);
        r(8, 14, 24, 4, 0xffc9a24f);
        r(14, 20, 12, 6, 0xffe58a9a);
      case 'remodel1':
        r(4, 4, 32, 32, 0xff6f8574);
        for (var k = 0; k < 5; k++) {
          r(6 + k * 6.0, 4, 1, 32, 0xff637867);
        }
      case 'remodel2':
        r(4, 4, 32, 18, 0xff9c8a74);
        r(4, 22, 32, 14, 0xffb08156);
        r(4, 28, 32, 1, 0xff8a5e47);
    }
  }

  @override
  bool shouldRepaint(covariant _ItemPreview o) => o.id != id;
}

// ───────────────── 업적 ─────────────────

class _AwardsApp extends StatelessWidget {
  const _AwardsApp({required this.hooks});
  final MonitorHooks hooks;

  @override
  Widget build(BuildContext context) {
    final p = hooks.progress;
    final done = achievementList.where((a) => p.achievements.contains(a.id)).length;
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        _head('업적 $done / ${achievementList.length}', '이루면 코인과 칭호를 받아요.'),
        _grid([
          for (final a in achievementList)
            _card(
              edge: p.achievements.contains(a.id) ? Pal.yellow : Pal.ideDim,
              child: Row(
                children: [
                  Text(
                    p.achievements.contains(a.id) ? '★ ' : '☆ ',
                    style: px(14, color: p.achievements.contains(a.id) ? Pal.yellow : Pal.ideDim),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          a.title,
                          style: px(12, color: p.achievements.contains(a.id) ? Pal.ideText : Pal.ideDim, bold: true),
                        ),
                        Text(a.desc, style: px(10, color: Pal.ideDim)),
                      ],
                    ),
                  ),
                  Text('+${a.reward}', style: mono(10, color: p.achievements.contains(a.id) ? Pal.yellow : Pal.ideDim)),
                ],
              ),
            ),
        ]),
      ],
    );
  }
}

// ───────────────── 내 앱 ─────────────────

Widget _meter(double v, Color c) => Container(
  height: 8,
  color: const Color(0xff0d1220),
  alignment: Alignment.centerLeft,
  child: FractionallySizedBox(
    widthFactor: v.clamp(0, 1),
    child: Container(color: c),
  ),
);

String _starText(double r) {
  final full = r.round().clamp(0, 5);
  return '${'★' * full}${'☆' * (5 - full)} ${r.toStringAsFixed(1)}';
}

class _MyAppApp extends StatefulWidget {
  const _MyAppApp({required this.hooks});
  final MonitorHooks hooks;

  @override
  State<_MyAppApp> createState() => _MyAppAppState();
}

class _MyAppAppState extends State<_MyAppApp> {
  final r = Random();
  bool picking = false;

  Progress get p => widget.hooks.progress;

  void _dev(MyApp a) {
    if (p.condition < 15) {
      widget.hooks.notify('너무 지쳤어요. 좀 쉬고 해요.');
      return;
    }
    if (!widget.hooks.work(60, p.condition < 35 ? 9 : 6)) return;
    final g = devHour(p, a, r);
    widget.hooks.sfx('tap');
    widget.hooks.notify(a.progress >= 100 ? '${a.name} 완성! 이제 출시할 수 있어요' : '한 시간 개발했어요. 진행 +$g%');
    widget.hooks.save();
    setState(() {});
  }

  void _launch(MyApp a) {
    launch(p, a);
    widget.hooks.sfx('coin');
    widget.hooks.notify('${a.name} 출시! 첫 사용자 ${a.users}명');
    widget.hooks.reward('launch', a.name, 0);
    setState(() {});
  }

  void _update(MyApp a) {
    if (p.condition < 15) {
      widget.hooks.notify('너무 지쳤어요. 좀 쉬고 해요.');
      return;
    }
    if (!widget.hooks.work(120, 10)) return;
    update(p, a, r);
    widget.hooks.sfx('ok');
    widget.hooks.notify('${a.name} v${a.version} 업데이트! 평점이 조금 올랐어요');
    widget.hooks.save();
    setState(() {});
  }

  void _start(AppIdea idea) {
    startApp(p, idea);
    widget.hooks.sfx('page');
    widget.hooks.save();
    setState(() => picking = false);
  }

  @override
  Widget build(BuildContext context) {
    final a = currentApp(p);
    if (a == null || picking) return _ideas();
    return a.released ? _dashboard(a) : _developing(a);
  }

  Widget _ideas() {
    final ideas = ideaChoices(p);
    final path = pathOf(p);
    final resting = p.apps.where((x) => x.released).toList();
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        _head('새 앱 기획', '아이디어를 하나 골라 개발을 시작해요. 다 만들면 출시해서 사용자를 모아요.'),
        if (path == DevPath.none) Text('진로를 정하면 그 분야 아이디어가 먼저 나와요.', style: px(10, color: Pal.ideDim)),
        _grid([
          for (final i in ideas)
            _card(
              edge: i.path == path && path != DevPath.none ? Pal.yellow : Pal.blue,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(i.name, style: px(13, color: Pal.ideText, bold: true)),
                        Text(i.blurb, style: px(10, color: Pal.ideDim)),
                        Text(
                          '${statNames[i.stat]} 실력이 품질을 올려요${i.path != DevPath.none ? ' · ${pathInfos[i.path]!.title} 분야' : ''}',
                          style: px(9, color: Pal.green),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  _btn('시작', () => _start(i), color: Pal.yellow),
                ],
              ),
            ),
        ]),
        if (picking)
          Align(
            alignment: Alignment.centerLeft,
            child: _btn('돌아가기', () => setState(() => picking = false), color: Pal.ideDim),
          ),
        if (resting.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('내가 만든 앱', style: px(11, color: Pal.ideText, bold: true)),
          for (final x in resting)
            Text(
              '${x.name} v${x.version} · 사용자 ${x.users}명 · 누적 ${x.earned}코인${x.stage == 2 ? ' (쉬는 중, 수익 절반)' : ''}',
              style: px(10, color: Pal.ideDim),
            ),
        ],
      ],
    );
  }

  Widget _developing(MyApp a) {
    final idea = ideaById(a.idea);
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        _head('${a.name} 개발 중', idea.blurb),
        _card(
          edge: Pal.blue,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('진행 ${a.progress}%', style: px(11, color: Pal.ideText)),
              const SizedBox(height: 3),
              _meter(a.progress / 100, Pal.blue),
              const SizedBox(height: 6),
              Text('품질 ${a.quality}', style: px(11, color: Pal.ideText)),
              const SizedBox(height: 3),
              _meter(a.quality / 100, Pal.green),
              const SizedBox(height: 6),
              Text(
                a.bugs == 0 ? '아직 알려진 버그 없음' : '숨은 버그 ${a.bugs}개 (지친 채로 개발하면 생겨요)',
                style: px(10, color: a.bugs == 0 ? Pal.ideDim : Pal.coral),
              ),
            ],
          ),
        ),
        Row(
          children: [
            _btn('1시간 개발하기', () => _dev(a), color: Pal.green),
            const SizedBox(width: 8),
            if (canLaunch(a)) _btn('출시하기', () => _launch(a), color: Pal.yellow),
          ],
        ),
        const SizedBox(height: 6),
        Text('컨디션이 좋을수록 버그 없이 빨리 만들어요. 밤새면 빠르지만 버그가 섞여요.', style: px(9, color: Pal.ideDim)),
      ],
    );
  }

  Widget _dashboard(MyApp a) {
    Widget stat(String label, String value, Color c) => Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.all(6),
        color: Pal.ideLine,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: px(9, color: Pal.ideDim)),
            Text(value, style: px(13, color: c, bold: true)),
          ],
        ),
      ),
    );
    final reviews = a.reviews.reversed.toList();
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        Row(
          children: [
            Expanded(child: _head('${a.name} v${a.version}', '출시 D${a.launchDay} · 하루가 지나면 사용자와 수익이 자라요')),
            _btn('업데이트 (2시간)', () => _update(a), color: Pal.green),
            const SizedBox(width: 6),
            _btn('새 앱', () => setState(() => picking = true), color: Pal.blue),
          ],
        ),
        Row(
          children: [
            stat('사용자', '${a.users}명 (${a.lastGrowth >= 0 ? '+' : ''}${a.lastGrowth})', Pal.ideText),
            stat('평점', _starText(a.rating), Pal.yellow),
            stat('어제 수익', '${a.lastIncome}코인', Pal.yellow),
            stat('버그', '${a.bugs}개', a.bugs > 3 ? Pal.coral : Pal.ideText),
          ],
        ),
        const SizedBox(height: 8),
        Text('리뷰', style: px(11, color: Pal.ideText, bold: true)),
        if (reviews.isEmpty) Text('내일 아침이면 첫 리뷰가 올 거예요.', style: px(10, color: Pal.ideDim)),
        _grid([for (final rv in reviews) _review(a, rv)]),
      ],
    );
  }

  Widget _review(MyApp a, List<String> rv) {
    final idx = a.reviews.indexOf(rv);
    final stars = int.tryParse(rv[0]) ?? 3;
    final kind = rv[3];
    final reply = rv[2];
    final edge = kind == 'troll' ? Pal.coral : (kind == 'bug' ? Pal.yellow : (stars >= 4 ? Pal.green : Pal.ideDim));
    void answer(String how) {
      replyReview(a, idx, how);
      if (how == 'fight') p.changeMental(-8);
      if (how == 'ignore' && rv[3] == 'troll') p.changeMental(-2);
      widget.hooks.sfx('tap');
      widget.hooks.save();
      setState(() {});
    }

    const replyText = {
      'thanks': '고맙다고 답했어요',
      'sorry': '사과하고 고치겠다고 했어요',
      'ignore': '그냥 두었어요',
      'fight': '맞받아쳤어요. 사람들이 지켜봤어요…',
    };
    return _card(
      edge: edge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${'★' * stars}${'☆' * (5 - stars)}${kind == 'bug' ? ' · 버그 제보' : (kind == 'troll' ? ' · 악플' : '')}',
            style: px(10, color: edge),
          ),
          Text(rv[1], style: px(11, color: Pal.ideText)),
          const SizedBox(height: 4),
          if (reply.isNotEmpty)
            Text(replyText[reply] ?? '', style: px(9, color: Pal.ideDim))
          else
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                if (kind == 'normal' && stars >= 4) _btn('고마워요', () => answer('thanks'), color: Pal.green),
                if (kind != 'troll' && stars < 4) _btn('사과하고 고칠게요', () => answer('sorry'), color: Pal.blue),
                _btn('그냥 두기', () => answer('ignore'), color: Pal.ideDim),
                if (kind == 'troll') _btn('맞받아치기', () => answer('fight'), color: Pal.coral),
              ],
            ),
        ],
      ),
    );
  }
}

// ───────────────── 진로 ─────────────────

class _PathApp extends StatelessWidget {
  const _PathApp({required this.hooks});
  final MonitorHooks hooks;

  @override
  Widget build(BuildContext context) {
    final p = hooks.progress;
    final now = pathOf(p);
    final total = p.stats.values.fold(0, (s, v) => s + v);
    return StatefulBuilder(
      builder: (context, setState) => ListView(
        padding: const EdgeInsets.all(10),
        children: [
          _head('진로 정하기', '고른 길에 따라 외주 의뢰, 학습 추천, 내 앱 아이디어, 그리고 끝에 맞을 이야기가 달라져요.'),
          if (!canPickPath(p))
            _card(
              edge: Pal.ideDim,
              child: Text('인턴이 되면 진로를 고를 수 있어요. 지금 능력치 합 $total / 12', style: px(11, color: Pal.ideText)),
            ),
          if (now != DevPath.none)
            Text(
              '지금 진로: ${pathInfos[now]!.title}. 바꾸려면 ${pathChangeCost(p)}코인이 들어요.',
              style: px(10, color: Pal.yellow),
            ),
          const SizedBox(height: 4),
          _grid([
            for (final info in pathInfos.values)
              _card(
                edge: info.path == now ? Pal.yellow : Pal.blue,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(info.title, style: px(13, color: Pal.ideText, bold: true)),
                        ),
                        if (info.path == now)
                          Text('나의 길', style: px(10, color: Pal.yellow))
                        else
                          _btn(
                            pathChangeCost(p) == 0 ? '이 길로' : '바꾸기 ${pathChangeCost(p)}코인',
                            canPickPath(p) && p.money >= pathChangeCost(p)
                                ? () {
                                    if (pickPath(p, info.path)) {
                                      hooks.sfx('ok');
                                      hooks.notify('${info.title}의 길을 걷기로 했어요');
                                      hooks.reward('path', info.title, 0);
                                      setState(() {});
                                    }
                                  }
                                : null,
                            color: Pal.yellow,
                          ),
                      ],
                    ),
                    Text(info.blurb, style: px(10, color: Pal.ideDim)),
                    Text(
                      '${statNames[info.stat]} 성장 · 추천 ${info.trunks.map((t) => trunkInfo(t).title).join(', ')}',
                      style: px(9, color: Pal.green),
                    ),
                  ],
                ),
              ),
          ]),
        ],
      ),
    );
  }
}

// ───────────────── 달력 ─────────────────

class _CalendarApp extends StatelessWidget {
  const _CalendarApp({required this.hooks});
  final MonitorHooks hooks;

  @override
  Widget build(BuildContext context) {
    final p = hooks.progress;
    final today = dayInYear(p.day);
    final events = {for (final c in calendar) c.dayInYear: c.title};
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        _head('${yearOf(p.day)}년 차 · ${seasonOf(p.day)} · $today일째', '한 해는 48일. 마지막 날 밤이 지나면 지금까지의 선택으로 엔딩을 맞아요.'),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 48칸 달력 (계절마다 한 줄)
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var s = 0; s < 4; s++) ...[
                    Text(seasons[s], style: px(10, color: Pal.ideDim)),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        for (var d = s * 12 + 1; d <= s * 12 + 12; d++)
                          Expanded(
                            child: Container(
                              height: 22,
                              margin: const EdgeInsets.all(1),
                              color: d == today
                                  ? Pal.yellow
                                  : (events.containsKey(d)
                                        ? const Color(0xff4a2633)
                                        : (d < today ? const Color(0xff1b2338) : Pal.ideLine)),
                              alignment: Alignment.center,
                              child: Text(
                                '$d',
                                style: mono(
                                  9,
                                  color: d == today ? Pal.ink : (events.containsKey(d) ? Pal.coral : Pal.ideDim),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('다가오는 일', style: px(11, color: Pal.ideText, bold: true)),
                  const SizedBox(height: 4),
                  for (final (c, k) in upcoming(p.day))
                    _card(
                      edge: k == 0 ? Pal.yellow : Pal.coral,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(c.title, style: px(11, color: Pal.ideText)),
                          ),
                          Text(k == 0 ? '오늘' : 'D-$k', style: mono(10, color: k <= 2 ? Pal.yellow : Pal.ideDim)),
                        ],
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    '멘탈 ${p.mental} · 밤샘 ${p.allNighters}번 · 번아웃 ${p.burnouts}번\n'
                    '고양이·기타·산책·비 구경으로 멘탈이 회복돼요. 밤새면 빨리 하지만 다음 날 지쳐요.',
                    style: px(9, color: Pal.ideDim, height: 1.5),
                  ),
                  if (p.endings.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text('본 엔딩 ${p.endings.length}개', style: px(10, color: Pal.yellow)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ───────────────── 친구 (이어지는 관계) ─────────────────

class _FriendsApp extends StatefulWidget {
  const _FriendsApp({required this.hooks});
  final MonitorHooks hooks;

  @override
  State<_FriendsApp> createState() => _FriendsAppState();
}

class _FriendsAppState extends State<_FriendsApp> {
  String who = 'minji';
  String? reply;

  Progress get p => widget.hooks.progress;

  void _talk(int topic) {
    final (text, beats) = talk(p, who, topic, Random(p.day * 17 + topic + p.talkedDay.length));
    widget.hooks.sfx('tap');
    setState(() => reply = text);
    if (beats.isNotEmpty) widget.hooks.story(beats);
    widget.hooks.save();
  }

  @override
  Widget build(BuildContext context) {
    final known = [minji, ...metPeers(p)];
    final left = peers.length - metPeers(p).length;
    final x = personById(who);
    final lv = bondLevel(p, who);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 200,
          child: ListView(
            padding: const EdgeInsets.all(8),
            children: [
              for (final k in known)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() {
                    who = k.id;
                    reply = null;
                  }),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 4),
                    padding: const EdgeInsets.all(4),
                    color: k.id == who ? const Color(0xff2e3a5a) : Pal.ideLine,
                    child: Row(
                      children: [
                        PersonFace(k, size: 28),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                k.name + (talkedToday(p, k.id) ? '' : ' ●'),
                                style: px(11, color: Pal.ideText, bold: true),
                              ),
                              const SizedBox(height: 2),
                              Container(
                                height: 4,
                                color: const Color(0xff161c2c),
                                alignment: Alignment.centerLeft,
                                child: FractionallySizedBox(
                                  widthFactor: bondOf(p, k.id) / 100,
                                  child: Container(color: Pal.red),
                                ),
                              ),
                              Text(bondLabel(p, k.id), style: px(9, color: Pal.ideDim)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (left > 0)
                Text('학교에 가면 동기를 $left명 더 만날 수 있어요. (현관 → 학교)', style: px(9, color: Pal.ideDim, height: 1.5)),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(4, 8, 10, 8),
            children: [
              Row(
                children: [
                  PersonFace(x, size: 44),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${x.name} · ${traitNames[x.trait]} · ${bondLabel(p, who)} (${bondOf(p, who)})',
                          style: px(12, color: Pal.ideText, bold: true),
                        ),
                        Text(x.who, style: px(10, color: Pal.ideDim)),
                        if (x.id != 'minji')
                          Text(
                            Role.values.map((r) => '${roleNames[r]} ${'★' * (x.skill[r] ?? 1)}').join('  '),
                            style: px(9, color: Pal.yellow),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (var i = 0; i < talkTopics.length; i++) _btn(talkTopics[i], () => _talk(i), color: Pal.blue),
                ],
              ),
              if (reply != null)
                _card(
                  edge: Pal.blue,
                  child: Text('${x.name}: $reply', style: px(11, color: Pal.ideText, height: 1.5)),
                ),
              Text(
                talkedToday(p, who) ? '오늘은 이미 이야기를 나눴어요. 내일 또 하면 더 친해져요.' : '하루에 한 번 이야기하면 더 친해져요.',
                style: px(9, color: Pal.ideDim),
              ),
              const SizedBox(height: 6),
              Text('${jo(x.name, '과', '와')}의 이야기', style: px(11, color: Pal.ideText, bold: true)),
              const SizedBox(height: 2),
              for (var s = 1; s <= 4; s++)
                if (s <= lv && storyFor(who, s) != null)
                  _card(
                    edge: Pal.yellow,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(storyFor(who, s)!.title, style: px(11, color: Pal.yellow, bold: true)),
                        Text(storyFor(who, s)!.text, style: px(10, color: Pal.ideText, height: 1.5)),
                      ],
                    ),
                  )
                else
                  _card(
                    edge: Pal.ideDim,
                    child: Text('??? · 친한 정도 ${bondSteps[s - 1]}이 되면 열려요', style: px(10, color: Pal.ideDim)),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

// ───────────────── 팀플 ─────────────────

class _TeamApp extends StatefulWidget {
  const _TeamApp({required this.hooks});
  final MonitorHooks hooks;

  @override
  State<_TeamApp> createState() => _TeamAppState();
}

class _TeamAppState extends State<_TeamApp> {
  String kind = 'class';
  Role me = Role.dev;
  final Map<String, Role> pick = {};

  Progress get p => widget.hooks.progress;

  @override
  Widget build(BuildContext context) {
    final t = p.team;
    return ListView(padding: const EdgeInsets.all(10), children: t == null ? _setup() : _running(t));
  }

  List<Widget> _setup() {
    final pool = recruitable(p);
    final roles = {me, ...pick.values};
    return [
      _head('팀 프로젝트', '동기를 모아 역할을 나누면, 성격과 실력에 따라 결과가 달라져요.'),
      if (p.teamResults.isNotEmpty)
        Text(
          '지난 결과: ${p.teamResults.map((r) => '${teamKindOf(r.split(':').first).title} ${r.split(':').last}').join(' · ')}',
          style: px(10, color: Pal.yellow),
        ),
      if (pool.isEmpty) ...[
        _card(
          edge: Pal.ideDim,
          child: Text('아직 함께할 동기가 없어요. 현관에서 학교에 가서 "동기 만나기"를 해 보세요.', style: px(11, color: Pal.ideText)),
        ),
      ] else ...[
        Text('1. 무엇을 만들까요?', style: px(11, color: Pal.ideText, bold: true)),
        const SizedBox(height: 4),
        _grid([
          for (final k in teamKinds)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => kind = k.id),
              child: _card(
                edge: k.id == kind ? Pal.yellow : Pal.blue,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text((k.id == kind ? '● ' : '○ ') + k.title, style: px(11, color: Pal.ideText, bold: true)),
                    Text(
                      '${k.blurb} ${k.days}일 · 목표 ${k.target} · 보상 최대 ${(k.reward * 1.5).round()}코인',
                      style: px(9, color: Pal.ideDim),
                    ),
                  ],
                ),
              ),
            ),
        ]),
        Text('2. 내 역할', style: px(11, color: Pal.ideText, bold: true)),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          children: [
            for (final r in Role.values)
              _btn(
                (r == me ? '● ' : '') + roleNames[r]!,
                () => setState(() => me = r),
                color: r == me ? Pal.yellow : Pal.blue,
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text('3. 함께할 동기 (최대 3명, 눌러서 역할 바꾸기)', style: px(11, color: Pal.ideText, bold: true)),
        const SizedBox(height: 4),
        _grid([
          for (final x in pool)
            _card(
              edge: pick.containsKey(x.id) ? Pal.green : Pal.ideDim,
              child: Row(
                children: [
                  PersonFace(x, size: 28),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${x.name} · ${traitNames[x.trait]}', style: px(11, color: Pal.ideText, bold: true)),
                        Text(traitHints[x.trait]!, style: px(9, color: Pal.ideDim)),
                        Text(
                          Role.values.map((r) => '${roleNames[r]}${x.skill[r]}').join(' '),
                          style: mono(9, color: Pal.yellow),
                        ),
                      ],
                    ),
                  ),
                  if (pick.containsKey(x.id)) ...[
                    _btn(
                      roleNames[pick[x.id]]!,
                      () => setState(() => pick[x.id] = Role.values[(pick[x.id]!.index + 1) % 4]),
                    ),
                    const SizedBox(width: 4),
                    _btn('빼기', () => setState(() => pick.remove(x.id)), color: Pal.red),
                  ] else
                    _btn(
                      '부르기',
                      pick.length >= 3
                          ? null
                          : () => setState(() {
                              // 그 사람이 가장 잘하는 역할부터 준다.
                              final best = Role.values.toList()
                                ..sort((a, b) => (x.skill[b] ?? 0).compareTo(x.skill[a] ?? 0));
                              pick[x.id] = best.first;
                            }),
                    ),
                ],
              ),
            ),
        ]),
        if (!roles.contains(Role.dev)) Text('개발을 맡은 사람이 없으면 진행이 많이 느려요.', style: px(10, color: Pal.coral)),
        if (!roles.contains(Role.test)) Text('테스트를 맡은 사람이 없으면 완성도가 떨어져요.', style: px(10, color: Pal.coral)),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: _btn(
            '팀 꾸리고 시작하기',
            pick.isEmpty
                ? null
                : () {
                    startTeam(p, kind, me, Map.of(pick));
                    widget.hooks.sfx('ok');
                    widget.hooks.notify('${teamKindOf(kind).title} 시작! ${teamKindOf(kind).days}일 뒤 발표');
                    widget.hooks.save();
                    setState(pick.clear);
                  },
            color: Pal.yellow,
          ),
        ),
      ],
    ];
  }

  List<Widget> _running(TeamProject t) {
    final k = teamKindOf(t.kind);
    final left = teamDaysLeft(p);
    return [
      _head(k.title, left <= 0 ? '내일 아침 발표해요!' : '발표까지 $left일 · 학교에서 팀 회의를 하면 다 같이 힘이 나요.'),
      Row(
        children: [
          Text('진행 ', style: px(10, color: Pal.ideDim)),
          Expanded(
            child: Container(
              height: 10,
              color: const Color(0xff161c2c),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: (t.points / k.target).clamp(0.0, 1.0),
                child: Container(color: Pal.green),
              ),
            ),
          ),
          Text(' ${t.points}/${k.target}  완성도 ${t.quality}  예상 ${gradeOf(t)}', style: mono(10, color: Pal.yellow)),
        ],
      ),
      const SizedBox(height: 6),
      _grid([
        _card(
          edge: Pal.yellow,
          child: Text('나 · ${roleNames[roleOf(t.myRole)]}', style: px(11, color: Pal.ideText, bold: true)),
        ),
        for (final e in t.members.entries)
          _card(
            edge: Pal.blue,
            child: Row(
              children: [
                PersonFace(personById(e.key), size: 24),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${personById(e.key).name} · ${roleNames[roleOf(e.value)]} · ${traitNames[personById(e.key).trait]}',
                    style: px(11, color: Pal.ideText),
                  ),
                ),
              ],
            ),
          ),
      ]),
      Align(
        alignment: Alignment.centerLeft,
        child: _btn('1시간 팀 작업하기 (컨디션 -7)', () {
          if (!widget.hooks.work(60, 7)) return;
          final pts = teamWorkHour(p);
          widget.hooks.sfx('ok');
          widget.hooks.notify('팀 작업 +$pts');
          widget.hooks.save();
          setState(() {});
        }, color: Pal.yellow),
      ),
      const SizedBox(height: 6),
      Text('진행 기록', style: px(11, color: Pal.ideText, bold: true)),
      for (final n in t.notes) Text('· $n', style: px(10, color: Pal.ideDim, height: 1.5)),
    ];
  }
}
